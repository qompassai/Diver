# /qompassai/Diver/lua/config/lang/rattle/rules/test_diver_rules.py
# Qompass AI Diver Rattle Estate Rules Tests
# -------------------------------------------
#
# Runs the fixtures embedded in diver_rules.py (each rule's VALID and
# INVALID cases) through rattle's own testing harness. Run with the
# rattle tool's interpreter, from any directory:
#
#   PYTHONPATH=<this directory> \
#     ~/.local/share/uv/tools/rattle-lint/bin/python \
#     -m unittest discover -s <this directory> -v
#
# The diver spec shard (tests/busted/unit/lang_rattle_spec.lua) pins
# the editor half of the contract; these tests pin the Python half.

from __future__ import annotations

import unittest

from rattle.testing import add_lint_rule_tests_to_module

from diver_rules import NoOllamaAlias

add_lint_rule_tests_to_module(globals(), [NoOllamaAlias()])

if __name__ == "__main__":
    unittest.main()
