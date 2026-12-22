# TODO

## 2026-12-18 - Blank-buffer departure keys (f r a w p), <leader>m TUI menu, zoxide finding surface (Owner rulings)

Three Owner rulings landed in one lane (research proposal adopted
in part at 17:26, finding standard at 17:27, TUI key corrected to
<leader>m at 17:32):

- Blank-buffer keys: new `lua/config/mappings/blankmap.lua`
  (registered in mappings/init.lua) installs buffer-local single
  keys through the _core watch/install idiom, only while a buffer
  is unnamed, normal-buftype, and content-empty: f = find file
  (nav.fzf.files, the <leader>nf act), r = recent files
  (<Cmd>browse oldfiles, the <Leader>fo act), a = AI agents pick +
  launch (:AiAgents, the <Leader>ah act), w = a writing-template
  picker (core.select over writemap's creation acts: JournalNew,
  JournalReview, ManuscriptNew, ManuscriptOutline, ReviewNew,
  SubmissionChecklist), p = the Phlow front-end
  (project.phorge.open_phlow, the <leader>nd act). b/g/e/t/q were
  researched and not ruled; s stays reserved for a session-restore
  act that does not exist; u was superseded by <leader>m below.
- TUI menu: new `lua/config/mappings/menumap.lua` holds the TUI
  registry (one row per TUI: name, argv, dir behaviour root/cwd/
  none; adding a TUI is a one-row change). <leader>m (global) and
  :TuiMenu open the selector (core.select, same idiom as w); the
  launch runs the argv in a near-fullscreen config.ui.float
  terminal and closes back to the origin buffer on exit. Seed
  rows: Bacon, Btop, Dust, Htop, Lazygit, Ncdu, Phlow TUI, Ranger,
  Tig, Yazi — all verified installed. The Phlow row points at
  /opt/phlow/bin/phlow tui: crates/phlow-tuios is a library with
  no binary or built artefact; the installed binary's tui
  subcommand (the :PhorgeTui route) is the route that runs.
  <leader>m census: no exact <leader>m map existed; the family
  occupant <leader>md (config.lang.lua's global "Modernize
  deprecated Neovim APIs") is untouched — <leader>m is installed
  with the installer's recorded override, so once the Lua module
  has loaded, bare <leader>m resolves after 'timeoutlen' while
  <leader>md still fires on its full sequence. core.report()
  carries the record.
- Finding standard (fzf + ripgrep + zoxide): fzf was already the
  picker and every grep act was already ripgrep-backed (fzf
  live_grep shells rg --json; nav.ripgrep shells rg); zoxide
  0.11.0 was installed and shell-integrated (fish + bash) but had
  no config integration. Added to config.nav.fzf:
  M.zoxide_projects (:NativeFzfZoxide, <leader>nz) — frecent
  directories in zoxide's own ranking, entered through the same
  enter_project sink the projects scan uses (extracted, behaviour
  unchanged); M.zoxide_explorer (:NativeFzfZoxideExplorer,
  <leader>nZ) — pick a frecent directory and open/relocate the
  native explorer at it (nt.toggle(path)). M.projects keeps its
  ~/projects scan semantics: its contract is that directory, so
  the scan stays; directory picking at large is zoxide-ranked now.

Specs: new shard tests/busted/unit/config_mappings_blankmap_spec.lua
(29 checks: blankness predicate, exact key set, template list,
registry shape + seed rows + dir behaviours, resolve_dir,
registry-validator adversarial cases). Live probes (headless, real
config): 35/35 — keys present/absent per buffer class, w picker
lists the six templates, p opens phorge://phlow-status, <leader>m
picker lists the ten TUIs, zoxide explorer/projects flows land on
the picked directory, btop launches in the float and the float
closes back to the origin buffer on job stop. Backups:
.bak-20261218-blankbuf beside init.lua, navmap.lua, nav/fzf.lua,
TODO.md.

Phlow build-out gaps (reported, not built — a follow-on
commission): the ai.phlow socket API (session.start,
workflow.submit, approval.request) has no endpoint in Phlow
1.0.0, so the front-end offers no session list, attach, or
approval flow; the status dashboard is read-only (run/tui/board
are separate commands, not actions inside the float) and does not
refresh in place.

## 2026-12-18 - Android keymaps gated to Android projects, moved to <leader>b; emulator start/stop are commands only (Owner ruling)

The Android suite's keymaps used to sit under `<leader>a`, mixed into
the AI group, installed in every session: the eager stubs in
`lua/utils/init.lua` were global, and `setup_keymaps()` in
`lua/dev/apps/android/commands.lua` installed global maps whenever
suite setup ran - and `lua/dev/init.lua` runs it at startup. The
Owner ruled from his which-key screenshot (archived at
`.archive/whichkey-leader-a-android-ai-20261218.png`, sha256
f0bcb9a7031040ef3937d282a6c544ad0bd14aa655c5102d33050c47dea95b0d;
see `.archive/NOTE.md`): Android maps only in Android projects, the
group moves to `<leader>b` (b for build), emulator start/stop become
commands, not keymaps.

What changed:

- Detection: a buffer is in an Android project when `vim.fs.root`
  finds one of `settings.gradle`, `settings.gradle.kts`,
  `AndroidManifest.xml`, `gradlew` upward from it - the markers the
  suite's own tooling keys on (gradle readers, the manifest
  lazy-load autocmd, `util.find_gradlew`). The list lives twice, in
  step: `ROOT_MARKERS` in `commands.lua` and the gate call in
  `utils/init.lua`.
- `commands.lua` `setup_keymaps()`: installs only when the current
  buffer passes the root check (this also cures the startup-buffer
  pollution from dev/init's eager setup), buffer-locally, under
  `<leader>b`: bb Build release, bc Clean project, bd Run doctor,
  br Run debug, bs Capture screen. The ae/ax emulator maps are gone.
- `utils/init.lua`: the global `<leader>a*` stubs are replaced by a
  `utils.gated_commands` attach (the config's per-buffer gate helper,
  first user) that installs the same `<leader>b*` set as buffer-local
  lazy stubs in Android-project buffers, covering buffers opened
  after startup. `<leader>b` had no occupants (bb/bd buffer maps
  were removed in an earlier tidy), so nothing was shadowed.
- Emulator commands: none created - they already existed behind the
  maps. Suite setup generates the per-action family from the action
  list; the names are camelCase because `actions.snake_to_pascal`
  uppercases only post-underscore letters, so they are
  `:AndroidstartEmulator` / `:AndroidstopEmulator` (siblings:
  `:AndroidbuildRelease`, `:AndroidrunDebug`, ...), plus
  `:AndroidAction start_emulator` and the `:Android` menu. An
  earlier draft of this change added self-deleting stub commands
  under PascalCase names; that was reverted in the same act - the
  stubs overwrote the real commands and destroyed them on first
  invocation (the suite is loaded by dev/init, outside the utils
  `ensure` the stub pattern relies on).

Edited files (backup suffix `.bak-20261218-android-b-gate` beside
each): `lua/utils/init.lua`, `lua/dev/apps/android/commands.lua`,
`TODO.md` (this entry).

Restore: copy each `.bak-20261218-android-b-gate` back over its file.

Verification: headless probes against the live config - (a) plain
/tmp buffer: Android map census (global + buffer) zero under both
prefixes, `<leader>ab` reads as the AI Builder map, AI maps ai/av/am
present, both emulator commands exist, dispatch to the action's own
refusal (`Android SDK is not defined.` - no SDK env on this machine,
nothing launched, no emulator process), identical to the
`:AndroidAction start_emulator` control, and survive invocation;
(b) Android fixture project (`settings.gradle.kts` + `gradlew` +
`app/build.gradle.kts` + manifest): all five maps present
buffer-locally with their descs in a plain notes.txt buffer (gate
path) and in the module build file, no be/bx maps anywhere; a
fixture buffer opened after startup from a plain session gains the
maps and the plain buffer stays clean. Spec suite and startup time:
see the run figures in the closing report of this change (baseline
before: 672 successes / 4 failures / 0 errors, run 20261218-171542;
startup ~120 ms median of 5).

Known behaviour, not changed: in command context the config's ERROR
notify surfaces the Android actions' refusal text as the command's
error (`Vim:Android SDK is not defined.`); calling the action
directly runs clean. Pre-existing for every suite command
(`:AndroidAction` behaves the same).

## 2026-12-18 - Treesitter <Leader>t keymaps archived; markdown rendering toggle at <Leader>tm (Owner ruling)

The Treesitter keymaps under `<Leader>t` are archived for the time
being. The full Treesitter surface under that prefix was two
keymaps, both owned by `lua/config/ui/decor.lua` (`M.setup`):
`<Leader>te` "TS end labels toggle" and `<Leader>ti` "TS inline
node info". Only the registrations were removed; the archive holds
them byte-identical plus the full pre-change decor.lua:
`.archive/20261218-treesitter-leader-t/` (NOTE.md,
decor-leader-t-keymaps.lua, decor.lua.pre-archive). Treesitter
itself is untouched - parsers and highlighting
(`lua/config/core/tree.lua`) and decor's other features (end
labels and `:DecorEndLabelsToggle`, function signs, context
provider, `af`/`if` textobjects, `gn`/`gN`/`g-` selection) all stay
live. The test group sharing the prefix (`<Leader>tt` Run test,
`<Leader>tT` Run all tests, `<Leader>tn` Neotest) is not
Treesitter and stays.

Markdown rendering toggle added: the config's renderer is the
native `lua/config/ui/render.lua` (the render-markdown.nvim
replacement), which already exposes a per-buffer `M.toggle()`
over the `vim.b.diver_markdown_render` attach flag. `M.setup()`
now registers `<Leader>tm` "Toggle markdown rendering" calling
it. `<Leader>t` itself was not used as a direct map: it is the
live prefix of the test group, and a direct map there would make
every test key wait out the timeout. No spec pinned any of the
three keys, so no spec text changed.

Edited files (backup suffix `.bak-20261218-ts-archive-mdtoggle`
beside each):

- `lua/config/ui/decor.lua` - the two keymap registrations
  removed, one-line archive pointers left in their place.
- `lua/config/ui/render.lua` - `<Leader>tm` registered in
  `M.setup()`.

Restore: copy each `.bak-20261218-ts-archive-mdtoggle` back over
its file; for the keymaps alone, follow
`.archive/20261218-treesitter-leader-t/NOTE.md`.

Verification: headless full-config probe - `maparg` empty for
`<Leader>te`/`<Leader>ti`; `<Leader>tm` present with desc "Toggle
markdown rendering"; test group and `:DecorEndLabelsToggle`
intact; treesitter highlighter active on a Lua buffer; on a
Markdown buffer the toggle driven through the keymap flips the
attach flag and the render namespace extmarks 10 -> 0 -> 10.
Spec suite run 20261218-172316: 672 successes / 4 failures /
0 errors across 40 shards, identical to the pre-change baseline
(failures are the known pre-existing a2a_agent_card_spec x3,
mcp_declared_spec x1). Warm headless startup ~121 ms median
after vs ~165 ms before (noisy box; no regression).

## 2026-12-18 - Mapping descriptions no longer carry the *map owner prefix (Owner ruling)

Mapping descriptions installed through `lua/config/mappings/_core.lua`
used to be prefixed with the owning module's name at install time
(`desc = owner .. ': ' .. entry.desc`), so which-key showed e.g.
`genmap: Change window directory`. The Owner ruled the prefix noise:
`M.install` now installs `entry.desc` verbatim. The per-module `desc`
literals were already clean; the prefix existed only at that one
construction point (line 196). `M.report()`'s own report lines and the
error notify in `M.watch` still name the owner - those are report
output, not mapping descriptions, and were left alone. Non-module
qualifiers (`Explorer: `, `Tmux: `, `Quickfix: ` / `Location list: `)
are descriptive text, not map names, and were also left alone.

Edited files (backup suffix `.bak-20261218-nomap-prefix` beside each):

- `lua/config/mappings/_core.lua` - one line: the prefix construction.
- `tests/nav/core_nav.lua`, `tests/nav/navmap_availability.lua` -
  four spec expectations that pinned the prefixed installed descs,
  updated to the unprefixed text in the same act.

Restore: copy each `.bak-20261218-nomap-prefix` back over its file.

Verification: headless full-config probe - 164 installed normal-mode
descs, 0 matching `^[a-z]+map: `; `<Leader>cd` reads exactly
`Change window directory`. Spec suite run 20261218-160554: 670
successes / 4 failures / 0 errors, identical to the pre-change
baseline run 20261218-155637 (failures are the known pre-existing
a2a_agent_card x3 + mcp_declared x1). `tests/nav/navmap_availability.lua`
passes all 26 checks including its updated `dd` expectation.

Known pre-existing staleness in `tests/nav/core_nav.lua`, NOT caused
by this change and left untouched: the file dies at line 206
(`Loopback fixture starts`) because it spawns
`tests/searx_fixture.py`, which now lives at
`tests/python/searx_fixture.py`; and its line-262 expectation still
targets the old ddxmap `<Leader>hs` self-check mapping, which an
earlier change moved to lintmap as `<Leader>xc` with the text
`Run config tiger check`. Only the `ddxmap: ` prefix was stripped
from that expectation, to keep it format-consistent.

Fixed 2026-12-18 (Owner commission; backups
`tests/nav/core_nav.lua.bak-20261218-corenav-fix` and
`TODO.md.bak-20261218-corenav-fix`): the fixture path now reads
`tests/python/searx_fixture.py`, and the line-262 expectation now
checks lintmap's `<Leader>xc` against `Run config tiger check`,
verified against the installed mapping. The repair census found
three more stale references of the same class in the same file,
fixed in the same act: `require('mappings')` is now
`require('config.mappings')` (the module's current home; the old
name no longer resolves), the dummy command created beside the
check is now `ConfigTigerCheck` (the command the mapping actually
runs), and the header annotation reads `tests.nav.core_nav`.
Verified: `nvim --headless -u NONE -i NONE -l tests/nav/core_nav.lua`
prints `PASS: 67 core/navigation checks` (exit 0); spec suite run
20261218-161620 totals 670 successes / 4 failures / 0 errors,
shard-identical to the 20261218-160554 baseline - no delta, as
expected, since core_nav.lua is a standalone `nvim -l` self-test,
not a busted shard. Same-class drift in a sibling doc, named not
edited: `tests/nav/README.md` still lists `<leader>hs` (line 60)
and `:ConfigSelfCheck` (line 48) under keymaps/commands covered.
That README drift is now also repaired (2026-12-18, Owner ruling;
backup `tests/nav/README.md.bak-20261218-nav-readme-fix`): the
commands list reads `:ConfigTigerCheck`, the keymaps list reads
`<leader>xc` (moved to the end to keep the list alphabetical), and
the census found one more stale entry of the same class — the
dirring source-map line still named the removed `lua/utils/nav`,
now dropped (the module lives at `lua/config/nav/dirring`; the
test's negative check that `require(utils.nav)` fails is unchanged).

## 2026-12-18 - 0.14 Capability features enabled per-server (Owner ruling)

The defensive global defaults in `lua/config/core/lsp.lua` (document
colors / inlay hints / inline completion off unless the matching
`vim.g` flag is set) stay as they are. The 2026-12-18 Capability audit
live-probed which enabled servers actually advertise those providers,
and the supporters now opt in per-server: an `on_attach` in each
server's `lsp/*.lua` calls `vim.lsp.<feature>.enable(true, { bufnr })`.
Config `on_attach` runs after the LspAttach autocmd that applies the
global default, and capability instantiation is scheduled after both,
so the per-server enable wins for that server's buffers only.

Edited files (backup suffix `.bak-20261218-capability-on` beside each):

- document_color: dot_ls, html_ls, json_ls, lua_ls, svelte_ls
- inlay_hint: blueprint_ls, clangd_ls, crates_ls, glsld_ls, gop_ls,
  lua_ls, rustana_ls, svelte_ls, texlab_ls, tombi_ls, z_ls
- inline_completion: lemminx_ls

Restore: copy each `<name>.lua.bak-20261218-capability-on` back over
`<name>.lua` in `lsp/`, or delete the inserted `on_attach` block /
lines (pure insertions, see the diffs against the backups).

Servers the probe could not capture (installed but no initialize in
the probe window, or not installed on primo) were NOT edited on a
guess; they stay on the defensive default until measured.

## 2026-12-18 - AI consolidation: harness keys moved under <Leader>a (Owner ruling)

Backups beside each edited file: suffix `.bak-20261218-aiconsolidate`
(`lua/config/mappings/harnessmap.lua`, `lua/ai/agents.lua`,
`lua/ai/init.lua`).

<Leader>a is now the AI home. The census found <Leader>a already
shared: ai.media's keys (ai/am/at/av, already AI) and Android's global
keys (ab/ac/ad/ae/ar/as/ax, not AI, left untouched). The five
harnessmap bindings moved from <Leader>h* to <Leader>a*, global scope
(scope 0, so they show and work from a blank buffer):

- `<Leader>hh` -> `<Leader>ah` - AI agents: pick + launch (:AiAgents)
- `<Leader>hl` -> `<Leader>al` - AI agents: launch active harness (:AiAgentLaunch)
- `<Leader>hu` -> `<Leader>au` - AI agents: set active harness (:AiAgentUse)
- `<Leader>hc` -> `<Leader>aC` - AI agents: configure active harness (:AiAgentConfig)
- `<Leader>hs` -> `<Leader>aS` - AI agents: status (:AiAgentStatus)

Collision resolutions: h/l/u carried over at the same letter; c and s
shifted case because <Leader>ac (Android: Clean project) and
<Leader>as (Android: Capture screen) are occupied globally. Note
<Leader>au is shadowed buffer-locally on arduino buffers by
config/lang/arduino.lua's upload map (the same pre-existing pattern
as arduino's <Leader>ab shadowing Android's build key).

Also updated where the old keys were written down: the key list in
ai.agents' status float (`lua/ai/agents.lua`) and the ai.agents
description in `lua/ai/init.lua` now say <Leader>a.

Deliberately NOT moved (reported to the Owner, not silently left):

- Phorge/Phlow keys stay at `<Leader>nn` (New project) and
  `<Leader>nd` (Phlow front-end) in phorgemap: Phorge is the project
  surface, and the n family (nn creation, nd front-end, np find) is
  its home; the :Phorge* commands are unchanged.
- LocalLeader AI surfaces are a different prefix and buffer-local by
  design: ai.builder <LocalLeader>ab/aB, ai.a2a sdks
  <LocalLeader>aa*, aimap <LocalLeader>ai (inline-completion toggle).
  Pre-existing note: builder's <LocalLeader>ab loses its maparg guard
  race to Android's <Leader>ab stub when maplocalleader is a space;
  <LocalLeader>aB (AiBuildResume) does register.

To restore: in harnessmap.lua change the five lhs back to
<Leader>hc/hh/hl/hs/hu and revert the two text updates in
lua/ai/agents.lua and lua/ai/init.lua (or copy the three
`.bak-20261218-aiconsolidate` files back).

## 2026-12-18 - Native visuals: direct-tty Sixel writer, cell animation, f3d turntables (Owner commission)

All in the live config only. Backups beside the edited file:
`lua/config/ui/image.lua.bak-20261218-nativevisuals`,
`TODO.md.bak-20261218-nativevisuals`. New module:
`lua/config/ui/visuals.lua`. New specs:
`tests/busted/unit/config_ui_visuals_spec.lua` (25 checks, pure
helpers only).

1. `:ImagePreviewSixel` / `<Leader>iv` no longer use `:!`. The old
   route replayed chafa's output as text and mangled the Sixel DCS
   stream. `config.ui.image` now encodes with chafa to a temp file
   and writes the payload directly to the terminal at the configured
   cell position (row 2, right-aligned 42x16 box), erasing the region
   on CursorMoved / WinScrolled / BufLeave / WinLeave / TabLeave /
   VimLeavePre. Two mechanism facts proven on this machine:
   - Chafa wraps its payload in terminal-management sequences when
     it can probe a real terminal; `visuals.pure.sixel_frame`
     extracts exactly the DCS span (first ESC P through its ESC \
     terminator) and frames it with save/position/restore.
   - Since Neovim 0.10, Lua runs in an embedded server process with
     no controlling terminal (`/dev/tty` fails ENXIO); the writer
     resolves the parent TUI process's pty from /proc/<ppid>/fd and
     writes there, caching the path. Sixel limits are stated in the
     module header: palette-quantized, no per-pixel alpha. Cell size
     defaults to foot's measured 8x18 px; override with
     `image.cell_width` / `image.cell_height`.

2. `:ImagePreviewAnimate [file] [COLSxROWS]` plays a GIF (or a
   sprite sheet sliced by the optional grid) as truecolour
   half-block cells in a scratch split: ImageMagick decodes, Lua
   paints buffer lines + extmarks. `:ImagePreviewAnimateStop` and
   `:ImagePreviewAnimateToggle` are the controls; leaving or wiping
   the preview buffer stops the timer. CPU guards are named in
   `config.ui.visuals`: 20 fps cap, 48 frames max, 4,096 cells max.

3. `:ImagePreviewTurntable [model] [sixel|still|animate]` renders a
   model file (glb/gltf/obj/stl/ply/fbx/dae/off) offscreen with f3d
   (12 azimuth frames, `--output` only, no f3d window), then plays
   the turntable through the cell animator; `sixel`/`still` shows
   the first frame through the Sixel writer instead. No argument
   takes the model file under the cursor / current buffer.

Proof captures (construction/proof class, primo
`/tmp/nativevisuals-proof/shots2/`): `sixel_1.png` (SPRITE-TEST
card as real Sixel pixels over the test.png buffer),
`anim_1.png` vs `anim_3.png` (test GIF's sprite in two positions),
`turn_1.png` vs `turn_3.png` (boombox.glb in two azimuth poses).

## 2026-12-18 - Leader tidy: mail <Leader>a/c removed, debug/lint off blank buffers, conflict report moved to <Leader>k (Owner ruling)

Five rulings from the Owner on 2026-12-18, all in the live config only.
Backups beside each edited file: suffix `.bak-20261218-leadertidy`.

1. `<Leader>a` (+MailAttachment) and `<Leader>c` (MailConfig) mappings
   removed from `lua/comms/mail.lua`. The `:MailAttachment` and
   `:MailConfig` commands remain the access path; `<Leader>p`
   (MailPreview) is unchanged. Exact lines removed:

   From `M.defaults()`:

   ```lua
   attachment = '<leader>a',
   config = '<leader>c',
   ```

   From `M.setup()`:

   ```lua
   vim.keymap.set('n', mappings.attachment, '<cmd>MailAttachment<cr>', {})
   vim.keymap.set('n', mappings.config, '<cmd>MailConfig<cr>', {})
   ```

   To restore: re-add the two defaults entries and the two keymap.set
   lines (the setup lines go directly above the MailPreview keymap.set).

2. Debug on `<Leader>d` no longer appears on a blank buffer. In
   `lua/config/core/dap/init.lua` the ten `<leader>d*` mappings (dB, db, dc, dh, dl,
   dp, dr, dR, ds, dt) were plain global `vim.keymap.set` calls in
   `create_mappings()`; they are now a `leader_mappings` table installed
   buffer-locally by `refresh_leader_mappings()` on source buffers only
   (buftype empty, filetype set, not a native dir buffer), refreshed from
   the existing BufEnter/FileType autocmds. The <F5>-<F12> debug keys
   stay global. Note: `<Leader>dP`/`<Leader>dn` on a blank buffer are
   navmap's directory-ring keys (desc 'Nav:'), not debug, and are
   untouched. To restore the globals: turn the table entries back into
   direct `vim.keymap.set` calls in `create_mappings()` and drop the
   refresh calls.

3. Lintmap on `<Leader>x` no longer appears on a blank buffer. In
   `lua/config/mappings/lintmap.lua` the nine `<Leader>x*` entries (xd,
   xl, xq, xx, xt, xv, xc, xo, xw) moved from the global
   `core.install(OWNER, 0, ...)` in `M.setup()` into `attach()`, under
   the existing `core.source(bufnr)` gate, so they install buffer-locally
   on source buffers only. Descs and rhs are unchanged. To restore:
   move the entries back into a global install in `M.setup()`.

4. Mapping conflict report moved from `<Leader>mi` to `<Leader>k`
   (moved, not archived; `k` was verified free across the whole leader
   census). One line in `lua/config/mappings/genmap.lua`:

   ```lua
   -- old
   { lhs = '<Leader>mi', rhs = core.report, desc = 'Mapping conflict report' },
   -- new
   { lhs = '<Leader>k', rhs = core.report, desc = 'Mapping conflict report' },
   ```

## 2026-12-18 - Removed mappings: <Leader>bb and <Leader>bd (Owner ruling)

Removed from `lua/config/mappings/genmap.lua` by Owner ruling on 2026-12-18.
Reason: near-pointless on a lone blank buffer - the `bb` picker has only the
current buffer to choose from, and `bd` on a lone blank buffer is immediately
replaced by a fresh empty buffer. Logged here to revisit / restore later.

- `<Leader>bb` - desc 'Choose buffer', rhs = `buffers` (local helper below).
  Mapping lived at genmap.lua line 151; helper at lines 11-27.
- `<Leader>bd` - desc 'Close buffer without force', rhs = `<Cmd>bdelete<CR>`.
  Mapping lived at genmap.lua line 152.

Exact mapping lines removed:

```lua
{ lhs = '<Leader>bb', rhs = buffers, desc = 'Choose buffer' },
{ lhs = '<Leader>bd', rhs = '<Cmd>bdelete<CR>', desc = 'Close buffer without force' },
```

The `buffers()` helper, removed with the mapping (it was referenced only by
`<Leader>bb`), verbatim from this tree's genmap.lua:

```lua
local function buffers()
	local items = {}
	for _, bufnr in ipairs(api.nvim_list_bufs()) do
		if vim.bo[bufnr].buflisted then
			local name = api.nvim_buf_get_name(bufnr)
			items[#items + 1] = {
				label = name ~= '' and name or ('[No name] ' .. bufnr),
				run = function()
					if api.nvim_buf_is_valid(bufnr) then
						api.nvim_set_current_buf(bufnr)
					end
				end,
			}
		end
	end
	core.select(api.nvim_get_current_buf(), items, 'Buffers')
end
```

To restore: re-add the helper with the other local functions at the top of
genmap.lua and re-add the two mapping lines in `M.setup()`'s install table.

## 2026-12-18 - Octo removed: GitHub surface folded into dev/git.lua (Owner ruling)

octo.nvim is deleted and its diver surface is folded natively into
`lua/dev/git.lua` as the bounded `M.github` section (Owner ruling
2026-12-18; review of record: hatch
`~/workspace/octo-replacement-review-20261218/REVIEW.md`).

Folded (all gh-backed; read-only except the guarded merge):

- `<Leader>oi` -> :GitHubIssues, `<Leader>on` -> :GitHubNotifications,
  `<Leader>op` -> :GitHubPRs, `<Leader>or` -> :GitHubRepos,
  `<Leader>os` -> :GitHubSearch. The keymaps are now owned by
  `lua/config/mappings/gitmap.lua`; the left-hand sides are unchanged.
  Notifications go through `gh api notifications` (no `gh` command
  exists); the lists run `gh ... list --json` in the repo root and
  present through the shared `config.nav.fzf.fzf_pick` picker.
- :OctoMerge -> :GitHubMerge: the D-1304 confirm gate (default Cancel)
  ported into dev.git, its tail now `gh pr merge`. It is the only
  GitHub write in the config; the silent merge path octo shipped is
  gone rather than blanked out of a plugin at a pinned revision.
- Governance tests ported: `tests/dev/octo.lua` (16 checks) became
  `tests/dev/git_github.lua` (16 checks, same half/half split).

Deleted:

- `lua/dev/octo.lua` (246 lines; preserved at
  `lua/dev/octo.lua.bak-20261218-octo-fold` beside the original path).
- The octo.nvim spec and its `plugin_setup` entry in
  `lua/plugin/init.lua`, the `octo.nvim` entry in
  `nvim-pack-lock.json`, and the on-disk plugin at
  `~/.local/share/nvim/site/pack/core/opt/octo.nvim` (180 files,
  ~44,500 lines of Lua, formerly loaded eagerly at every startup).
  plenary.nvim, fzf-lua and nvim-web-devicons stay: neotest, sshfs and
  the UI use them.

The registered surface dev/octo.lua owned, verbatim, for the record
(full file in the backup named above):

```lua
    local browse = {
        { cmd = 'Octo issue list', desc = 'Octo: list issues', lhs = '<leader>oi' },
        { cmd = 'Octo notification list', desc = 'Octo: list notifications', lhs = '<leader>on' },
        { cmd = 'Octo pr list', desc = 'Octo: list pull requests', lhs = '<leader>op' },
        { cmd = 'Octo repo list', desc = 'Octo: list repositories', lhs = '<leader>or' },
        { cmd = 'Octo search', desc = 'Octo: search GitHub', lhs = '<leader>os' },
    }
```

plus `:OctoMerge` (nargs '*', args merge|queue|rebase|squash,
desc 'Merge the current PR via octo, with D-1304 confirmation'),
backed by `M.merge` in the same file.

Standing condition (from the review): if the github section of
dev/git.lua ever grows write flows beyond the merge guard, it splits
back out to `dev/git/github.lua` rather than swelling git.lua.

Lost with the plugin, knowingly: octo's rendered PR/issue buffers,
in-buffer review submission with inline comments, comment threads and
reactions. Reading views and CLI-form wrappers (`gh pr review`,
`gh issue comment`) may grow back behind the same confirm discipline
if ever wanted; a threaded in-buffer review application is not to be
attempted.

## 2026-12-18 - Retired: the 8 phantom git commands and their keys (Owner ruling)

Finding F3 of the git.lua trim review (hatch
`~/workspace/gitlua-trim-review-20261218/REVIEW.md`): `M.setup()` in
`lua/dev/git.lua` registered eight commands whose callbacks called six
methods -- `M.conflict_next`, `M.conflict_resolve`, `M.hunk_nav`,
`M.hunk_reset`, `M.hunk_stage`, `M.permalink_copy` -- that were defined
nowhere in the config, so every invocation errored with "attempt to
call a nil value". The Owner first said implement, then reversed
within the minute (2026-12-18 12:00 PT): RETIRE.

Removed from `lua/dev/git.lua` `M.setup()` (registrations) and from
`lua/config/mappings/gitmap.lua` (keys):

- `:GitConflictNext` (`<Leader>gn`) - was to jump to the next conflict
  marker via `M.conflict_next()`.
- `:GitConflictOurs` (`<Leader>go`) - was to resolve the current file
  with `git checkout --ours` via `M.conflict_resolve('ours')`.
- `:GitConflictTheirs` (`<Leader>gt`) - same, `--theirs`, via
  `M.conflict_resolve('theirs')`.
- `:GitHunkNext` (`]h`) / `:GitHunkPrev` (`[h`) - was to jump between
  diff hunks via `M.hunk_nav(1)` / `M.hunk_nav(-1)`.
- `:GitHunkReset` (`<Leader>gR`) - was to discard the hunk under the
  cursor via `M.hunk_reset()`.
- `:GitHunkStage` (`<Leader>gS`) - was to stage the hunk under the
  cursor via `M.hunk_stage()`.
- `:GitPermalink` (`<Leader>gp`, range) - was to copy a github.com
  permalink for the line/range via `M.permalink_copy(opts)`.

The gitmap header's remit line was corrected to match the surviving
surface (blame, history, status, GitHub lists). The five `<Leader>o*`
GitHub keys from the Octo fold are untouched and still resolve, as do
all six `:GitHub*` commands.

Test gap closed: `tests/git/git.lua`'s EXPECTED_COMMANDS listed only
12 of the 26 registered commands and no check enumerated the full
set, which is how the phantoms survived. The list is now the complete
18-command registered set, a validation check fails on any unlisted
command in the git namespace, and an adversarial check pins the
retired commands and methods absent. Proven by falsifier: the new
suite run against the pre-retirement config failed exactly those two
new checks, naming all eight phantoms.

To restore: re-add the registrations and keys from the backups
(`lua/dev/git.lua.bak-20261218-retire8`,
`lua/config/mappings/gitmap.lua.bak-20261218-retire8`) -- but the
methods were never written, so restoring means implementing
`M.conflict_next/conflict_resolve/hunk_nav/hunk_reset/hunk_stage/
permalink_copy` first, and adding the commands to EXPECTED_COMMANDS.


## 2026-12-18 - Named gap: ai.phlow socket API has no endpoint in Phlow 1.0.0

`lua/ai/phlow/` (client/schemas/transports) speaks a versioned socket
API -- session.start, session.stop, workflow.submit, approval.request,
artifact.get, debug.start -- but the installed Phlow 1.0.0
(/opt/phlow/bin/phlow) exposes no such server: its surface is the CLI
(status / run / check / tui / lane-status), `phlow serve` (stdio MCP,
already declared in ai.mcp.declared_servers), and `phlow a2a-serve`.
Nothing in the config requires ai.phlow, and no phlow socket exists on
the box.

The Phorge front-end (lua/project/phorge/phlow.lua, :Phorge and
friends, <leader>nd) therefore drives the CLI surface only, and offers
no session list, attach, or approval flow. Revisit if Phlow grows the
socket server the client was written against; until then the client
library stays dormant and unclaimed. Relatedly, lua/ai/phlow/gui.lua's
PhlowGui* commands drive phlow-gui-driver / phlow-gui-replay binaries
that are not installed; the module self-reports that when invoked.


## 2026-12-18 - Language configs restructured: one directory per language

`lua/config/lang/` is now one directory per language, and each
language's formatter / linter / scip / bsp / dap pieces live inside
its own directory:

- `lua/config/lang/<lang>/init.lua` - the language module (was the
  flat `lua/config/lang/<lang>.lua`; module names unchanged, the
  FileType loader is untouched).
- `<lang>/format.lua` / `<lang>/lint.lua` - that language's slice of
  the old literal `formatters_by_ft` / `linters_by_ft` tables. The
  frameworks in `lua/formatters/init.lua` and `lua/linters/init.lua`
  merge the fragments eagerly in alphabetical directory order and
  assert on duplicate filetypes. Per-tool definition files live with each tool's primary language in
  `lua/config/lang/<lang>/formatters/` and
  `lua/config/lang/<lang>/linters/` (one home per tool, chosen by the
  placement rule in the 2026-12-19 migration; `lua/formatters/` and
  `lua/linters/` keep the engines, catalog and infrastructure).
- `<lang>/dap.lua` - the language's DAP backend (was flat in
  `lua/config/core/dap/`). `lua/config/core/dap/init.lua` resolves `config.lang.<name>.dap`
  first, then the legacy `dap.<name>`; the adapter foundations
  (gdb/lldb/cortex-debug/probe-rs/firefox) and the session framework
  stay in `lua/config/core/dap/`.
- `<lang>/scip.lua` - the language's SCIP indexer definition,
  extracted from the inline IIFEs in `lua/dev/scip/config.lua`;
  `default_indexers()` assembles them by require in the same order.
- BSP servers moved to their owning language: cargo ->
  `rust/bsp.lua`, gradle -> `java/bsp.lua`, swift -> `swift/bsp.lua`,
  bloop/mill/sbt/scalacli -> `scala/bsp/`. Named exceptions: bazel
  and pants stay in `lua/dev/bsp/servers/` (no owning language), as
  does the shared `util.lua`.

Registry bookkeeping followed the move: the diver-dap and diver-dev
rockspecs ship the modules under their new names/paths,
`scripts/registry_exceptions.lua` carries config-layer entries for
the new files, and `scripts/check_registries.lua` (R4) resolves DAP
catalog backends in their lang home. `scripts/registry_fixture.lua`
plants were re-pointed at the fragments (zig format, asm lint) and
its stale space-indented anchors corrected to the files' tab
indentation; the mcp plant seeds a minimal mcpservers.json5 when the
tree ships none. The generated `coverage.lua` was regenerated
(byte-identical to a regeneration on the pre-restructure tree).

Verification: a deterministic before/after probe dump (full
formatters_by_ft, linters_by_ft, both module_sources, all 14 SCIP
indexers with evaluated args, BSP registry, 35 DAP module surfaces,
27 lang module surfaces) differs only in the 7 intended BSP module
paths. check_registries: 67 failures vs 69 at baseline (coverage
staleness and the verse not-shipped entry cured; `dap.d` renamed to
`config.lang.d.dap`, the same pre-existing unwritten-module gap).
Lang coverage validation + adversarial suites 13/0 each; the
registry fixture catches all 31 plants (sole miss: the clean-copy
control, i.e. the tree's standing registry debt). Spec suite:
failures exactly the pre-existing four (a2a_agent_card_spec x3,
mcp_declared_spec x1). Warm headless startup ~117 ms median, from
~168 ms before.

To restore: copy back from `.archive/20261218-lang-restructure/`
(whole pre-restructure trees of lua/config/lang, lua/formatters,
lua/linters, lua/config/core/dap, lua/dev/scip, lua/dev/bsp, plus
scripts/registry_exceptions.lua and the touched tests/scripts), and
revert scripts/check_registries.lua, scripts/registry_fixture.lua
and the two rockspecs from the same archive where present.

## 2026-12-18 - Format buffer key removed; <Leader>c code-action group archived (Owner ruling)

Two rulings from the Owner on 2026-12-18, live config only, from his
which-key screenshot (archived as
`.archive/whichkey-format-and-code-actions-20261218.png`).

Removed: the buffer-local `<LocalLeader>cf` 'Format buffer' map in
`lua/config/mappings/lintmap.lua`. The Owner formats on write, so the
manual map was dead weight; with its only caller gone, the
`format_buffer` helper went with it. Nothing else in the lint/format
surface moved: `<LocalLeader>cl` (Lint current filetype), `cr` (Reset
runner lint diagnostics), `cu` (Update a linter), `ci` (Buffer
lint/format tools) and `cx` (Cancel lint and format jobs) are separate
registrations and stay, as do genmap's `<Leader>fm`/`<Leader>fM` and
the `:Format` command family. Format-on-write is untouched and
probe-verified: the BufWritePre autocmd 'Single owner: run the
ordered save-format stage pipeline' (lua/formatters/init.lua) still
arms.

Archived, temporarily ("for the time being"): the `<Leader>c`
code-action group. `lua/utils/codeactions.lua` moved unchanged to
`.archive/20261218-codeactions/lua/utils/codeactions.lua`; the
NOTE.md there carries the full inventory and restore path. Gone from
the live tree: its maps `<Leader>ca/cA/cC/cK/cP`, its commands
:CodeActionsHere/:CodeActionClients/:CodeActionKinds/
:CodeActionPreview, the eager wiring in `lua/utils/init.lua`, the
`utils.codeactions` entries in the utils rockspec and rocks README,
and lspmap's `<LocalLeader>lc` 'Code actions here' map (its backing
command was :CodeActionsHere). LSP code-action capability itself is
untouched — servers still offer actions; lspmap's `<LocalLeader>la`
picker and `<LocalLeader>lk` :LspCodeActionAudit stay live, as do
`<Leader>cd/cj/cJ`.

One mid-flight collision, cured in the act: the parallel Android
`<Leader>b` lane rewrote `lua/utils/init.lua` from a stale read and
briefly clobbered this change's wiring edit; the edit was re-applied
onto the lane's version and re-verified, so the file now carries both
lanes' changes.

Backups: `.bak-20261218-fmt-ca-archive` beside every edited file.
Verification: headless probe — all removed maps/commands absent,
survivors present, format-on-write autocmd present. Spec suite
(run 20261218-172738): 672 successes / 4 failures / 0 errors,
failures exactly the pre-existing four (a2a_agent_card_spec x3,
mcp_declared_spec x1) — identical to the pre-change baseline
(run 20261218-171951). Warm headless startup ~115 ms median,
from ~120 ms before.
