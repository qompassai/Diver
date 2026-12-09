#!/usr/bin/env python3
"""Introspect the installed CUDA toolkit into docs-meta/<version>.json.

Usage: python3 cuda_introspect.py --out docs-meta/cuda [--include DIR]

Reads the *installed* toolkit's public C headers (default
/opt/cuda/include): function prototypes with their Doxygen first lines,
plus enum constants with their trailing annotations. The version comes
from CUDA_VERSION in cuda.h -- version-accurate by construction, never
scraped, never from the network.

Scope, honestly: the toolkit ships no prose documentation for the
runtime/driver APIs -- the headers and their Doxygen comments ARE the
reference. Only top-level *.h files are parsed (the C API surface).
C++ wrapper headers (*.hpp), CCCL/cooperative-groups subtrees, and
generated_*_meta.h compiler internals are excluded. cuDNN and NCCL
live outside /opt/cuda and are not covered.

Bounded: headers capped, members per module capped, docs truncated
to the first line, per the docs-meta schema.
"""
import argparse
import datetime
import json
import os
import re
import sys

HEADERS_MAX = 250  # hard cap on headers parsed
MEMBERS_MAX = 6000  # hard cap on members per module (header)
DOC_CHARS_MAX = 300  # first-line doc truncation

SKIP_EXACT = set()  # filled below: generated meta headers skipped by prefix
SKIP_PREFIXES = ("generated_",)

KEYWORDS = [
    "__constant__", "__device__", "__forceinline__", "__global__",
    "__host__", "__managed__", "__restrict__", "__shared__",
    "cudaError_t", "cudaStream_t", "cudaEvent_t",
]

SYNTAX = [
    {"construct": "__global__ kernel",
     "example": "__global__ void add(float *a, float *b) { }",
     "since": "1.0"},
    {"construct": "kernel launch <<<grid, block>>>",
     "example": "add<<<blocks, threads>>>(a, b);",
     "since": "1.0"},
    {"construct": "__device__ function",
     "example": "__device__ float sq(float x) { return x * x; }",
     "since": "1.0"},
    {"construct": "__shared__ memory",
     "example": "__shared__ float tile[256];",
     "since": "1.0"},
    {"construct": "threadIdx / blockIdx / blockDim / gridDim",
     "example": "int i = blockIdx.x * blockDim.x + threadIdx.x;",
     "since": "1.0"},
]

C_KEYWORDS = {
    "if", "else", "while", "for", "switch", "return", "sizeof", "do",
    "case", "goto", "typedef", "struct", "enum", "union", "static",
    "extern", "const", "volatile", "register", "auto", "break",
    "continue", "default", "signed", "unsigned", "void", "char",
    "short", "int", "long", "float", "double",
}

EXPORT_MACRO = re.compile(r"\b[A-Z][A-Z0-9_]*API\b")
DOXY = re.compile(r"/\*\*(.*?)\*/", re.S)
PROTO_TAIL = re.compile(
    r"^(?P<ret>[A-Za-z_][\w\s\*]*?)\s*(?P<name>[A-Za-z_]\w*)\s*"
    r"\((?P<args>[^()]*(?:\([^()]*\)[^()]*)*)\)$"
)
ENUM_RE = re.compile(
    r"(?:typedef\s+)?(?:__\w+__\s+)?enum\s+(?P<words>(?:[A-Za-z_]\w*\s+)*)"
    r"\{(?P<body>[^{}]*?)\}\s*(?P<tname>[A-Za-z_]\w*)?\s*;",
    re.S,
)
ENUM_ITEM = re.compile(r"^\s*([A-Za-z_]\w*)\s*(?:=.*)?$", re.S)
ENUM_DOC = re.compile(r"/\*\*<\s*(.*?)\*/", re.S)


def doc_first_line(block):
    """First descriptive line of a Doxygen block, bounded."""
    for raw in block.split("\n"):
        line = raw.strip().lstrip("*").strip()
        if not line:
            continue
        if line.startswith("\\brief"):
            line = line[len("\\brief"):].strip()
        elif line.startswith("\\") or line.startswith("@"):
            continue  # directive line (\param, \return, ...) -- not prose
        return line[:DOC_CHARS_MAX]
    return ""


def blank_spans(text, spans):
    """Replace char spans with spaces, preserving newlines/length."""
    chars = list(text)
    for a, b in spans:
        for i in range(a, b):
            if chars[i] != "\n":
                chars[i] = " "
    return "".join(chars)


def clean_header(text):
    """Return (cleaned, docs) where cleaned has comments and preprocessor
    lines blanked, and docs is a list of (end_offset, first_line)."""
    docs = []
    spans = []
    for m in re.finditer(r"/\*.*?\*/", text, re.S):
        spans.append((m.start(), m.end()))
        if text.startswith("/**", m.start()):
            docs.append((m.end(), doc_first_line(m.group(0)[3:-2])))
    cleaned = blank_spans(text, spans)
    # Blank preprocessor lines (incl. backslash continuations).
    out_lines = []
    in_cont = False
    for line in cleaned.split("\n"):
        if in_cont or line.lstrip().startswith("#"):
            in_cont = line.rstrip().endswith("\\")
            out_lines.append(" " * len(line))
        else:
            out_lines.append(line)
    return "\n".join(out_lines), docs


def norm_sig(ret, name, args):
    sig_ret = EXPORT_MACRO.sub("", ret)
    sig_ret = sig_ret.replace("__cudart_builtin__", "")
    sig_ret = re.sub(r"\bextern\b", "", sig_ret)
    sig_ret = " ".join(sig_ret.split())
    sig_args = " ".join(args.split())
    return f"{sig_ret} {name}({sig_args})".strip()


def parse_prototypes(cleaned, docs):
    """Yield (name, sig, doc) for function prototypes in cleaned text."""
    results = []
    pos = 0
    for seg in cleaned.split(";"):
        seg_start = pos
        pos += len(seg) + 1
        # Tail after the last brace: skips struct bodies, function
        # definitions, and namespace blocks preceding the declaration.
        cut = max(seg.rfind("{"), seg.rfind("}"))
        tail = seg[cut + 1:]
        stripped = tail.strip()
        if not stripped or "(" not in stripped:
            continue
        m = PROTO_TAIL.match(stripped)
        if not m:
            continue
        ret, name, args = m.group("ret"), m.group("name"), m.group("args")
        if name in C_KEYWORDS or "=" in ret or "typedef" in ret:
            continue
        # Reject tails that are really control-flow fragments from a
        # function body ("return f(x)", "if (c) f(x)"); storage-class
        # and type keywords are legitimate in a return type.
        hard_reject = {
            "if", "else", "while", "for", "switch", "return", "sizeof",
            "do", "case", "goto", "typedef", "enum", "volatile",
            "register", "auto", "break", "continue", "default",
        }
        if any(tok in hard_reject for tok in ret.split()):
            continue
        tail_start = seg_start + cut + 1 + (len(tail) - len(tail.lstrip()))
        doc = ""
        for end, first in reversed(docs):
            if end <= tail_start and cleaned[end:tail_start].strip() == "":
                doc = first
                break
        entry = {"kind": "function", "sig": norm_sig(ret, name, args)}
        if doc:
            entry["doc"] = doc
        results.append((name, entry))
    return results


def parse_enums(text):
    """Yield (const_name, doc, enum_name) from enum bodies in raw text."""
    results = []
    for m in ENUM_RE.finditer(text):
        body, tname = m.group("body"), m.group("tname")
        words = [w for w in m.group("words").split()
                 if not (w.startswith("__") and w.endswith("__"))]
        enum_name = tname or (words[-1] if words else "anonymous enum")
        # NVIDIA annotates enumerators with a trailing /**< ... */ AFTER
        # the comma; swap comment before comma so it lands in the same
        # chunk as the constant it describes.
        body = re.sub(r",\s*(/\*\*<.*?\*/)", r" \1,", body, flags=re.S)
        # Drop all other comments before splitting: commas inside prose
        # comments would otherwise fracture enumerator chunks. Only the
        # /**< trailing annotations survive.
        body = re.sub(r"/\*(?!\*<).*?\*/", " ", body, flags=re.S)
        # Split top-level commas (values may hold parens, not commas).
        depth = 0
        chunk = ""
        chunks = []
        for ch in body:
            if ch in "([{":
                depth += 1
            elif ch in ")]}":
                depth -= 1
            if ch == "," and depth == 0:
                chunks.append(chunk)
                chunk = ""
            else:
                chunk += ch
        if chunk.strip():
            chunks.append(chunk)
        for c in chunks:
            c_lead = re.sub(r"^\s*(/\*.*?\*/\s*)+", "", c, flags=re.S)
            im = ENUM_ITEM.match(c_lead.split("/*")[0])
            if not im:
                continue
            name = im.group(1)
            if name in C_KEYWORDS:
                continue
            dm = ENUM_DOC.search(c)
            doc = ""
            if dm:
                doc = " ".join(dm.group(1).split())[:DOC_CHARS_MAX]
            if not doc:
                doc = f"Enumerator of {enum_name}."
            results.append((name, {"kind": "enum", "doc": doc}))
    return results


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True, help="docs-meta/cuda dir")
    ap.add_argument("--include", default="/opt/cuda/include",
                    help="toolkit include dir")
    args = ap.parse_args()

    cuda_h = os.path.join(args.include, "cuda.h")
    with open(cuda_h) as f:
        head = f.read()
    vm = re.search(r"#define\s+CUDA_VERSION\s+(\d+)", head)
    if not vm:
        print("CUDA_VERSION not found in cuda.h", file=sys.stderr)
        sys.exit(1)
    vnum = int(vm.group(1))
    version = f"{vnum // 1000}.{(vnum % 1000) // 10}.{vnum % 10}"

    meta = {
        "schema": 1,
        "lang": "cuda",
        "version": version,
        "generated_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "generated_by": "cuda_introspect",
        "keywords": sorted(KEYWORDS),
        "builtins": {},
        "stdlib": {},
        "syntax": SYNTAX,
        "notes": [
            f"Introspected from the installed toolkit headers at "
            f"{args.include} (CUDA_VERSION {vnum}); the toolkit ships no "
            f"prose docs for the runtime/driver APIs -- headers and their "
            f"Doxygen comments are the reference of record.",
            "Scope: top-level *.h C API headers only. Excluded: *.hpp "
            "C++ wrappers, cccl/ and cooperative_groups/ subtrees, "
            "generated_*_meta.h, and the CUPTI/compute-sanitizer HTML "
            "doc trees.",
            "cuDNN (/usr/include) and NCCL are separate packages "
            "outside /opt/cuda and are not covered by this index.",
            "Estate mismatch, recorded 2026-11-28: primo's lane build "
            "scripts default CUDARC_CUDA_VERSION=13040 (the CUDA 13.4 "
            "API level) while the installed toolkit is 13.5.0 "
            "(CUDA_VERSION 13050). cudarc-generated bindings therefore "
            "expose the 13.4 surface; this index documents the "
            "installed 13.5 headers. Pin queries to the bindings' "
            "level when checking what cudarc can call.",
        ],
    }

    headers = sorted(
        f for f in os.listdir(args.include)
        if f.endswith(".h") and os.path.isfile(os.path.join(args.include, f))
        and not f.startswith(SKIP_PREFIXES)
    )[:HEADERS_MAX]

    n_funcs = n_enums = 0
    for fname in headers:
        mod = fname[:-2]  # strip .h
        with open(os.path.join(args.include, fname), errors="replace") as f:
            text = f.read()
        cleaned, docs = clean_header(text)
        members = {}
        for name, entry in parse_prototypes(cleaned, docs):
            if name not in members and len(members) < MEMBERS_MAX:
                members[name] = entry
                n_funcs += 1
        for name, entry in parse_enums(text):
            if name not in members and len(members) < MEMBERS_MAX:
                members[name] = entry
                n_enums += 1
        if members:
            meta["stdlib"][mod] = {"doc": "", "members": members}

    os.makedirs(args.out, exist_ok=True)
    path = os.path.join(args.out, f"{version}.json")
    with open(path, "w") as f:
        json.dump(meta, f, indent=1)
        f.write("\n")
    print(f"WROTE {path} ({n_funcs} functions, {n_enums} enum constants, "
          f"{len(meta['stdlib'])} modules, version {version})")


if __name__ == "__main__":
    main()
