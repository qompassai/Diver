# Diver command sets

Diver's user commands are named `<Set><Member>` in PascalCase. This page is the
taxonomy of record (command audit, 2026-12-01). In the editor, `:DiverCommandSets`
prints the same sets computed from the live session, so it cannot drift; this page
is the human-readable snapshot and the naming rules.

## Naming rules

1. New commands take the set prefix of their family and a PascalCase member name.
2. A name that matches no set lands in Other in `:DiverCommandSets` — that is the
   audit signal to add a set or rename.
3. Renames keep the old spelling as a registered alias (see the Android set: the
   pre-2026-12-01 lowercase forms are aliases of the PascalCase commands).
4. Deliberate subsystem namespaces keep their prefix even inside a family:
   `Dbg*` is the security-scanned debug bridge, distinct from plain `Debug*` DAP;
   `Gcommit`/`Ge`/`Gpull` are personal short forms inside the Git set.

## AI and agents (45) — rose, phlow/MCP, agent cards, Hugging Face

:A2aAgents, :A2aCancel, :A2aOrchestrate, :A2aSdkInstall, :A2aSdks, :A2aTasks, :AcpAgents, :AcpCancel, :AcpContextBrowse, :AcpContextScaffold, :AcpPrompt, :AcpRegistryRefresh, :AcpStart, :AcpStop, :Agx, :AiBuild, :AiBuildResume, :AiImage, :AiMedia, :AiQuarantine, :AiScan, :AiTts, :AiVideo, :HfDatasets, :HfDocs, :HfDownload, :HfModels, :HfPapers, :HfUpdateCheck, :HfUpload, :HfValidate, :HfXetStatus, :McpAdd, :McpDisable, :McpEnable, :McpInstall, :McpRemove, :McpSearch, :McpServers, :McpTools, :RoseAgent, :RoseAsk, :RoseCheck, :RoseFlow, :RoseStop

## Android (18) — Android project actions (generated per action id)

:Android, :AndroidAction, :AndroidBspStatus, :AndroidBuildRelease, :AndroidCaptureScreen, :AndroidClean, :AndroidDescribeProject, :AndroidDoctor, :AndroidDumpLayout, :AndroidOpenStudioFile, :AndroidRefreshDependencies, :AndroidRunCli, :AndroidRunDebug, :AndroidShowInfo, :AndroidStartEmulator, :AndroidStopEmulator, :AndroidStudioCheck, :AndroidUninstall — canonical PascalCase since the 2026-12-01 audit (the census snapshot showed the lowercase forms the snake_to_pascal caret bug produced; every lowercase form remains registered as a legacy alias)

## Build and tools (14) — cargo, build-server protocol, Vulkan toolchain

:Bootdev, :BspBuild, :Cargo, :CargoDocs, :CargoUpdateCheck, :CargoValidate, :VulkanCompile, :VulkanLayers, :VulkanLsp, :VulkanRoseExplain, :VulkanRosePipeline, :VulkanRoseReview, :VulkanStatus, :VulkanToolchain

## Comms (6) — mail clients and composition

:EmailClient, :MailAttachment, :MailConfig, :MailPreview, :MailSendHtml, :MailSendText

## Data (32) — database attach, query and inspection

:DB, :DBDetach, :DBInfo, :DBUrl, :DuckdbAttach, :DuckdbDetach, :DuckdbInfo, :DuckdbRun, :DuckdbSchema, :DuckdbTables, :DuckdbTerminal, :MysqlAttach, :MysqlDetach, :MysqlInfo, :MysqlRun, :MysqlSchema, :MysqlTables, :MysqlTerminal, :PsqlAttach, :PsqlDetach, :PsqlInfo, :PsqlRun, :PsqlSchema, :PsqlTables, :PsqlTerminal, :SqliteAttach, :SqliteDetach, :SqliteInfo, :SqliteRun, :SqliteSchema, :SqliteTables, :SqliteTerminal

## Debug (27) — DAP sessions; Dbg* is the security-scanned debug bridge

:DbgBreak, :DbgBspTargets, :DbgKill, :DbgLaunch, :DbgQuarantine, :DbgSessions, :DebugBreakpoint, :DebugBreakpointClear, :DebugBreakpointCondition, :DebugContinue, :DebugDisconnect, :DebugHover, :DebugLoad, :DebugLogpoint, :DebugPause, :DebugRepl, :DebugRestart, :DebugRun, :DebugRunLast, :DebugScopes, :DebugStatus, :DebugStepBack, :DebugStepInto, :DebugStepOut, :DebugStepOver, :DebugStop, :DebugTerminate

## Diver (9) — the config itself: book, docs, tests, the set listing

:DiverBook, :DiverDocs, :DiverDocsUpdate, :DiverTest, :DiverTestAll, :SyncDocs, :SyncStatus, :SyncUpdateCheck, :SyncValidate

## Formatting (8) — formatter management and invocation

:Format, :FormatDisable, :FormatEnable, :FormatInfo, :FormatLsp, :FormatStop, :FormatValidate, :QmlFormat

## Games and media tools (5) — external game/media tool front ends

:Games, :GamesDoctor, :Tic80Run, :Tic80Stop, :Tic80Watch

## Git and VCS (24) — git and jujutsu; Gcommit/Ge/Gpull/Gpush are the short personal forms

:Gcommit, :Ge, :GitBlame, :GitConflictNext, :GitConflictOurs, :GitConflictTheirs, :GitDocs, :GitHunkNext, :GitHunkPrev, :GitHunkReset, :GitHunkStage, :GitLog, :GitPermalink, :GitUpdateCheck, :GitValidate, :GitXetInstall, :GitXetStatus, :GitXetTrack, :Gpull, :Gpush, :Jj, :JjDocs, :JjUpdateCheck, :JjValidate

## LSP and diagnostics (22) — language servers, linters, diagnostic views

:DiagnosticsBuffer, :DiagnosticsDisableWorkspaceHandler, :DiagnosticsEnableWorkspaceHandler, :DiagnosticsToggleLoclist, :DiagnosticsToggleQuickfix, :DiagnosticsWorkspace, :LinterInstall, :LinterManage, :LinterRemove, :LinterUpdate, :LinterUpdateCheck, :LspCodeActionAudit, :LspComplete, :LspDocumentSymbols, :LspFormat, :LspFormatClient, :LspHealth, :LspInlayHintsToggle, :LspInlineCompletionToggle, :LspSemanticTokensToggle, :LspVirtualLinesToggle, :LspWorkspaceSymbols

## Navigation and files (42) — file navigation, fuzzy finding, project switching

:DirList, :DirNext, :DirPrev, :DirPush, :DirReset, :Explorer, :ExplorerAdmin, :ExplorerCancel, :ExplorerClose, :ExplorerFind, :ExplorerOpen, :ExplorerRefresh, :ExplorerShell, :ExplorerSudoEdit, :LF, :NativeFzfBuffers, :NativeFzfCancel, :NativeFzfColorschemes, :NativeFzfCommands, :NativeFzfDocumentSymbols, :NativeFzfFiles, :NativeFzfGitBranches, :NativeFzfGitStatus, :NativeFzfGrep, :NativeFzfHelp, :NativeFzfMarks, :NativeFzfProjects, :NativeFzfWorkspaceSymbols, :NavDiagNext, :NavDiagPrev, :NavDocs, :NavErrorNext, :NavErrorPrev, :NavLocNext, :NavLocPrev, :NavMethodNext, :NavMethodPrev, :NavQfNext, :NavQfPrev, :NavUpdateCheck, :NavValidate, :Projects

## Neovim and plugins (15) — stock runtime and plugin-provided commands

:EditQuery, :Inspect, :InspectTree, :Lazy, :Man, :NightfoxCompile, :NightfoxInteractive, :Open, :TSInstall, :TSInstallFromGrammar, :TSLog, :TSUninstall, :TSUpdate, :Tutor, :UpdateRemotePlugins

## Preview and visual (20) — rendering and preview: HTML/markdown, LaTeX, images, PDFs

:CodeActionPreview, :ImagePreviewClear, :ImagePreviewRefresh, :ImagePreviewSixel, :ImagePreviewToggle, :LatexBuild, :LatexClean, :LatexDiff, :LatexLint, :LatexPreview, :LatexPreviewLog, :LatexPreviewStop, :LatexPreviewToggle, :LatexWords, :MarkdownPdf, :MarkdownTex, :MarkdownWords, :PdfInfo, :PdfPage, :PdfText

## Research and writing (60) — papers, manuscripts, ORCID, watchlists, DOIs

:AmaCite, :AmaFormat, :ArxivBib, :ArxivClean, :ArxivCollect, :ArxivFind, :ArxivSearch, :ArxivTools, :BibCheck, :BibDuplicates, :CitationOpen, :CitationScan, :Crossref, :DoiBib, :JournalCheck, :JournalExport, :JournalList, :JournalNew, :JournalPortal, :JournalReview, :LicenseApply, :LicenseAuto, :LicenseOrg, :LicenseSpdx, :LicenseTitle, :LicenseYear, :ManuscriptDiff, :ManuscriptNew, :ManuscriptOutline, :MedRxiv, :OpenAlexCitedBy, :OpenAlexLookup, :OpenAlexReferences, :OpenAlexSearch, :OpenAlexSource, :OpenAlexVenues, :OpenAlexWorks, :OrcidAuth, :OrcidCite, :OrcidLogout, :OrcidProfile, :OrcidSearch, :OrcidToken, :OrcidWhoami, :OrcidWorks, :PubMed, :ResearchDeadlines, :ResearchWatchlist, :Scholar, :SubmissionCheck, :SubmissionChecklist, :WatchlistCheck, :WosCited, :WosLookup, :WosWorks, :ZenodoDraft, :ZenodoList, :ZenodoShow, :ZenodoUpload, :ZoteroLibraryStatus

## Salesforce (7) — Salesforce org and MCP bridge

:Sf, :SfMcpAuthStatus, :SfMcpCall, :SfMcpForgetToken, :SfMcpServers, :SfMcpSetup, :SfMcpTools

## Security and recon (30) — bounty recon, pass, security audit surface

:BountyApprove, :BountyDashboard, :BountyIndex, :BountyProfile, :BountyRecon, :BountyReconCancel, :BountyReconStatus, :BountyReport, :BountyScope, :BountySubmit, :BountyTools, :DockerAudit, :DockerScan, :GhidraAnalyze, :GhidraStatus, :Pass, :PassClear, :PassDocs, :PassUpdateCheck, :PassValidate, :ReconAuditLog, :ReconBridge, :ReconKeygen, :ReconKeys, :ReconRocks, :ReconSkill, :ReconSkills, :ReconToken, :ReconTools, :SecurityAudit

## System and config (73) — editor/system administration and misc utilities

:Align, :AnsibleCheck, :AnsibleInventory, :AnsibleLint, :AnsibleRun, :AnsibleVaultDecrypt, :AnsibleVaultEncrypt, :Apps, :AppsClose, :AppsInfo, :Cal, :CalDocs, :CalNew, :CalUpdateCheck, :CalValidate, :CodeActionClients, :CodeActionKinds, :CodeActionsHere, :ConfigSelfCheck, :ConfigSelfCheckLog, :ConfigSyntaxCheck, :ConfigTigerCheck, :ConfigTigerCheckLog, :DataClose, :DataQuery, :DataSessions, :DeadlinesSync, :DecorEndLabelsToggle, :GuardToggle, :HerdKill, :HerdMachines, :HerdPrompt, :HerdRestore, :HerdSpawn, :HerdStatus, :Json2Lua, :JsonC2Lua, :LangCoverage, :MaskToggle, :NotifyDocs, :NotifyTest, :NotifyUpdateCheck, :NotifyValidate, :PackAdd, :PackUpdate, :PackUpdateAuto, :PerfAutocmd, :PerfLag, :PerfLagStop, :PersonasDocs, :PersonasList, :PersonasUpdateCheck, :PersonasValidate, :PushToPhone, :Refactor, :RefactorDebug, :ReviewComment, :ReviewNew, :ReviewSummary, :SshAudit, :SshEdit, :SshNvim, :SshVerifyHost, :StartupProfile, :StartupProfileCapture, :TableToggle, :TableToggleAuto, :TailscaleStatus, :TmuxDocs, :TmuxLayout, :TmuxUpdateCheck, :TmuxValidate, :VideoTokens

## Web (11) — in-editor web browsing (plugin-provided)

:Cha, :ChaLocal, :ChaSplit, :ChaTab, :ChaVSplit, :W3m, :W3mLocal, :W3mSplit, :W3mTab, :W3mUserAgent, :W3mVSplit

## Other (0)

_(none)_

Commands registered by modules that load on demand (games, comms clients, data
modules, ftplugins, LSP attach) are in the census, not this startup snapshot.
