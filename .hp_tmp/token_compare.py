#!/usr/bin/env python3
"""Prove two Lua files differ only in formatting.

Tokenizes both files preserving string contents verbatim, dropping
comments and all whitespace outside strings, then compares the token
streams. Exit 0 = formatting-only difference (or identical).
"""
import sys


def tokens(src: str) -> list:
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if c in " \t\r\n":
            i += 1
            continue
        if src.startswith("--", i):
            if src.startswith("--[[", i):
                end = src.find("]]", i + 4)
                i = n if end == -1 else end + 2
            else:
                end = src.find("\n", i)
                i = n if end == -1 else end + 1
            continue
        if c in "'\"":
            j = i + 1
            buf = [c]
            while j < n:
                buf.append(src[j])
                if src[j] == "\\":
                    j += 1
                    if j < n:
                        buf.append(src[j])
                elif src[j] == c:
                    j += 1
                    break
                j += 1
            out.append("".join(buf))
            i = j
            continue
        if src.startswith("[[", i):
            end = src.find("]]", i + 2)
            j = n if end == -1 else end + 2
            out.append(src[i:j])
            i = j
            continue
        j = i
        while j < n and src[j] not in " \t\r\n'\"":
            if src.startswith("--", j):
                break
            j += 1
        out.append(src[i:j])
        i = j
    return out


def canon(token: str) -> str:
    """Canonicalize a simple double-quoted string to single quotes.

    StyLua's AutoPreferSingle rewrites "x" as 'x' when the content
    has no single quote and no escapes; that is formatting, not a
    semantic change, so both spellings canonicalize to one form.
    """
    if (
        len(token) >= 2
        and token[0] == '"'
        and token[-1] == '"'
        and "'" not in token[1:-1]
        and "\\" not in token[1:-1]
    ):
        return "'" + token[1:-1] + "'"
    return token


def main() -> int:
    a = [canon(t) for t in tokens(open(sys.argv[1], encoding="utf-8").read())]
    b = [canon(t) for t in tokens(open(sys.argv[2], encoding="utf-8").read())]
    if a == b:
        print("TOKEN-IDENTICAL (formatting-only difference)")
        return 0
    print(f"TOKEN STREAMS DIFFER: {len(a)} vs {len(b)} tokens")
    for idx, (x, y) in enumerate(zip(a, b)):
        if x != y:
            print(f"first divergence at token {idx}: {x!r} vs {y!r}")
            break
    return 1


if __name__ == "__main__":
    sys.exit(main())
