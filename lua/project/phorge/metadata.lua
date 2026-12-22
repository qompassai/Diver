-- /qompassai/Diver/lua/project/phorge/metadata.lua
-- Qompass AI Diver Phorge Wizard Metadata
---@module 'project.phorge.metadata'
-- The wizard's descriptive data, kept as data: every platform,
-- output, language, file type, and framework the panel can list
-- carries a short description here, frameworks additionally a
-- docs link, shipped examples, a two-letter mark, and a colour.
-- The mark names a logo card in the module's assets/ directory
-- (an estate-rendered PNG initial card, with a pre-rendered
-- terminal-cell art rendering beside it); render code never
-- hard-codes a description. A framework listed by the catalogue
-- without an entry here fails the wizard spec.
-- SPDX-License-Identifier: Apache-2.0
local M = {}

-- ── 2. Constants (alphabetical) ───────────────────────────────────
---File types for the Writing platform. `format` names the
---writing module's format; docx/txt carry no generator and are
---listed so the step names them as unavailable, never silently
---absent. Order is the step's row order.
M.FILETYPES = {
	{ available = true, description = 'Markdown source (.md); the native format of the writing pipeline.', ext = 'md', format = 'markdown', mark = 'Md' },
	{ available = true, description = 'LaTeX source (.tex) for journal and publisher typesetting.', ext = 'tex', format = 'latex', mark = 'Te' },
	{ available = true, description = 'Standalone HTML (.html) for web posting and review copies.', ext = 'html', format = 'html', mark = 'Ht' },
	{ available = true, description = 'MDX (.mdx): Markdown with embedded components, for docs sites.', ext = 'mdx', format = 'mdx', mark = 'Mx' },
	{ available = false, description = 'Word .docx has no generator in the writing pipeline; export from Markdown instead.', ext = 'docx', format = nil, mark = 'Dc' },
	{ available = false, description = 'Plain .txt has no generator in the writing pipeline; Markdown is the plain-text source.', ext = 'txt', format = nil, mark = 'Tx' },
}

---Framework metadata by framework name (the catalogue's
---framework segment). Every entry: colour (hex), description
---(one line), docs (official documentation URL), examples
---(shipped work built with it), mark (logo-card initials).
M.FRAMEWORKS = {
	actix = { color = '#5C2D91', description = 'Actor-model HTTP web framework for Rust, built on Tokio.', docs = 'https://actix.rs/docs/', examples = 'The actix/examples repository; production services listed at actix.rs.', mark = 'Ac' },
	axum = { color = '#E05D44', description = 'Ergonomic web framework from the Tokio team, built on Tower middleware.', docs = 'https://docs.rs/axum', examples = 'The tokio-rs/axum example suite; widely used in production Rust services.', mark = 'Ax' },
	bevy = { color = '#2A475E', description = 'Data-driven game engine for Rust built on an entity-component-system core.', docs = 'https://bevy.org/learn/', examples = 'The official Bevy example gallery and the community showcase at bevy.org.', mark = 'Be' },
	clap = { color = '#F0B429', description = 'Command-line argument parser for Rust, derive or builder API.', docs = 'https://docs.rs/clap', examples = 'The CLIs of ripgrep, fd, and bat are built on clap.', mark = 'Cl' },
	dioxus = { color = '#E96036', description = 'React-inspired UI library for web, desktop, and mobile apps in Rust.', docs = 'https://dioxuslabs.com/learn/0.6/', examples = 'The Dioxus website and the example apps in the Dioxus repository.', mark = 'Di' },
	egui = { color = '#7FB069', description = 'Immediate-mode GUI library: the whole UI is redrawn every frame.', docs = 'https://docs.rs/egui', examples = 'The egui demo at egui.rs; the Rerun viewer is built on egui.', mark = 'Eg' },
	embassy = { color = '#3D5A80', description = 'Async embedded framework for Rust: executor, HAL traits, and drivers.', docs = 'https://embassy.dev/book/', examples = 'Embassy example firmware for STM32, nRF, and RP2040 boards.', mark = 'Em' },
	fyrox = { color = '#8E44AD', description = 'Feature-rich 3D game engine with a visual editor, written in Rust.', docs = 'https://fyrox-book.github.io/', examples = 'The Fyrox example games and the game Station Iapetus.', mark = 'Fy' },
	gpui = { color = '#084CC5', description = 'GPU-accelerated UI framework from the Zed team; this estate builds dual-surface apps on it.', docs = 'https://docs.rs/gpui', examples = 'The Zed code editor is built on GPUI.', mark = 'Gp' },
	iced = { color = '#4285F4', description = 'Elm-inspired cross-platform GUI library for Rust.', docs = 'https://book.iced.rs/', examples = 'System76 COSMIC desktop applications are built on iced (libcosmic).', mark = 'Ic' },
	leptos = { color = '#EF3939', description = 'Full-stack, fine-grained reactive web framework for Rust.', docs = 'https://book.leptos.dev/', examples = 'The Leptos book examples and the leptos.dev site itself.', mark = 'Le' },
	loco = { color = '#D64541', description = 'Rails-style convention-over-configuration framework on Axum and SeaORM.', docs = 'https://loco.rs/docs/', examples = 'The Loco SaaS starter and demo applications in the Loco repository.', mark = 'Lo' },
	macroquad = { color = '#F2C14E', description = 'Minimal, raylib-inspired game library for Rust; easy to learn, quick to ship.', docs = 'https://docs.rs/macroquad', examples = 'The macroquad example collection and many itch.io jam games.', mark = 'Ma' },
	poem = { color = '#6C5CE7', description = 'Full-featured Rust web framework with OpenAPI support, from the SeaQL org.', docs = 'https://docs.rs/poem', examples = 'The poem examples in the poem-web repository.', mark = 'Po' },
	ratatui = { color = '#FFB86B', description = 'Terminal UI library for Rust, the maintained successor of tui-rs.', docs = 'https://ratatui.rs/', examples = 'The gitui and bottom (btm) terminal tools are built on ratatui.', mark = 'Ra' },
	relm4 = { color = '#3584E4', description = 'GTK4 application framework for Rust with Elm-inspired components.', docs = 'https://relm4.org/book/', examples = 'The Relm4 book component examples and its example applications.', mark = 'Re' },
	rmcp = { color = '#00A67E', description = 'The official Rust SDK for the Model Context Protocol (MCP).', docs = 'https://docs.rs/rmcp', examples = 'This estate MCP fleet is built on rmcp.', mark = 'Rm' },
	rocket = { color = '#D33847', description = 'Web framework for Rust with type-safe routing, guards, and fairings.', docs = 'https://rocket.rs/guide/', examples = 'The Rocket example suite in the rocket repository.', mark = 'Ro' },
	rtic = { color = '#9B59B6', description = 'Real-Time Interrupt-driven Concurrency framework for embedded Rust.', docs = 'https://rtic.rs/', examples = 'The RTIC example firmware collection for Cortex-M targets.', mark = 'Rt' },
	salvo = { color = '#26A69A', description = 'Rust web framework built on hyper, with routing trees and OpenAPI.', docs = 'https://salvo.rs/guide/', examples = 'The Salvo example collection in the salvo repository.', mark = 'Sa' },
	slint = { color = '#2379F4', description = 'Declarative GUI toolkit with its own markup language, for desktop and embedded.', docs = 'https://docs.slint.dev/latest/docs/slint/', examples = 'The Slint printer and energy-monitor demos.', mark = 'Sl' },
	sycamore = { color = '#FF7A59', description = 'Reactive web framework for Rust and WebAssembly, SolidJS-inspired.', docs = 'https://sycamore.dev/book/', examples = 'The example applications in the Sycamore repository.', mark = 'Sy' },
	tauri = { color = '#24C8DB', description = 'Desktop and mobile apps with a web frontend and a small Rust core.', docs = 'https://v2.tauri.app/', examples = 'The shipped applications in the awesome-tauri showcase.', mark = 'Ta' },
	threejs = { color = '#049EF4', description = 'The standard JavaScript and WebGL 3D library for the browser.', docs = 'https://threejs.org/docs/', examples = 'The threejs.org example gallery and countless production WebGL sites.', mark = 'Th' },
	uniffi = { color = '#E66000', description = 'Mozilla tool that generates foreign-language bindings from Rust code.', docs = 'https://mozilla.github.io/uniffi-rs/', examples = 'Firefox application-services components ship to Swift and Kotlin via UniFFI.', mark = 'Un' },
	warp = { color = '#5E81AC', description = 'Composable web framework on hyper, built from filter combinators.', docs = 'https://docs.rs/warp', examples = 'The warp example collection in the warp repository.', mark = 'Wa' },
	yew = { color = '#83C760', description = 'React-like component framework for building Rust WebAssembly web apps.', docs = 'https://yew.rs/docs/', examples = 'The Yew example applications, including its TodoMVC.', mark = 'Ye' },
}

---Short language descriptions (the language step's cards).
M.LANGUAGES = {
	rust = { description = 'Rust: the estate default language; every fleet tool and engine is Rust (edition 2024).', mark = 'Rs' },
	typescript = { description = 'TypeScript: typed JavaScript, here for browser-side 3D (threejs).', mark = 'Ts' },
}

---Outputs by id: label, one-line description, and the mark of
---the output's representational art card (a windowed app, a
---terminal, a shelf of books, a client/server link, a server
---stack, a manuscript page, a sealed grant document). The
---output vocabulary is fixed; availability is derived from
---the cells.
M.OUTPUTS = {
	application = { description = 'A runnable application: desktop app, game, or web app, per the platform.', label = 'application', mark = 'Ap' },
	grant = { description = 'A grant submission: funder, sections, and format, generated by the writing pipeline.', label = 'grant submission', mark = 'Gr' },
	library = { description = 'A library or bindings crate other code links against.', label = 'library', mark = 'Li' },
	manuscript = { description = 'A research manuscript: journal, article type, and format, generated by the writing pipeline.', label = 'research manuscript', mark = 'Ms' },
	mcp = { description = 'An MCP server: a tools/list surface other agents connect to (rmcp).', label = 'MCP server', mark = 'Mc' },
	script = { description = 'A command-line tool or terminal application that runs and exits (or a TUI).', label = 'script', mark = 'Sc' },
	service = { description = 'A web service: an HTTP API or backend that stays running.', label = 'service', mark = 'Sv' },
}

---Platforms in step order. Writing is the documentation
---platform: manuscripts and grant submissions live here.
M.PLATFORMS = {
	{ description = 'Programs that run on this machine: desktop apps, games, command-line tools, libraries, MCP servers.', glyph = '󰍹', id = 'desktop', label = 'Desktop', mark = 'De' },
	{ description = 'Programs that run in a browser or are served over HTTP: web apps and web services.', glyph = '󰖟', id = 'web', label = 'Web', mark = 'We' },
	{ description = 'Phone and tablet applications: Android apps from the template cells (the Slint android-app cell today).', glyph = '󰄜', id = 'mobile', label = 'Mobile', mark = 'Mo' },
	{ description = 'Documentation-style projects: research manuscripts and grant submissions, generated as files, not programs.', glyph = '󰼭', id = 'writing', label = 'Writing', mark = 'Wr' },
}

---The standard output ids offered per platform, in step
---order; the wizard greys the ones no cell backs.
M.OUTPUTS_BY_PLATFORM = {
	desktop = { 'application', 'script', 'library', 'mcp', 'service' },
	mobile = { 'application' },
	web = { 'application', 'service', 'script', 'library', 'mcp' },
	writing = { 'manuscript', 'grant' },
}

return M
