-- /qompassai/Diver/lua/ai/a2a/client.lua
-- Qompass AI A2A JSON-RPC Client (Tiger Style)
---@module 'ai.a2a.client'
-- Speaks the Agent2Agent JSON-RPC 2.0 binding over HTTP(S) with
-- curl through vim.system in argv form: no shell, no extra
-- dependencies. Two wire dialects are supported, chosen per agent
-- from its card: v0.3 (message/send, message/stream, tasks/get,
-- tasks/cancel; kind-tagged parts, lowercase roles and states) and
-- v1.0 (PascalCase methods, one-of parts, ROLE_* enums, wrapped
-- send results and stream events). Every request carries an
-- A2A-Version header naming the dialect in use; the dialect comes
-- from the selected card interface's protocolVersion, never from a
-- guess. (A2A also defines GRPC and HTTP+JSON bindings; this module
-- implements the JSON-RPC binding only, since JSONRPC is the
-- default binding when a card expresses no preference.) Plain
-- http:// is accepted only for loopback hosts (local flow workers);
-- every other host must be https://, and URLs with embedded
-- credentials are rejected outright. Streaming uses the stream
-- method over SSE parsed incrementally, so progress updates arrive
-- without running an inbound webhook server.

local M = {}

local CONNECT_TIMEOUT_S = 5
local REQUEST_TIMEOUT_MS = 30000
local RESPONSE_MAX_BYTES = 8 * 1024 * 1024
local USER_AGENT = 'Diver-a2a-client'

local next_id = 1

---@param url string Already validated by check_url.
---@return string[] argv
local function curl_base(url)
    local proto = url:match('^https://') and '=https' or '=http,https'
    return {
        'curl',
        '--disable',
        '--fail',
        '--silent',
        '--show-error',
        '--location',
        '--proto',
        proto,
        '--connect-timeout',
        tostring(CONNECT_TIMEOUT_S),
        '--header',
        'Accept: application/json',
        '--user-agent',
        USER_AGENT,
    }
end

---@param result vim.SystemCompleted
---@param max_bytes integer
---@return boolean, table?, string?
local function decode_document(result, max_bytes)
    if result.code ~= 0 then
        local detail = tostring(result.stderr or ''):sub(1, 200)
        return false, nil, 'HTTP request failed: ' .. detail
    end
    if #result.stdout > max_bytes then
        return false, nil, 'response exceeds size bound'
    end
    local ok, decoded = pcall(vim.json.decode, result.stdout)
    if not ok or type(decoded) ~= 'table' then
        return false, nil, 'response was not valid JSON'
    end
    return true, decoded, nil
end

---@param result vim.SystemCompleted
---@param max_bytes integer
---@return boolean, table?, string?
local function decode_response(result, max_bytes)
    local ok, decoded, err = decode_document(result, max_bytes)
    if not ok or decoded == nil then
        return false, nil, err
    end
    if decoded.error ~= nil then
        local err_node = decoded.error
        local detail = 'A2A error ' .. tostring(err_node.code) .. ': ' .. tostring(err_node.message)
        return false, nil, detail
    end
    return true, decoded.result, nil
end

---@param raw string One SSE event block, newlines normalized.
---@return string? Concatenated data payload, or nil when no data lines.
local function parse_sse_event(raw)
    local parts = {}
    for line in (raw .. '\n'):gmatch('([^\n]*)\n') do
        local datum = line:match('^data:%s?(.*)$')
        if datum then
            parts[#parts + 1] = datum
        end
    end
    if #parts == 0 then
        return nil
    end
    return table.concat(parts, '\n')
end

---@param url string
---@param body table JSON-RPC payload
---@param opts? { timeout_ms?: integer, max_bytes?: integer, version?: string }
---@param callback fun(ok: boolean, result: table?, err: string?)
local function post_json(url, body, opts, callback)
    opts = opts or {}
    local timeout_ms = opts.timeout_ms or REQUEST_TIMEOUT_MS
    local max_bytes = opts.max_bytes or RESPONSE_MAX_BYTES
    local argv = curl_base(url)
    argv[#argv + 1] = '--max-time'
    argv[#argv + 1] = tostring(math.max(1, math.floor(timeout_ms / 1000)))
    argv[#argv + 1] = '--header'
    argv[#argv + 1] = 'Content-Type: application/json'
    if type(opts.version) == 'string' then
        argv[#argv + 1] = '--header'
        argv[#argv + 1] = 'A2A-Version: ' .. opts.version
    end
    argv[#argv + 1] = '--data'
    argv[#argv + 1] = '@-'
    argv[#argv + 1] = url
    vim.system(argv, {
        stdin = vim.json.encode(body),
        timeout = timeout_ms + 2000,
    }, function(result)
        local ok, decoded, err = decode_response(result, max_bytes)
        vim.schedule(function()
            callback(ok, decoded, err)
        end)
    end)
end

---@param url string
---@param body table JSON-RPC payload
---@param version string Dialect for the A2A-Version header.
---@param on_event fun(event: table)
---@param on_done fun(ok: boolean, err: string?)
---@return vim.SystemObj? handle Kill it to cancel; nil when spawn failed.
local function stream_post(url, body, version, on_event, on_done)
    local buffer = ''
    local finished = false
    local proc = nil

    local function finish(ok, err)
        if finished then
            return
        end
        finished = true
        vim.schedule(function()
            on_done(ok, err)
        end)
    end

    local function handle_chunk(data)
        buffer = (buffer .. data):gsub('\r\n', '\n')
        if #buffer > RESPONSE_MAX_BYTES then
            if proc then
                pcall(proc.kill, proc, 15)
            end
            finish(false, 'stream exceeds size bound')
            return
        end
        while true do
            local sep = buffer:find('\n\n', 1, true)
            if not sep then
                break
            end
            local raw = buffer:sub(1, sep - 1)
            buffer = buffer:sub(sep + 2)
            local datum = parse_sse_event(raw)
            if datum and datum ~= '[DONE]' then
                local ok, event = pcall(vim.json.decode, datum)
                if ok and type(event) == 'table' then
                    local event_copy = event
                    vim.schedule(function()
                        on_event(event_copy)
                    end)
                end
            end
        end
    end

    local argv = curl_base(url)
    argv[#argv + 1] = '--no-buffer'
    argv[#argv + 1] = '--header'
    argv[#argv + 1] = 'Content-Type: application/json'
    argv[#argv + 1] = '--header'
    argv[#argv + 1] = 'A2A-Version: ' .. version
    argv[#argv + 1] = '--data'
    argv[#argv + 1] = '@-'
    argv[#argv + 1] = url

    local spawned, handle = pcall(vim.system, argv, {
        stdin = vim.json.encode(body),
        stdout = function(err, data)
            if err then
                finish(false, 'stream read failed: ' .. tostring(err))
            elseif data then
                handle_chunk(data)
            end
        end,
    }, function(result)
        if result.code == 0 then
            finish(true, nil)
        else
            local detail = tostring(result.stderr or ''):sub(1, 200)
            finish(false, 'stream ended: ' .. detail)
        end
    end)
    if not spawned then
        finish(false, 'failed to spawn curl: ' .. tostring(handle))
        return nil
    end
    proc = handle
    return proc
end

---@param method string
---@return table JSON-RPC 2.0 envelope with a fresh id.
local function rpc_body(method, params)
    local id = next_id
    next_id = next_id + 1
    return { jsonrpc = '2.0', id = id, method = method, params = params }
end

local message_seq = 0
---@param text string
---@return table A2A v0.3 message with a single text part.
local function text_message(text)
    message_seq = message_seq + 1
    return {
        kind = 'message',
        messageId = 'diver-msg-' .. message_seq,
        role = 'user',
        parts = { { kind = 'text', text = text } },
    }
end

---@param text string
---@return table A2A v1.0 message with a single text part.
local function text_message_v1(text)
    message_seq = message_seq + 1
    return {
        messageId = 'diver-msg-' .. message_seq,
        parts = { { text = text } },
        role = 'ROLE_USER',
    }
end

-- Map a declared protocol version onto a dialect this client
-- speaks. On the wire the version is major.minor; a patch suffix is
-- ignored. Anything else — absent, non-string, an unsupported
-- major — returns nil: version data is never guessed, because
-- speaking the wrong dialect fails silently against tolerant peers.
---@param raw any
---@return string? dialect '0.3' or '1.0'.
local function dialect_of(raw)
    if type(raw) ~= 'string' then
        return nil
    end
    local major, minor = raw:match('^(%d+)%.(%d+)')
    if major == '1' and minor ~= nil then
        return '1.0'
    end
    if major == '0' and minor == '3' then
        return '0.3'
    end
    return nil
end

---@class A2aEndpoint
---@field url string POST endpoint for JSON-RPC.
---@field version string Dialect selected for the endpoint: '0.3' or '1.0'.
---@field tenant? string Tenant to echo into requests, when declared.

-- A2A v0.3 cards carry a top-level `url`; v1.0 cards replaced it
-- with `supportedInterfaces[]`. Accept either; the URL policy in
-- check_url still applies to whatever comes out. Interface
-- selection follows the specification: entries are considered in
-- card order and the first one this client can actually speak —
-- JSONRPC binding (or none declared, the pre-existing tolerance)
-- at a protocol version with a known dialect — wins. An entry
-- whose version is absent or unknown is not speakable, so a card
-- offering only such entries has no endpoint: fail closed.
---@param card table
---@return A2aEndpoint?, string?
function M.endpoint_info(card)
    if type(card) ~= 'table' then
        return nil, 'card must be a table'
    end
    if type(card.url) == 'string' and card.url ~= '' then
        local ok, err = M.check_url(card.url)
        if not ok then
            return nil, err
        end
        return { url = card.url, version = '0.3' }
    end
    local ifaces = card.supportedInterfaces or card.supported_interfaces
    if type(ifaces) == 'table' then
        for _, iface in ipairs(ifaces) do
            local binding = iface.protocolBinding or iface.protocol_binding
            local version = dialect_of(iface.protocolVersion or iface.protocol_version)
            local usable = type(iface.url) == 'string' and iface.url ~= ''
            if usable and (binding == nil or binding == 'JSONRPC') and version ~= nil then
                local ok = M.check_url(iface.url)
                if ok then
                    local tenant = iface.tenant
                    if type(tenant) ~= 'string' or tenant == '' then
                        tenant = nil
                    end
                    return { url = iface.url, version = version, tenant = tenant }
                end
            end
        end
    end
    return nil, 'card has no usable JSONRPC endpoint URL'
end

---@param card table
---@return string?, string?
function M.card_endpoint(card)
    local info, err = M.endpoint_info(card)
    if not info then
        return nil, err
    end
    return info.url
end

---@param card table
---@return string?, string?
function M.dialect(card)
    local info, err = M.endpoint_info(card)
    if not info then
        return nil, err
    end
    return info.version
end

---@param url string
---@return boolean, string?
function M.check_url(url)
    if type(url) ~= 'string' then
        return false, 'URL must be a string'
    end
    local scheme, rest = url:match('^(https?)://(.+)$')
    if not scheme then
        return false, 'URL must start with http:// or https://'
    end
    if url:find('@', 1, true) then
        return false, 'URL must not embed credentials'
    end
    local host = rest:match('^%[([^%]]+)%]') or rest:match('^([^:/?#]+)')
    if not host or host == '' then
        return false, 'URL has no host'
    end
    if scheme == 'http' then
        local loopback = host == 'localhost' or host == '127.0.0.1' or host == '::1'
        if not loopback then
            return false, 'plain http:// is allowed only for loopback hosts'
        end
    end
    return true
end

---@param url string
---@param opts? { timeout_ms?: integer, max_bytes?: integer }
---@param callback fun(ok: boolean, result: table?, err: string?)
function M.get(url, opts, callback)
    assert(type(url) == 'string', 'url must be a string')
    assert(type(callback) == 'function', 'callback must be a function')
    local valid, err = M.check_url(url)
    if not valid then
        callback(false, nil, err)
        return
    end
    opts = opts or {}
    local timeout_ms = opts.timeout_ms or REQUEST_TIMEOUT_MS
    local max_bytes = opts.max_bytes or RESPONSE_MAX_BYTES
    local argv = curl_base(url)
    argv[#argv + 1] = '--max-time'
    argv[#argv + 1] = tostring(math.max(1, math.floor(timeout_ms / 1000)))
    argv[#argv + 1] = url
    vim.system(argv, { timeout = timeout_ms + 2000 }, function(result)
        local ok, decoded, derr = decode_document(result, max_bytes)
        vim.schedule(function()
            callback(ok, decoded, derr)
        end)
    end)
end

---@param card A2aAgentCard
---@param text string
---@param opts? { timeout_ms?: integer, max_bytes?: integer }
---@param callback fun(ok: boolean, result: table?, err: string?)
function M.message_send(card, text, opts, callback)
    assert(type(card) == 'table', 'card must be a table')
    assert(type(text) == 'string' and text ~= '', 'text must be nonempty')
    assert(type(callback) == 'function', 'callback must be a function')
    local info, err = M.endpoint_info(card)
    if not info then
        callback(false, nil, err)
        return
    end
    local call_opts = {}
    for key, value in pairs(opts or {}) do
        call_opts[key] = value
    end
    call_opts.version = info.version
    local body
    if info.version == '1.0' then
        local params = { message = text_message_v1(text) }
        if info.tenant then
            params.tenant = info.tenant
        end
        body = rpc_body('SendMessage', params)
    else
        body = rpc_body('message/send', { message = text_message(text) })
    end
    post_json(info.url, body, call_opts, callback)
end

---@param card A2aAgentCard
---@param text string
---@param on_event fun(event: table)
---@param on_done fun(ok: boolean, err: string?)
---@return vim.SystemObj? handle Kill it to cancel; nil when spawn failed.
function M.message_stream(card, text, on_event, on_done)
    assert(type(card) == 'table', 'card must be a table')
    assert(type(text) == 'string' and text ~= '', 'text must be nonempty')
    assert(type(on_event) == 'function', 'on_event must be a function')
    assert(type(on_done) == 'function', 'on_done must be a function')
    local info, err = M.endpoint_info(card)
    if not info then
        vim.schedule(function()
            on_done(false, err)
        end)
        return nil
    end
    local body
    if info.version == '1.0' then
        local params = { message = text_message_v1(text) }
        if info.tenant then
            params.tenant = info.tenant
        end
        body = rpc_body('SendStreamingMessage', params)
    else
        body = rpc_body('message/stream', { message = text_message(text) })
    end
    return stream_post(info.url, body, info.version, on_event, on_done)
end

---@param card A2aAgentCard
---@param task_id string Remote task id.
---@param callback fun(ok: boolean, result: table?, err: string?)
function M.task_cancel(card, task_id, callback)
    assert(type(card) == 'table', 'card must be a table')
    assert(type(task_id) == 'string' and task_id ~= '', 'task_id must be nonempty')
    assert(type(callback) == 'function', 'callback must be a function')
    local info, err = M.endpoint_info(card)
    if not info then
        callback(false, nil, err)
        return
    end
    local body
    if info.version == '1.0' then
        local params = { id = task_id }
        if info.tenant then
            params.tenant = info.tenant
        end
        body = rpc_body('CancelTask', params)
    else
        body = rpc_body('tasks/cancel', { id = task_id })
    end
    post_json(info.url, body, { version = info.version }, callback)
end

---@param card A2aAgentCard
---@param task_id string Remote task id.
---@param callback fun(ok: boolean, result: table?, err: string?)
function M.task_get(card, task_id, callback)
    assert(type(card) == 'table', 'card must be a table')
    assert(type(task_id) == 'string' and task_id ~= '', 'task_id must be nonempty')
    assert(type(callback) == 'function', 'callback must be a function')
    local info, err = M.endpoint_info(card)
    if not info then
        callback(false, nil, err)
        return
    end
    local body
    if info.version == '1.0' then
        local params = { id = task_id }
        if info.tenant then
            params.tenant = info.tenant
        end
        body = rpc_body('GetTask', params)
    else
        body = rpc_body('tasks/get', { id = task_id })
    end
    post_json(info.url, body, { version = info.version }, callback)
end

return M
