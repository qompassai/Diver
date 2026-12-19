-- ~/.config/nvim/lua/config/lang/rust/formatters/leptosfmt.lua
-- Qompass AI Diver leptosfmt Native Formatter Spec
---@module 'config.lang.rust.formatters.leptosfmt'
---@source https://github.com/bram209/leptosfmt
---
--- ELI5: leptosfmt formats the inside of Leptos `view!` macros, which
--- rustfmt cannot parse and therefore leaves untouched. Called with
--- `--stdin` it reads code from stdin and prints the formatted code
--- to stdout. It runs before rustfmt in the rust chain: leptosfmt lays
--- out the macro bodies, rustfmt then formats everything else. Width
--- and tab settings are pinned explicitly to the house style (120
--- columns, 4 spaces) instead of leptosfmt's defaults. Files without
--- Leptos macros pass through unchanged.

---@type FormatterSpec
return {
    allow_empty = false,
    args = { '--stdin', '--max-width', '120', '--tab-spaces', '4' },
    automatic = true,
    cmd = 'leptosfmt',
    cwd = nil,
    decode = nil,
    env = {},
    exit_codes = { 0 },
    extension = 'rs',
    mode = 'stdin',
    output = 'stdout',
    pre_transform = nil,
    root_markers = { 'Cargo.toml', '.git' },
}
