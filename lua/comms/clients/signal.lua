--- Native Signal messaging adapter — send and receive via signal-cli.
---
--- Plain-language version: this module lets you read and send Signal
--- messages from inside Neovim. It runs the `signal-cli` program (the
--- official command-line client) as your own account, only when you ask
--- it to — nothing is read or sent in the background. Your number is
--- paired once with a step on your phone; after that, sending and
--- receiving work from the :SignalSend / :SignalReceive commands.
---
--- Contracts: every fallible function returns nil + a descriptive error
--- string instead of raising. Process spawns are argv-form only (never
--- a shell string), bounded by named constants, and capped by a timeout.
--- Errors are sanitized so the account number never appears in them.
---@module 'comms.clients.signal'
-- /qompassai/Diver/lua/comms/clients/signal.lua
-- Qompass AI Diver Signal Client (Tiger Style)
-- Copyright (C) 2026 Qompass AI, All rights reserved
-- --------------------------------------------------

local M = {} ---@version JIT

local api = vim.api

local setup_done = false

---Default messages returned by one receive() call.
---@type integer
local MESSAGES_DEFAULT = 20

---Maximum messages returned by one receive() call.
---@type integer
local MESSAGES_MAX = 100

---Maximum signal-cli stdout bytes accepted per spawn.
---@type integer
local OUTPUT_BYTES_MAX = 4194304

---Maximum seconds one receive() waits for new messages.
---@type integer
local RECEIVE_TIMEOUT_SECONDS_MAX = 300

---Maximum bytes in one outbound message text.
---@type integer
local TEXT_BYTES_MAX = 4096

---@class comms.signal.Config
---@field account string|nil Own number in E.164 form ('+1...'); nil until paired.
---@field bin string signal-cli executable name or path.
---@field config_dir string|nil signal-cli config directory; nil uses its default.
---@field receive_timeout_seconds integer Seconds receive() waits for messages.
---@field timeout_ms integer Hard timeout per signal-cli spawn, in milliseconds.

M.default_config = {
    -- Own Signal number in E.164 form; nil until pairing is done.
    account = nil,
    -- signal-cli executable; a bare name is resolved through PATH.
    bin = 'signal-cli',
    -- signal-cli --config directory; nil keeps signal-cli's own default.
    config_dir = nil,
    -- How long one receive waits for incoming messages.
    receive_timeout_seconds = 5,
    -- Hard cap on every signal-cli spawn.
    timeout_ms = 30000,
}

---Live configuration. Rebuilt from M.default_config on every setup().
---@type comms.signal.Config
M.config = vim.deepcopy(M.default_config)

---Type-check one config option. Programmer errors raise; expected
---absences (nil optionals) stay nil.
---@param name string Option name for the error message.
---@param value any Value to check.
---@param expected string Expected type() string.
---@param optional? boolean When true, nil is allowed.
local function check_type(name, value, expected, optional)
    if value == nil and optional then
        return
    end
    if type(value) ~= expected then
        error(('signal: option %s must be %s, got %s'):format(name, expected, type(value)), 2)
    end
end

---Decode one JSON document. Returns nil + err on malformed input;
---an empty document decodes to an empty table.
---@param text string JSON text.
---@return any value Decoded value.
---@return string|nil err
local function decode_json(text)
    if vim.trim(text) == '' then
        return {}, nil
    end
    local ok, value = pcall(vim.json.decode, text)
    if not ok then
        return nil, 'malformed JSON: ' .. tostring(value)
    end
    return value, nil
end

---Whether value is a plausible E.164 number: a leading '+' followed
---by 7 to 15 digits, nothing else.
---@param value any Candidate.
---@return boolean valid
local function is_valid_account(value)
    if type(value) ~= 'string' then
        return false
    end
    if #value < 8 or #value > 16 then
        return false
    end
    return value:match('^%+%d+$') ~= nil
end

---Whether value can address a Signal recipient: an E.164 number or
---a 36-character UUID (the form signal-cli uses for known contacts).
---@param value any Candidate.
---@return boolean valid
local function is_valid_recipient(value)
    if is_valid_account(value) then
        return true
    end
    if type(value) ~= 'string' or #value ~= 36 then
        return false
    end
    return value:match('^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$') ~= nil
end

---Make an error string safe to show: cap its length and replace the
---configured account number wherever signal-cli echoed it.
---@param text string Raw error text (usually signal-cli stderr).
---@return string cleaned
local function sanitize(text)
    local cleaned = text
    local account = M.config.account
    if type(account) == 'string' and account ~= '' then
        cleaned = cleaned:gsub(account:gsub('%W', '%%%1'), '<account>')
    end
    if #cleaned > 300 then
        cleaned = cleaned:sub(1, 300) .. '...'
    end
    return cleaned
end

---Run signal-cli once, synchronously, argv-form, with JSON output.
---Returns the raw stdout on exit code 0, nil + err otherwise. The
---account flag is added only when with_account is true.
---@param args string[] Subcommand and its arguments.
---@param with_account boolean Pass '-a <account>' before the subcommand.
---@return string|nil stdout
---@return string|nil err
local function run_cli(args, with_account)
    local bin = M.config.bin
    if vim.fn.executable(bin) ~= 1 then
        return nil, ('%s is unavailable on PATH (install signal-cli first)'):format(bin)
    end
    local argv = { bin, '-o', 'json' }
    if M.config.config_dir ~= nil then
        argv[#argv + 1] = '--config'
        argv[#argv + 1] = M.config.config_dir
    end
    if with_account then
        argv[#argv + 1] = '-a'
        argv[#argv + 1] = M.config.account
    end
    for _, arg in ipairs(args) do
        argv[#argv + 1] = arg
    end
    local result = vim.system(argv, { text = true, timeout = M.config.timeout_ms }):wait()
    if result.code == nil then
        return nil, ('signal-cli timed out after %d ms'):format(M.config.timeout_ms)
    end
    if result.code ~= 0 then
        local detail = sanitize(vim.trim(result.stderr or ''))
        if detail == '' then
            detail = 'exit code ' .. tostring(result.code)
        end
        return nil, 'signal-cli failed: ' .. detail
    end
    local stdout = result.stdout or ''
    if #stdout > OUTPUT_BYTES_MAX then
        return nil, ('signal-cli output exceeds OUTPUT_BYTES_MAX=%d bytes'):format(OUTPUT_BYTES_MAX)
    end
    return stdout, nil
end

---Ask signal-cli which accounts exist on this machine and whether the
---configured account is among them (i.e. paired here).
---@return boolean|nil paired
---@return string|nil err
local function paired_account()
    local stdout, run_err = run_cli({ 'listAccounts' }, false)
    if stdout == nil then
        return nil, run_err
    end
    local accounts, decode_err = decode_json(stdout)
    if accounts == nil then
        return nil, 'signal-cli listAccounts: ' .. tostring(decode_err)
    end
    if type(accounts) ~= 'table' then
        return nil, 'signal-cli listAccounts: unexpected output shape'
    end
    local entries = 0
    local shaped = false
    for _, entry in pairs(accounts) do
        entries = entries + 1
        if type(entry) == 'table' and type(entry.number) == 'string' then
            shaped = true
            if entry.number == M.config.account then
                return true, nil
            end
        end
    end
    if entries > 0 and not shaped then
        return nil, 'signal-cli listAccounts: unexpected output shape'
    end
    return false, nil
end

---Shared precondition for send/receive: binary present, account
---configured and valid, account paired on this machine.
---@return boolean|nil ready
---@return string|nil err
local function ensure_ready()
    if vim.fn.executable(M.config.bin) ~= 1 then
        return nil, ('%s is unavailable on PATH (install signal-cli first)'):format(M.config.bin)
    end
    if M.config.account == nil then
        return nil, 'no Signal account configured: pair your number, then set account in setup()'
    end
    if not is_valid_account(M.config.account) then
        return nil, 'configured account is not a valid E.164 number'
    end
    local paired, paired_err = paired_account()
    if paired == nil then
        return nil, paired_err
    end
    if not paired then
        return nil, 'Signal account is not paired on this machine: complete pairing, then retry'
    end
    return true, nil
end

---Map one receive envelope to a message record, or nil when the
---envelope carries no message body (receipts, typing notices, ...).
---@param envelope table Decoded envelope object.
---@return table|nil message { body, group_id, sender, timestamp_ms }
local function envelope_to_message(envelope)
    if type(envelope) ~= 'table' or type(envelope.envelope) ~= 'table' then
        return nil
    end
    local inner = envelope.envelope
    local data = inner.dataMessage
    if type(data) ~= 'table' and type(inner.syncMessage) == 'table' then
        data = inner.syncMessage.sentMessage
    end
    if type(data) ~= 'table' or type(data.message) ~= 'string' then
        return nil
    end
    local group_id = nil
    if type(data.groupInfo) == 'table' and type(data.groupInfo.groupId) == 'string' then
        group_id = data.groupInfo.groupId
    end
    local sender = inner.sourceNumber
    if type(sender) ~= 'string' then
        sender = inner.sourceUuid
    end
    if type(sender) ~= 'string' then
        sender = 'unknown'
    end
    local timestamp_ms = inner.timestamp
    if type(timestamp_ms) ~= 'number' then
        timestamp_ms = 0
    end
    return { body = data.message, group_id = group_id, sender = sender, timestamp_ms = timestamp_ms }
end

---Receive pending messages, waiting up to the configured receive
---timeout. Reads only when called; nothing polls in the background.
---@param limit? integer Max messages to return (1..MESSAGES_MAX).
---@return table[]|nil messages List of message records, newest data first as delivered.
---@return string|nil err
function M.receive(limit)
    local effective_limit = limit
    if effective_limit == nil then
        effective_limit = MESSAGES_DEFAULT
    end
    if
        type(effective_limit) ~= 'number'
        or effective_limit % 1 ~= 0
        or effective_limit < 1
        or effective_limit > MESSAGES_MAX
    then
        return nil, ('receive limit must be an integer in [1, %d]'):format(MESSAGES_MAX)
    end
    local ready, ready_err = ensure_ready()
    if ready == nil then
        return nil, ready_err
    end
    local args = {
        'receive',
        '--timeout',
        tostring(M.config.receive_timeout_seconds),
        '--max-messages',
        tostring(effective_limit),
    }
    local stdout, run_err = run_cli(args, true)
    if stdout == nil then
        return nil, run_err
    end
    local messages = {}
    for line in (stdout .. '\n'):gmatch('(.-)\n') do
        if #messages >= effective_limit then
            break
        end
        if vim.trim(line) ~= '' then
            local envelope, decode_err = decode_json(line)
            if envelope == nil then
                return nil, 'signal-cli receive: ' .. tostring(decode_err)
            end
            local message = envelope_to_message(envelope)
            if message ~= nil then
                messages[#messages + 1] = message
            end
        end
    end
    return messages, nil
end

---Send one text message to one recipient as the configured account.
---@param recipient string E.164 number or contact UUID.
---@param text string Message body (1..TEXT_BYTES_MAX bytes).
---@return table|nil receipt { timestamp_ms } as reported by signal-cli.
---@return string|nil err
function M.send(recipient, text)
    if not is_valid_recipient(recipient) then
        return nil, 'recipient must be an E.164 number (+...) or a Signal UUID'
    end
    if type(text) ~= 'string' or text == '' then
        return nil, 'message text must be a non-empty string'
    end
    if #text > TEXT_BYTES_MAX then
        return nil, ('message text exceeds TEXT_BYTES_MAX=%d bytes'):format(TEXT_BYTES_MAX)
    end
    local ready, ready_err = ensure_ready()
    if ready == nil then
        return nil, ready_err
    end
    local stdout, run_err = run_cli({ 'send', '-m', text, recipient }, true)
    if stdout == nil then
        return nil, run_err
    end
    local receipt, decode_err = decode_json(stdout)
    if receipt == nil then
        return nil, 'signal-cli send: could not confirm delivery: ' .. tostring(decode_err)
    end
    local timestamp_ms = 0
    if type(receipt) == 'table' and type(receipt.timestamp) == 'number' then
        timestamp_ms = receipt.timestamp
    end
    return { timestamp_ms = timestamp_ms }, nil
end

---Health report for the adapter. Never raises; the report carries no
---account number and no credential material.
---@return table status { account_configured, bin_available, detail, paired }
function M.status()
    local status = {
        account_configured = M.config.account ~= nil,
        bin_available = vim.fn.executable(M.config.bin) == 1,
        detail = '',
        paired = false,
    }
    if not status.bin_available then
        status.detail = M.config.bin .. ' is unavailable on PATH'
        return status
    end
    if not status.account_configured then
        status.detail = 'no account configured; pairing required'
        return status
    end
    local paired, paired_err = paired_account()
    if paired == nil then
        status.detail = 'could not query signal-cli accounts: ' .. tostring(paired_err)
        return status
    end
    status.paired = paired
    if paired then
        status.detail = 'paired and ready'
    else
        status.detail = 'account configured but not paired on this machine'
    end
    return status
end

---Render received messages into a scratch split for reading.
---@param messages table[] Message records from M.receive().
local function open_inbox(messages)
    local lines = { ('Signal inbox - %d message(s)'):format(#messages) }
    for _, message in ipairs(messages) do
        local when = os.date('%Y-%m-%d %H:%M', math.floor(message.timestamp_ms / 1000))
        local body = message.body:gsub('\n', ' / ')
        lines[#lines + 1] = ('[%s] %s: %s'):format(when, message.sender, body)
    end
    local buf = api.nvim_create_buf(false, true)
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    pcall(api.nvim_buf_set_name, buf, 'signal://inbox')
    api.nvim_command('split')
    api.nvim_win_set_buf(0, buf)
end

---:SignalReceive [count] — fetch pending messages into a scratch split.
---@param command table User-command invocation data.
local function cmd_signal_receive(command)
    local limit = nil
    if command.args ~= '' then
        limit = tonumber(command.args)
    end
    local messages, err = M.receive(limit)
    if messages == nil then
        vim.notify('SignalReceive: ' .. tostring(err), vim.log.levels.ERROR)
        return
    end
    if #messages == 0 then
        vim.notify('SignalReceive: no new messages', vim.log.levels.INFO)
        return
    end
    open_inbox(messages)
end

---:SignalSend <recipient> <text...> — send one message.
---@param command table User-command invocation data (fargs split).
local function cmd_signal_send(command)
    if #command.fargs < 2 then
        vim.notify('SignalSend: usage: :SignalSend <recipient> <text...>', vim.log.levels.WARN)
        return
    end
    local recipient = command.fargs[1]
    local text = table.concat(command.fargs, ' ', 2)
    local receipt, err = M.send(recipient, text)
    if receipt == nil then
        vim.notify('SignalSend: ' .. tostring(err), vim.log.levels.ERROR)
        return
    end
    vim.notify('SignalSend: sent', vim.log.levels.INFO)
end

---:SignalStatus — report adapter health without any account number.
local function cmd_signal_status()
    local status = M.status()
    local detail = ('Signal: bin %s, account %s, paired %s - %s'):format(
        status.bin_available and 'available' or 'missing',
        status.account_configured and 'configured' or 'not configured',
        status.paired and 'yes' or 'no',
        status.detail
    )
    vim.notify(detail, status.paired and vim.log.levels.INFO or vim.log.levels.WARN)
end

---Register :SignalReceive, :SignalSend, :SignalStatus. Idempotent:
---the commands are created once; the config is rebuilt on every call.
---Performs no subprocess I/O itself.
---@param config? table Overrides merged over M.default_config.
function M.setup(config)
    M.config = M.setup_config(config)
    if setup_done then
        return
    end
    setup_done = true
    api.nvim_create_user_command('SignalReceive', cmd_signal_receive, {
        desc = 'Receive pending Signal messages into a scratch split',
        nargs = '?',
    })
    api.nvim_create_user_command('SignalSend', cmd_signal_send, {
        desc = 'Send a Signal message: :SignalSend <recipient> <text...>',
        nargs = '+',
    })
    api.nvim_create_user_command('SignalStatus', cmd_signal_status, {
        desc = 'Report Signal adapter health (no account number shown)',
        nargs = 0,
    })
end

---Build the live config: factory defaults deep-copied, overrides
---merged, every key type-checked. Never mutates M.default_config.
---@param config table|nil Overrides; nil restores factory defaults.
---@return comms.signal.Config merged Live config table.
function M.setup_config(config)
    check_type('config', config, 'table', true)
    local merged = vim.tbl_deep_extend('force', vim.deepcopy(M.default_config), config or {})
    check_type('account', merged.account, 'string', true)
    check_type('bin', merged.bin, 'string')
    check_type('config_dir', merged.config_dir, 'string', true)
    check_type('receive_timeout_seconds', merged.receive_timeout_seconds, 'number')
    check_type('timeout_ms', merged.timeout_ms, 'number')
    if vim.trim(merged.bin) == '' then
        error('signal: option bin must not be blank', 2)
    end
    if merged.account ~= nil and not is_valid_account(merged.account) then
        error('signal: option account must be an E.164 number (+...)', 2)
    end
    if
        merged.receive_timeout_seconds % 1 ~= 0
        or merged.receive_timeout_seconds < 0
        or merged.receive_timeout_seconds > RECEIVE_TIMEOUT_SECONDS_MAX
    then
        local range_msg = ('signal: option receive_timeout_seconds must be an integer in [0, %d]'):format(
            RECEIVE_TIMEOUT_SECONDS_MAX
        )
        error(range_msg, 2)
    end
    if merged.timeout_ms % 1 ~= 0 or merged.timeout_ms < 1 then
        error('signal: option timeout_ms must be a positive integer', 2)
    end
    return merged
end

return M
