-- /qompassai/Diver/lua/config/lang/python/lint.lua
-- Qompass AI Diver Python Linter Config
---@module 'config.lang.python.lint'
--
-- Python's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	python = { 'bandit', 'dmypy', 'flake8', 'mypy', 'pycodestyle', 'pylint', 'rattle', 'ruff', 'vulture' },
}
