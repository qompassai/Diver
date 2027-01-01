#!/usr/bin/env lua5.1, JIT
-- /qompassai/Diver/lua/types/nvim.lua
-- Qompass AI Diver Nvim Types
--- Neovim API type extensions — type-checker dictionary (never runs).
---
--- Plain-language version: this file never runs -- Neovim never loads it at startup. It is a dictionary of shapes
--- (type annotations) for the lua-language-server type checker, so the editor can offer completions and catch
--- mistakes while you edit. Think of it as the answer key the teacher uses, not a lesson.
---
--- Design principle (2026-10-05 audit): Neovim 0.13 ships comprehensive native LuaCATS annotations in
--- `$VIMRUNTIME/lua/vim/_meta/` (api.gen.lua: 185 vim.api functions, vimfn.gen.lua: 453 vim.fn functions,
--- options.gen.lua: every option, plus vim.lsp.Config, vim.pack.Spec, etc.). This file therefore contains ONLY:
---   1. Types Neovim does not define natively (vim.opt family, gh.Opts, CoxpcallModule).
---   2. Extensions where native types are weak (vim.g/vim.b field lists — native casts them with no fields).
---   3. Aliases in our own namespace that do not conflict with native.
--- It deliberately does NOT redefine vim.api, vim.fn, vim.o, vim.bo, vim.wo, vim.uv, vim.treesitter,
--- vim.diagnostic, vim.fs functions, or vim.pack.Spec — those are native, complete, and generated from source.
--- Redefining them would silently union (not override) field types, creating confusing A|B hovers.
---@module 'types.nvim'
------------------------------------------------------
---@meta

--- Coroutine-safe pcall/xpcall module (coxpcall.nvim style).
---@class CoxpcallModule
---@field pcall fun(f: function, ...: any): boolean, any
---@field running fun(coro?: thread): thread?
---@field xpcall fun(f: function, err: function, ...: any): boolean, any

---@param f function
---@param ... any
---@return boolean success
---@return any ...
function copcall(f, ...)
	-- Runtime note (2026-12-31): this file IS loaded at startup (init.lua
	-- requires `types`), so this definition executes. It must delegate --
	-- a no-op body silently breaks any library that prefers a global
	-- `copcall` over `pcall`: nvim-treesitter's vendored async library
	-- hung :TSInstall on exactly that (its Task:_resume saw a nil status
	-- and left every task suspended forever). Under LuaJIT, copcall is
	-- pcall -- the same equivalence Neovim's own vim.pack uses.
	return pcall(f, ...)
end

---@param f function
---@param err function
---@param ... any
---@return boolean success
---@return any ...
function coxpcall(f, err, ...)
	-- Delegate, like copcall above: the no-op stub was the same defect.
	return xpcall(f, err, ...)
end

--- Options for the `_G.gh` plugin installer helper.
---@class gh.Opts
---@field branch? string
---@field cmd? string[]
---@field data? table|any
---@field event? string[]
---@field ft? string[]
---@field hook? fun(spec?: vim.pack.Spec)
---@field keys? table[]
---@field name? string
---@field opts? table
---@field update? boolean
---@field version? string|vim.Version|vim.VersionRange
-- Runtime note (2027-01-01): this file IS loaded at startup (init.lua
-- requires `types`), so this definition executes. The declaration is
-- checker-only -- the real installer helper is a local in
-- `lua/plugin/init.lua`. As a bare definition it installed a no-op
-- global that any `gh or fallback` probe would capture (the defect
-- class that hung :TSInstall via the `copcall` stub). The `if false`
-- guard keeps the declaration visible to the type checker while the
-- runtime never executes it.
if false then
---@param repo string
---@param opts? gh.Opts
---@return string|vim.pack.Spec
-- selene: allow(global_usage)
function _G.gh(repo, opts) end
end

--- Global plugin variables. Native `vim.g` is cast with no declared fields;
--- this extension documents the plugin variables this config actually uses.
---@alias VimGClipboard
---| 'clip'
---| 'doitclient'
---| 'lemonade'
---| 'osc52'
---| 'pbcopy'
---| 'putclip'
---| 'termux'
---| 'tmux'
---| 'wayclip'
---| 'wl-copy'
---| 'win32yank'
---| 'xclip'
---| 'xsel'
---@class vim.g
---@field clipboard? VimGClipboard
---@field deprecation_warnings? boolean
---@field editorconfig? boolean
---@field git_command_ssh? integer
---@field guipty? boolean
---@field loaded_illuminate? boolean
---@field loaded_netrw? integer
---@field loaded_netrwPlugin? integer
---@field loaded_node_provider? 0|1|integer
---@field loaded_perl_provider? 0|1
---@field loaded_python_provider? 0|1
---@field loaded_ruby_provider? 0|1
---@field mapleader? string
---@field maplocalleader? string
---@field mkdp_markdown_css? string
---@field mkdp_theme? string
---@field node_host_prog? string
---@field perl_host_prog? string
---@field python3_host_prog? string
---@field ruby_host_prog? string
---@field rust_cargo_check_all_targets? boolean
---@field rust_cargo_check_benches? boolean
---@field rust_conceal? boolean
---@field rust_conceal_pub? boolean
---@field rust_playpen_url? string
---@field rust_recommended_style? boolean
---@field rust_shortener_url? string
---@field rustfmt_detect_version? boolean
---@field rustfmt_emit_files? boolean
---@field ruff_makeprg_params? string
---@field semantic_tokens_enabled? boolean
---@field sqlite_clib_path? string
---@field syntax_on? boolean
---@field table_mode_always_active? integer
---@field table_mode_corner? string
---@field table_mode_separator? string
---@field table_mode_syntax? integer
---@field table_mode_update_time? integer
---@field vim_markdown_folding_disabled? integer
---@field vim_markdown_follow_anchor? integer
---@field vim_markdown_frontmatter? integer
---@field vim_markdown_json_frontmatter? integer
---@field vim_markdown_math? integer
---@field vim_markdown_toml_frontmatter? integer
---@field which_key_disable_health_check? integer

--- Buffer-scoped variables. Native `vim.b` is cast with no declared fields.
---@class vim.b
---@field lsp_enable_on_demand? boolean

--- Option accessor. No native `---@class vim.opt` exists; this fills the gap.
---@class vim.opt.Option<T>
---@field append? fun(self: vim.opt.Option<T>, value: any)
---@field get? fun(self: vim.opt.Option<T>): T
---@field remove? fun(self: vim.opt.Option<T>, value: any)

---@class vim.opt
---@field backspace vim.opt.Option<string|string[]>
---@field comments vim.opt.Option<string|string[]>
---@field complete vim.opt.Option<string|string[]>
---@field listchars vim.opt.Option<table<string,string>>
---@field lispwords vim.opt.Option<string|string[]>
---@field nrformats vim.opt.Option<string|string[]>
---@field tags vim.opt.Option<string|string[]>
---@field viminfo vim.opt.Option<string|string[]>

---@class vim.opt_local : vim.opt
---@class vim.opt_global : vim.opt

--- Legacy alias for option method tables (kept for compatibility).
---@class OptionMethods<T>
---@field append? fun(self: OptionMethods<T>, value: any)
---@field comments? OptionMethods<string|string[]>
---@field complete? OptionMethods<string|string[]>
---@field get? fun(self: OptionMethods<T>): T
---@field listchars? OptionMethods<table<string,string>>
---@field lispwords? OptionMethods<string|string[]>
---@field nrformats? OptionMethods<string|string[]>
---@field remove? fun(self: OptionMethods<T>, value: any)
---@field tags? OptionMethods<string|string[]>
---@field viminfo? OptionMethods<string|string[]>

--- vim.fs extensions. Native defines the module functions via `require`;
--- `FindOpts` and `DirEntry` are not natively declared, so they are added here.
---@alias vim.fs.EntryType 'block'|'char'|'directory'|'fifo'|'file'|'link'|'socket'|'unknown'
---@class vim.fs.FindOpts
---@field follow? boolean
---@field limit? number
---@field path? string
---@field stop? string
---@field type? string
---@field upward? boolean
---@class vim.fs.DirEntry
---@field name string
---@field type vim.fs.EntryType

--- vim.v extras. Native provides `vim.v.completed_item` and `vim.v.event`
--- (lowercase); these capitalized names are distinct and do not conflict.
---@class vim.v
---@field completed_item? vim.CompletedItem
---@field event? vim.VEvent
---@class vim.CompletedItem
---@field abbr? string
---@field dup? integer
---@field empty? integer
---@field equal? integer
---@field icase? integer
---@field incomplete? string
---@field info? string
---@field kind? string
---@field menu? string
---@field user_data? any
---@field word string
---@class vim.VEvent
---@class vim.VEventCompleteChanged : vim.VEvent
---@field col? integer
---@field completed_item? vim.CompletedItem
---@field height? integer
---@field row? integer
---@field scrollbar? boolean
---@field size? integer
---@field width? integer
---@class vim.VEventCompleteDonePre : vim.VEvent

--- Options for `vim.notify`. Our own namespace; does not conflict with native.
---@class vim.NotifyOpts
---@field on_open? fun(win: integer)
---@field timeout? integer
---@field title? string

--- Completion-related aliases (our namespace; native does not declare these names).
---@alias vim.CompleteDoneReason string
---@alias vim.CompleteFuncRefresh 'always'
---@class vim.CompleteFuncResult
---@field refresh? vim.CompleteFuncRefresh
---@field words vim.CompleteMatches
---@alias vim.CompleteMatches string[]|vim.CompletedItem[]
---@alias vim.CompleteFuncReturn integer|vim.CompleteFuncResult|vim.CompleteMatches

--- Example of the idiomatic extension pattern (commented out — uncomment and
--- adapt when you need to narrow a native type for a specific use):
---@class vim.lsp.Config
---@field settings? table<string, any>  -- merges with native; same-name fields union
