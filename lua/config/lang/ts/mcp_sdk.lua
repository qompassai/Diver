-- /qompassai/Diver/lua/config/lang/ts/mcp_sdk.lua
-- Qompass AI Diver Ts MCP TypeScript SDK Facet
---@module 'config.lang.ts.mcp_sdk'
--
-- The official MCP TypeScript SDK facet for TypeScript projects.
-- Source of record: github.com/modelcontextprotocol/typescript-sdk
-- (README.md + examples/). The repo's main branch is SDK v2, which
-- publishes split packages (@modelcontextprotocol/server and
-- @modelcontextprotocol/client); the single package
-- @modelcontextprotocol/sdk is the v1.x line, still maintained on
-- that branch. Both names are recorded below; new work uses v2.
-- Nothing is vendored and no dependency machinery lives here: this
-- module is data (packages, import specifiers, snippets, DAP launch
-- shapes) in the same standalone-module shape as config.lang.ts.scip.

local M = {}

---Package names of record (README.md, Packages + Installation).
---@return table packages server / client / legacy package names
function M.packages()
	return {
		client = '@modelcontextprotocol/client',
		legacy = '@modelcontextprotocol/sdk',
		server = '@modelcontextprotocol/server',
	}
end

---Import specifiers the SDK examples use (examples/tools/server.ts,
---examples/resources/server.ts, examples/prompts/server.ts). Tool and
---prompt schemas are Standard Schema (README.md, Packages): the
---examples use zod/v4, imported as `* as z from 'zod/v4'`.
---@return table specifiers module specifier strings by role
function M.specifiers()
	return {
		handler = '@modelcontextprotocol/server',
		http_hono = '@modelcontextprotocol/hono',
		server = '@modelcontextprotocol/server',
		stdio = '@modelcontextprotocol/server/stdio',
		zod = 'zod/v4',
	}
end

---Snippets in the SDK's own idiom, from the README Getting Started
---example and examples/{tools,resources,prompts}/server.ts. One
---binary serves either transport: serveStdio for stdio, or
---createMcpHandler + createMcpHonoApp bound at /mcp for Streamable
---HTTP (examples/README.md: `--http --port 3000`, endpoint
---http://127.0.0.1:3000/mcp).
---@return table<string, table> snippets keyed by snippet name
function M.snippets()
	return {
		mcp_http = {
			body = {
				"const handler = createMcpHandler(buildServer);",
				"const app = createMcpHonoApp();",
				"app.all('/mcp', c => handler.fetch(c.req.raw));",
				"serve({ fetch: app.fetch, port: 3000, hostname: '127.0.0.1' });",
			},
			description = 'Serve the MCP server over Streamable HTTP at /mcp',
			prefix = 'mcphttp',
		},
		mcp_prompt = {
			body = {
				"server.registerPrompt('${1:name}', {",
				"\tdescription: '${2:description}',",
				"\targsSchema: z.object({ ${3:arg}: z.string() }),",
				'}, async ({ ${3:arg} }) => ({',
				"\tmessages: [{ role: 'user', content: { type: 'text', text: ${0} } }],",
				'}));',
			},
			description = 'Register an MCP prompt (registerPrompt, argsSchema)',
			prefix = 'mcpprompt',
		},
		mcp_resource = {
			body = {
				"server.registerResource('${1:name}', '${2:config}://${3:path}', {",
				"\tmimeType: '${4:application/json}', description: '${5:description}',",
				'}, async uri => ({',
				"\tcontents: [{ uri: uri.href, mimeType: '${4:application/json}', text: ${0} }],",
				'}));',
			},
			description = 'Register an MCP resource at a fixed URI (registerResource)',
			prefix = 'mcpresource',
		},
		mcp_server_stdio = {
			body = {
				"import { McpServer } from '@modelcontextprotocol/server';",
				"import { StdioServerTransport } from '@modelcontextprotocol/server/stdio';",
				"import * as z from 'zod/v4';",
				'',
				"const server = new McpServer({ name: '${1:server-name}', version: '1.0.0' });",
				'',
				'async function main() {',
				'\tconst transport = new StdioServerTransport();',
				'\tawait server.connect(transport);',
				'}',
				'',
				'main();',
			},
			description = 'MCP server over stdio (README Getting Started shape)',
			prefix = 'mcpserver',
		},
		mcp_tool = {
			body = {
				"server.registerTool('${1:name}', {",
				"\tdescription: '${2:description}',",
				'\tinputSchema: z.object({ ${3:input}: z.string() }),',
				'}, async ({ ${3:input} }) => ({',
				"\tcontent: [{ type: 'text', text: ${0} }],",
				'}));',
			},
			description = 'Register an MCP tool (registerTool, Standard Schema input)',
			prefix = 'mcptool',
		},
	}
end

---DAP launch shapes for a TypeScript MCP server, in the pwa-node
---shape config.lang.js already uses for Jest/Vitest. One program,
---either transport (examples/README.md): stdio is the default; the
---HTTP leg passes `--http --port 3000` and serves /mcp on loopback.
---@return table[] configurations pwa-node launch configurations
function M.dap_configurations()
	return {
		{
			console = 'integratedTerminal',
			cwd = '${workspaceFolder}',
			name = 'MCP: stdio server',
			program = '${workspaceFolder}/src/index.ts',
			request = 'launch',
			runtimeArgs = { '--import', 'tsx' },
			runtimeExecutable = 'node',
			type = 'pwa-node',
		},
		{
			args = { '--http', '--port', '3000' },
			console = 'integratedTerminal',
			cwd = '${workspaceFolder}',
			name = 'MCP: Streamable HTTP server (:3000/mcp)',
			program = '${workspaceFolder}/src/index.ts',
			request = 'launch',
			runtimeArgs = { '--import', 'tsx' },
			runtimeExecutable = 'node',
			type = 'pwa-node',
		},
	}
end

return M
