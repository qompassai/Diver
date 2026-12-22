# :ShaderPreview one-shot loop landed in dev.vulkan (2026-12-01)

Change: new `lua/dev/vulkan/preview.lua` + `:ShaderPreview` command
wired in `lua/dev/vulkan/init.lua`; hermetic test
`tests/vulkan/vulkan_preview.lua` (12/12) + README entries. Built
under the night fan-out window (Owner ruling 2026-12-01 07:47 PT,
shader-tooling walk Decision 4; PLAN.md §3.2 in
`~/workspace/theodolite-shader-tooling-20261201/`).

What it does: rebuilds torogao-render3d's still renderer so the
crate's build.rs compiles the shaders on disk with the build's own
glslc argv, renders the toon fixture once, shows the PNG via
config.ui.image, and records the frame SHA-256 the renderer prints.
Fail-closed: a compile error sets buffer diagnostics and names the
failure; the previous frame is reported as stale, never current.
Fixture resolves via opts → setup() → the
`TOROGAO_RENDER3D_TOON_FIXTURE` env var (the same variable
render3d's proving tests read).

Durable discoveries:

- The still renderer's cargo bin target is `render3d-toon-still`
  (a `[[bin]]` declaration in torogao-render3d's Cargo.toml), NOT
  the file-derived `toon_still`: `cargo build --bin toon_still`
  exits 101 ("no bin target named"). preview.lua resolves the
  declared name from Cargo.toml (`M.bin_name_for`), falling back to
  the file-derived default.
- Trial on primo (live config, headless, fixture
  `~/.local/share/pax/g1-toon-fixture-20261124`): baseline frame
  sha256 0653ba285934d4681410e6516e763dc1057a869f15a348e170965697612badea;
  TOON_SPEC_EXPONENT 48.0→16.0 changed it to
  49b074618c50261ce9c8e44010d9628877735e6b37e72f921c2ed792f539615e;
  exact revert restored 0653ba28… byte-for-byte; a planted compile
  error failed closed at the build stage with 1 parsed finding and
  never displaced the last good frame.
- Pre-existing breakage, not from this change: the five sibling
  tests in tests/vulkan/ assert a `tests/lua/` layout
  (`dir:match('^(.*)/tests/lua$')`) and fail at that assert on the
  live config under both documented invocation routes, before any
  module loads. The new test uses the tests/vulkan/ layout.
- At landing, live `~/.config/nvim` (not a git repo) and this repo's
  main carried byte-identical copies of the touched vulkan files
  (init.lua sha256 1577f9186a9c…, tests/vulkan/README.md
  40b259c1f74a…), so the edits applied cleanly onto main 999e12e0.

Validation commands:

- `stylua --check --syntax All --column-width 120 --line-endings Unix --indent-type Spaces --indent-width 4 --quote-style AutoPreferSingle --call-parentheses Always --collapse-simple-statement Never --space-after-function-names Never --sort-requires <file>` — clean on all three Lua files.
- `nvim --headless -u NONE -i NONE -l tests/vulkan/vulkan_preview.lua` — 12/12.
- `lua-language-server --check=lua/dev/vulkan --checklevel=Error --configpath=.luarc.json` — no problems (root .luarc profile; not the promoted-Any strict run).
- Full-config headless startup: `:ShaderPreview`, `:VulkanCompile`, `:VulkanStatus` all register (exists == 2).
