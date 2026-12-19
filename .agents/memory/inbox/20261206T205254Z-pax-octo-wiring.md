# Octo wiring (seat only, not landed)

Date: 2026-12-06. Agent: Pax (octo wiring lane). Status: built and gated
in a seat copy of diver at hatch `~/workspace/octo-wiring-20261206/seat`
(from mirror HEAD `08038ab7`); NOT landed, NOT pushed. Landing is a
separate per-push Owner act.

## What changed (the future landing pathspec)

- `lua/dev/octo.lua` (new) — diver's octo module: config validation,
  the octo setup table, `:OctoMerge`, `<leader>o*` browse keymaps.
- `lua/plugin/init.lua` — vim.pack specs for pwntester/octo.nvim plus
  its three already-locked load-time requirements (ibhagwan/fzf-lua,
  nvim-lua/plenary.nvim, nvim-tree/nvim-web-devicons), and a
  `plugin_setup` entry calling `require('dev.octo').setup()`. Octo is
  deliberately NOT set up from `dev.setup()`: `init.lua` runs
  `dev.setup()` before `require('plugin')`, when octo is not yet on the
  runtimepath.
- `nvim-pack-lock.json` — `octo.nvim` entry added at rev
  `4b229445735c394ad9659ab28dc9285a26782356` (upstream master at build
  time), version `'master'`.
- `tests/dev/octo.lua` (new) — balanced suite, 8 validation + 8
  adversarial checks.

## Durable discoveries

- At the pinned revision, octo's single-PR merge path
  (`lua/octo/commands.lua` `M.merge_pr`, reached from the
  `<localleader>pm` family) performs NO confirmation; only the stack
  merge confirms. D-1304 (Owner ruling 2026-12-06: in-editor writes are
  Owner acts under per-push discipline) is therefore implemented by
  blanking the `lhs` of all seven merge-class pull-request mappings in
  the octo config — `octo.utils.apply_mappings` skips blank-lhs actions
  — and routing merges through `:OctoMerge`, which requires an explicit
  `vim.fn.confirm` (default Cancel). `dev.octo` refuses
  `confirm_merge = false` at config time.
- With `picker = "fzf-lua"`, octo's fzf-lua picker binds no merge
  action at this revision (grep of `lua/octo/pickers/fzf-lua/` for
  "merge" is empty); the picker `merge_pr` mapping is blanked anyway.
- Octo validates its config in `octo.config` and raises
  ("Octo Configuration Errors") on a bad value, e.g. an unknown picker;
  `dev.octo`'s own validation raises first for the values it owns.
- Octo has no `plugin/` directory: nothing registers until
  `require('octo').setup()` runs, which is why the `plugin_setup` entry
  is the load-bearing wiring point.

## Validation (primo seat, NVIM v0.13.0-dev, 2026-12-06)

Seat staged at primo `~/.local/share/pax/octo-wiring-20261206/` with
seat XDG dirs; primo's live plugin checkouts verified byte-identical
revisions before and after the gate run.

- `tests/dev/octo.lua`: validation 8/8, adversarial 8/8, exit 0.
- Startup gate: `:Octo` and `:OctoMerge` registered, octo loads, live
  config picker `fzf-lua`, all seven merge mappings blank, comment and
  review-submit surfaces intact, no plugin setup failures.
- Planted-error control TRIPPED: `picker = 'bogus-picker'` raises in
  both `dev.octo` validation and octo's own setup.
- Read-only live check BLOCKED (environmental): primo's configured `gh`
  account (PhaedrusFlow) returns HTTP 401 — the token is invalid
  (pre-existing; `gh auth status` agrees). No GitHub write of any kind
  was performed by the lane; write paths verified by config inspection
  and the unit suite's refusal checks only.
- Full record: hatch `~/workspace/octo-wiring-20261206/RECORD.md`.
