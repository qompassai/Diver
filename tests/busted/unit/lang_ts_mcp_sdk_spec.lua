-- /qompassai/Diver/tests/busted/unit/lang_ts_mcp_sdk_spec.lua
-- Qompass AI Diver Ts MCP SDK Facet Spec
-- Pins the MCP TypeScript SDK facet in config.lang.ts.mcp_sdk
-- against the SDK repo of record (README.md + examples/): v2 split
-- packages, register* snippet idiom, one binary over stdio or
-- Streamable HTTP.

local facet = require('config.lang.ts.mcp_sdk')

describe('lang.ts mcp_sdk validation', function()
	it('names the v2 split packages and the v1 legacy package', function()
		local packages = facet.packages()
		assert.are.equal('@modelcontextprotocol/server', packages.server)
		assert.are.equal('@modelcontextprotocol/client', packages.client)
		assert.are.equal('@modelcontextprotocol/sdk', packages.legacy)
	end)

	it('specifiers match the examples imports', function()
		local specifiers = facet.specifiers()
		assert.are.equal('@modelcontextprotocol/server', specifiers.server)
		assert.are.equal('@modelcontextprotocol/server/stdio', specifiers.stdio)
		assert.are.equal('zod/v4', specifiers.zod)
	end)

	it('snippets use the register* idiom from the examples', function()
		local snippets = facet.snippets()
		local function body(name)
			return table.concat(snippets[name].body, '\n')
		end
		assert.is_true(body('mcp_server_stdio'):find('new McpServer', 1, true) ~= nil)
		assert.is_true(body('mcp_server_stdio'):find('StdioServerTransport', 1, true) ~= nil)
		assert.is_true(body('mcp_tool'):find('server.registerTool', 1, true) ~= nil)
		assert.is_true(body('mcp_resource'):find('server.registerResource', 1, true) ~= nil)
		assert.is_true(body('mcp_prompt'):find('server.registerPrompt', 1, true) ~= nil)
		assert.is_true(body('mcp_http'):find('createMcpHandler', 1, true) ~= nil)
		assert.is_true(body('mcp_http'):find("'/mcp'", 1, true) ~= nil)
	end)

	it('dap shapes cover stdio and Streamable HTTP on port 3000', function()
		local configurations = facet.dap_configurations()
		assert.are.equal(2, #configurations)
		local stdio_cfg, http_cfg = configurations[1], configurations[2]
		assert.are.equal('pwa-node', stdio_cfg.type)
		assert.is_nil(stdio_cfg.args)
		assert.are.same({ '--http', '--port', '3000' }, http_cfg.args)
		assert.are.equal(stdio_cfg.program, http_cfg.program)
	end)

	it('the ts suite init exposes the facet', function()
		local ts = require('config.lang.ts')
		assert.are.same(facet, ts.mcp_sdk())
	end)
end)

describe('lang.ts mcp_sdk adversarial', function()
	it('snippet prefixes are unique', function()
		local seen = {}
		for _, snippet in pairs(facet.snippets()) do
			assert.is_nil(seen[snippet.prefix], 'duplicate prefix: ' .. snippet.prefix)
			seen[snippet.prefix] = true
		end
	end)
end)
