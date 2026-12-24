# /qompassai/Diver/lua/config/lang/rattle/rules/diver_rules.py
# Qompass AI Diver Rattle Estate Rules
# -------------------------------------
#
# Estate-authored rattle rules: the rule collection Diver ships for
# rattle beside rattle's builtin collections. Rattle loads a rule from
# a qualified selector (`module:rule-name`); the rules in this module
# are enabled in Diver's baseline by qualified selector (see
# ../pyproject.toml, the config of record), and the editor wiring puts
# this directory on the rattle process's PYTHONPATH so the module
# resolves (lua/config/lang/rattle/linters/rattle.lua and
# lua/config/lang/rattle/init.lua). Each rule's fixtures are the VALID
# and INVALID cases on the class, executed by test_diver_rules.py
# through rattle's own testing harness.

from __future__ import annotations

from pathlib import Path

import libcst as cst
from libcst.metadata import ParentNodeProvider

from rattle.rule import Invalid, LintRule, Valid
from rattle.rules.helpers import dotted_name

_OLLAMA_MODULE = "ollama"
_OLLAMA_ENV_PREFIX = "OLLAMA_"


def _is_ollama_module(name: str) -> bool:
    return name == _OLLAMA_MODULE or name.startswith(f"{_OLLAMA_MODULE}.")


def _ollama_env_name(node: cst.BaseExpression) -> str | None:
    """The env name a node holds, when it is an OLLAMA_* string literal."""
    if not isinstance(node, cst.SimpleString):
        return None

    value = node.evaluated_value
    if isinstance(value, str) and value.startswith(_OLLAMA_ENV_PREFIX):
        return value

    return None


def _is_os_environ(node: cst.BaseExpression) -> bool:
    return (
        isinstance(node, cst.Attribute)
        and isinstance(node.value, cst.Name)
        and node.value.value == "os"
        and node.attr.value == "environ"
    )


def _target_holds(target: cst.CSTNode, node: cst.CSTNode) -> bool:
    """Whether an assignment-style target holds `node`, possibly wrapped
    in one level of tuple/list unpacking."""
    if target is node:
        return True

    if isinstance(target, (cst.Tuple, cst.List)):
        return any(
            isinstance(element, (cst.Element, cst.StarredElement))
            and element.value is node
            for element in target.elements
        )

    return False


class NoOllamaAlias(LintRule):
    """Flag Python that reaches a model through the ollama alias.

    Rose is the estate's only serving surface: Python written against
    it imports rose's own client surface and reads ROSE_* environment
    names. The ollama package and OLLAMA_* environment names are the
    upstream alias for the same wire and are not used.

    The matching contract is deliberately narrow, and the fixtures pin
    both sides of each boundary:

    - Imports: absolute `import ollama[...]` and `from ollama[...]
      import ...` statements. Relative imports name local modules, and
      dynamic imports (`importlib.import_module`, `__import__`) are
      not static statements; neither is flagged.
    - Env reads: `os.environ[...]` subscripts in a load position,
      `os.getenv(...)`, and `os.environ.get(...)`, each with a string
      literal key starting with `OLLAMA_`. Only `os.`-rooted spellings
      are matched (a bare `environ` bound by `from os import environ`
      is not), non-literal keys cannot be known statically, and a
      subscript that only stores (assignment, annotation, deletion,
      or loop target) is a write, not a read.

    There is no autofix: leaving the alias is a human decision about
    what the code should talk to instead, not a rewrite.
    """

    MESSAGE = (
        "Do not use the ollama alias '{target}'; rose is the estate's only "
        "serving surface (rose / ROSE_* only)."
    )

    METADATA_DEPENDENCIES = (ParentNodeProvider,)

    VALID = [
        Valid(
            """
            import os

            HOST = os.environ["ROSE_HOST"]
            """
        ),
        Valid(
            """
            import os

            HOST = os.getenv("ROSE_HOST")
            """
        ),
        Valid(
            """
            import ollama_utils

            client = ollama_utils.Client()
            """
        ),
        Valid(
            """
            from os import environ

            HOST = environ["OLLAMA_HOST"]
            """
        ),
        Valid(
            """
            import os

            os.environ["OLLAMA_HOST"] = "http://127.0.0.1:11434"
            """
        ),
        Valid(
            """
            import os

            VALUE = os.environ["OLLAMA"]
            """
        ),
        Valid(
            """
            import os


            def read(name):
                return os.environ[name]
            """
        ),
        Valid(
            """
            from .ollama import Client
            """
        ),
        Valid(
            """
            import os

            del os.environ["OLLAMA_HOST"]
            """
        ),
        Valid(
            """
            import importlib

            ollama = importlib.import_module("ollama")
            """
        ),
    ]

    INVALID = [
        Invalid(
            """
            import ollama
            """,
            expected_message=(
                "Do not use the ollama alias 'ollama'; rose is the estate's "
                "only serving surface (rose / ROSE_* only)."
            ),
        ),
        Invalid(
            """
            import ollama as client
            """,
            expected_message=(
                "Do not use the ollama alias 'ollama'; rose is the estate's "
                "only serving surface (rose / ROSE_* only)."
            ),
        ),
        Invalid(
            """
            import ollama.types
            """,
            expected_message=(
                "Do not use the ollama alias 'ollama.types'; rose is the "
                "estate's only serving surface (rose / ROSE_* only)."
            ),
        ),
        Invalid(
            """
            from ollama import Client
            """,
            expected_message=(
                "Do not use the ollama alias 'ollama'; rose is the estate's "
                "only serving surface (rose / ROSE_* only)."
            ),
        ),
        Invalid(
            """
            from ollama.chat import ChatRequest
            """,
            expected_message=(
                "Do not use the ollama alias 'ollama.chat'; rose is the "
                "estate's only serving surface (rose / ROSE_* only)."
            ),
        ),
        Invalid(
            """
            import os

            HOST = os.environ["OLLAMA_HOST"]
            """,
            expected_message=(
                "Do not use the ollama alias 'OLLAMA_HOST'; rose is the "
                "estate's only serving surface (rose / ROSE_* only)."
            ),
        ),
        Invalid(
            """
            import os

            HOST = os.getenv("OLLAMA_HOST")
            """,
            expected_message=(
                "Do not use the ollama alias 'OLLAMA_HOST'; rose is the "
                "estate's only serving surface (rose / ROSE_* only)."
            ),
        ),
        Invalid(
            """
            import os

            MODELS = os.environ.get("OLLAMA_MODELS", "rose")
            """,
            expected_message=(
                "Do not use the ollama alias 'OLLAMA_MODELS'; rose is the "
                "estate's only serving surface (rose / ROSE_* only)."
            ),
        ),
        Invalid(
            """
            import os

            os.environ["OLLAMA_HOST"] += ":11434"
            """,
            expected_message=(
                "Do not use the ollama alias 'OLLAMA_HOST'; rose is the "
                "estate's only serving surface (rose / ROSE_* only)."
            ),
        ),
        Invalid(
            """
            import os

            URL = "http://" + os.environ["OLLAMA_HOST"]
            """,
            expected_message=(
                "Do not use the ollama alias 'OLLAMA_HOST'; rose is the "
                "estate's only serving surface (rose / ROSE_* only)."
            ),
        ),
    ]

    def should_lint_file(self, source: bytes, path: Path) -> bool:
        del path
        return b"ollama" in source or b"OLLAMA" in source

    def visit_Import(self, node: cst.Import) -> None:
        for alias in node.names:
            name = dotted_name(alias.name)
            if name is not None and _is_ollama_module(name):
                self.report(alias, self.MESSAGE.format(target=name))

    def visit_ImportFrom(self, node: cst.ImportFrom) -> None:
        if node.relative or node.module is None:
            return

        name = dotted_name(node.module)
        if name is not None and _is_ollama_module(name):
            self.report(node.module, self.MESSAGE.format(target=name))

    def visit_Call(self, node: cst.Call) -> None:
        if not node.args:
            return

        func = node.func
        is_getenv = (
            isinstance(func, cst.Attribute)
            and isinstance(func.value, cst.Name)
            and func.value.value == "os"
            and func.attr.value == "getenv"
        )
        is_environ_get = (
            isinstance(func, cst.Attribute)
            and func.attr.value == "get"
            and _is_os_environ(func.value)
        )
        if not (is_getenv or is_environ_get):
            return

        name = _ollama_env_name(node.args[0].value)
        if name is not None:
            self.report(node.args[0].value, self.MESSAGE.format(target=name))

    def visit_Subscript(self, node: cst.Subscript) -> None:
        if not _is_os_environ(node.value):
            return

        if len(node.slice) != 1 or not isinstance(node.slice[0].slice, cst.Index):
            return

        key = node.slice[0].slice.value
        name = _ollama_env_name(key)
        if name is None or self._is_store_target(node):
            return

        self.report(key, self.MESSAGE.format(target=name))

    def _is_store_target(self, node: cst.Subscript) -> bool:
        """Whether this subscript only stores: an assignment, annotation,
        deletion, or loop target (an augmented assignment reads first,
        so it is not a store). Wrappers between the subscript and the
        owning statement -- tuple/list unpacking, a starred element, an
        AssignTarget -- are climbed through, and the owning statement
        must actually hold this node as a target, so a subscript in a
        value that merely sits under an assignment is still a read."""
        holder: cst.CSTNode = node
        parent = self.get_metadata(ParentNodeProvider, node)
        if isinstance(parent, cst.StarredElement):
            parent = self.get_metadata(ParentNodeProvider, parent)
        if isinstance(parent, (cst.Tuple, cst.List)):
            holder = parent
            parent = self.get_metadata(ParentNodeProvider, parent)
            if isinstance(parent, cst.StarredElement):
                parent = self.get_metadata(ParentNodeProvider, parent)
        if isinstance(parent, cst.AssignTarget):
            parent = self.get_metadata(ParentNodeProvider, parent)

        if isinstance(parent, cst.Assign):
            return any(_target_holds(target.target, holder) for target in parent.targets)
        if isinstance(parent, cst.AnnAssign):
            return _target_holds(parent.target, holder)
        if isinstance(parent, cst.Del):
            return _target_holds(parent.target, holder)
        if isinstance(parent, (cst.For, cst.CompFor)):
            return _target_holds(parent.target, holder)

        return False



__all__ = [
    "NoOllamaAlias",
]
