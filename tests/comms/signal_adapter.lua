-- tests/comms/signal_adapter.lua
-- Balanced suite for the Signal adapter (comms.clients.signal): exactly
-- half adversarial and half validation (8 checks each, 16 total). Run
-- from the config root with the FULL config (never -u NONE, never
-- --clean):
--   ~/.local/bin/nvim --headless -i NONE -u ~/.config/nvim/init.lua \
--     -l tests/comms/signal_adapter.lua
-- Exit 0 when every check behaves, 1 otherwise. Report goes to
-- $SIGNAL_REPORT (default /tmp/signal_report.txt).
-- No real Signal account is touched: a fake `signal-cli` on PATH logs
-- every argv element it receives to $SIGNAL_FAKE_LOG and answers with
-- canned JSON; its behavior is switched with $SIGNAL_FAKE_MODE
-- (ok | unpaired | netfail | badjson | empty). The only account number
-- used is the fictitious +19999999999; credential material never
-- appears in the report.
local report_path = os.getenv('SIGNAL_REPORT') or '/tmp/signal_report.txt'
local log_lines = {}
local function emit(line)
    log_lines[#log_lines + 1] = line
end
local adv_passed, adv_failed = 0, 0
local val_passed, val_failed = 0, 0
local function adv_check(cond, msg)
    if cond then
        adv_passed = adv_passed + 1
        emit('ok [A] - ' .. msg)
    else
        adv_failed = adv_failed + 1
        emit('NOT OK [A] - ' .. msg)
    end
end
local function val_check(cond, msg)
    if cond then
        val_passed = val_passed + 1
        emit('ok [V] - ' .. msg)
    else
        val_failed = val_failed + 1
        emit('NOT OK [V] - ' .. msg)
    end
end

local fakebin = '/tmp/signal_test_bin'
local fake_log = os.getenv('SIGNAL_FAKE_LOG') or '/tmp/signal_fake.log'
local saved_path = vim.env.PATH or ''
local account = '+19999999999'

local function write_file(path, text)
    local f = io.open(path, 'w')
    assert(f ~= nil, 'cannot write ' .. path)
    f:write(text)
    f:close()
end

local function clear_log()
    os.remove(fake_log)
end

local function read_log()
    local f = io.open(fake_log, 'r')
    if f == nil then
        return ''
    end
    local text = f:read('*a') or ''
    f:close()
    return text
end

local function set_mode(mode)
    vim.env.SIGNAL_FAKE_MODE = mode
end

os.execute('mkdir -p ' .. fakebin)
-- Fake `signal-cli`: logs each argv element as 'ARG:<value>', then
-- answers per $SIGNAL_FAKE_MODE. listAccounts names the fictitious
-- account only in 'ok' mode; 'netfail' fails sends with stderr that
-- echoes the account number (to prove the adapter sanitizes errors).
write_file(
    fakebin .. '/signal-cli',
    [=[
#!/bin/sh
log="${SIGNAL_FAKE_LOG:-/tmp/signal_fake.log}"
mode="${SIGNAL_FAKE_MODE:-ok}"
sub=""
for a in "$@"; do
  printf 'ARG:%s\n' "$a" >> "$log"
  case "$a" in
    listAccounts|send|receive) sub="$a" ;;
  esac
done
case "$sub" in
  listAccounts)
    if [ "$mode" = "unpaired" ]; then
      printf '[]\n'
    else
      printf '[{"number":"+19999999999","uuid":"11111111-1111-4111-8111-111111111111"}]\n'
    fi
    ;;
  send)
    if [ "$mode" = "netfail" ]; then
      printf 'send failed for +19999999999: Network unreachable\n' >&2
      exit 3
    fi
    printf '{"timestamp":1728000000000}\n'
    ;;
  receive)
    if [ "$mode" = "netfail" ]; then
      printf 'receive failed: Network unreachable\n' >&2
      exit 3
    fi
    if [ "$mode" = "badjson" ]; then
      printf 'this is not json\n'
      exit 0
    fi
    if [ "$mode" = "empty" ]; then
      exit 0
    fi
    printf '%s' '{"envelope":{"sourceNumber":"+15551234567","timestamp":1728000001000,'
    printf '%s\n' '"dataMessage":{"timestamp":1728000001000,"message":"hello one"}}}'
    printf '%s' '{"envelope":{"timestamp":1728000002000,"syncMessage":'
    printf '%s\n' '{"sentMessage":{"timestamp":1728000002000,"message":"note to self copy"}}}}'
    printf '%s\n' '{"envelope":{"sourceNumber":"+15551234567","timestamp":1728000003000,"isReceipt":true}}'
    ;;
esac
exit 0
]=]
)
os.execute('chmod +x ' .. fakebin .. '/signal-cli')
vim.env.PATH = fakebin .. ':' .. saved_path
vim.env.SIGNAL_FAKE_LOG = fake_log

local signal = require('comms.clients.signal')

-- [V] setup is idempotent, registers the three commands once, and
-- setup_config rejects wrong-typed options by raising (programmer
-- error), matching the clients chooser's contract.
signal.setup({ account = account })
signal.setup({ account = account })
local commands_ok = vim.fn.exists(':SignalStatus') == 2
    and vim.fn.exists(':SignalSend') == 2
    and vim.fn.exists(':SignalReceive') == 2
local type_ok = not pcall(signal.setup_config, { timeout_ms = 'soon' })
val_check(commands_ok and type_ok, 'setup idempotent; commands registered; bad option types raise')

-- [V] status on a paired fake account reports ready, with no account
-- number anywhere in the detail string.
set_mode('ok')
local status = signal.status()
local status_hides_account = status.detail:find(account, 1, true) == nil
val_check(
    status.bin_available and status.account_configured and status.paired and status_hides_account,
    'status reports paired and ready without exposing the account number'
)

-- [V] send happy path: receipt carries the fake timestamp and the fake
-- saw argv form (-a account, send, -m text, recipient as elements).
clear_log()
local receipt, send_err = signal.send('+15557654321', 'hello signal')
local send_log = read_log()
val_check(
    receipt ~= nil
        and send_err == nil
        and receipt.timestamp_ms == 1728000000000
        and send_log:find('ARG:send', 1, true) ~= nil
        and send_log:find('ARG:-m', 1, true) ~= nil
        and send_log:find('ARG:hello signal', 1, true) ~= nil
        and send_log:find('ARG:+15557654321', 1, true) ~= nil,
    'send returns the signal-cli receipt and spawns argv-form arguments'
)

-- [V] receive happy path: two message envelopes map to records; the
-- receipt-only envelope is skipped; senders and bodies survive.
local messages, receive_err = signal.receive()
val_check(
    messages ~= nil
        and receive_err == nil
        and #messages == 2
        and messages[1].body == 'hello one'
        and messages[1].sender == '+15551234567'
        and messages[2].body == 'note to self copy',
    'receive maps data and sync envelopes to message records, skips receipts'
)

-- [V] receive limit is honored and forwarded to signal-cli.
clear_log()
local limited = signal.receive(1)
local limit_log = read_log()
val_check(
    limited ~= nil
        and #limited == 1
        and limit_log:find('ARG:--max-messages', 1, true) ~= nil
        and limit_log:find('ARG:1', 1, true) ~= nil,
    'receive(1) returns one message and passes --max-messages 1'
)

-- [V] receive with nothing pending returns an empty list, not an error.
set_mode('empty')
local none, none_err = signal.receive()
val_check(none ~= nil and none_err == nil and #none == 0, 'receive with no messages returns an empty list')
set_mode('ok')

-- [V] a UUID recipient is accepted (signal-cli contact form).
local uuid_receipt = signal.send('22222222-2222-4222-8222-222222222222', 'uuid hello')
val_check(uuid_receipt ~= nil, 'send accepts a UUID recipient')

-- [V] with no account configured, status says so and send refuses
-- with the configuration error (not a crash, not a spawn).
signal.setup({})
local bare_status = signal.status()
local bare_send, bare_err = signal.send('+15557654321', 'nobody home')
val_check(
    not bare_status.account_configured
        and not bare_status.paired
        and bare_send == nil
        and bare_err ~= nil
        and bare_err:find('no Signal account configured', 1, true) ~= nil,
    'unconfigured adapter reports itself and refuses to send'
)
signal.setup({ account = account })

-- [A] unpaired account: send refuses with the pairing error.
set_mode('unpaired')
local unp_send, unp_send_err = signal.send('+15557654321', 'hello?')
adv_check(
    unp_send == nil and unp_send_err ~= nil and unp_send_err:find('not paired', 1, true) ~= nil,
    'unpaired account: send returns nil + pairing error'
)

-- [A] unpaired account: receive refuses the same way.
local unp_recv, unp_recv_err = signal.receive()
adv_check(
    unp_recv == nil and unp_recv_err ~= nil and unp_recv_err:find('not paired', 1, true) ~= nil,
    'unpaired account: receive returns nil + pairing error'
)
set_mode('ok')

-- [A] missing binary: send refuses with the PATH error and status
-- reports the binary missing; nothing throws.
signal.setup({ account = account, bin = 'signal-cli-definitely-missing' })
local miss_send, miss_err = signal.send('+15557654321', 'hello?')
local miss_status = signal.status()
adv_check(
    miss_send == nil
        and miss_err ~= nil
        and miss_err:find('unavailable on PATH', 1, true) ~= nil
        and not miss_status.bin_available,
    'missing signal-cli: nil + PATH error, status shows the binary missing'
)
signal.setup({ account = account })

-- [A] network failure: nil + the provider detail, and the account
-- number the provider echoed is sanitized out of the error string.
set_mode('netfail')
local net_send, net_err = signal.send('+15557654321', 'hello?')
adv_check(
    net_send == nil
        and net_err ~= nil
        and net_err:find('Network unreachable', 1, true) ~= nil
        and net_err:find(account, 1, true) == nil
        and net_err:find('<account>', 1, true) ~= nil,
    'network failure: nil + detail, account number sanitized from the error'
)
set_mode('ok')

-- [A] malformed JSON from receive is a nil + error, never a throw.
set_mode('badjson')
local bad_recv, bad_err = signal.receive()
adv_check(
    bad_recv == nil and bad_err ~= nil and bad_err:find('malformed JSON', 1, true) ~= nil,
    'malformed receive output: nil + malformed JSON error'
)
set_mode('ok')

-- [A] a shell-injection-shaped recipient is rejected by validation
-- before any process is spawned (the fake log stays empty).
clear_log()
local inj_send, inj_err = signal.send('evil; rm -rf /', 'x')
adv_check(
    inj_send == nil and inj_err ~= nil and inj_err:find('recipient must be', 1, true) ~= nil and read_log() == '',
    'injection-shaped recipient rejected pre-spawn; fake binary never ran'
)

-- [A] oversized text is rejected pre-spawn as well.
clear_log()
local big_send, big_err = signal.send('+15557654321', string.rep('a', 4097))
adv_check(
    big_send == nil and big_err ~= nil and big_err:find('TEXT_BYTES_MAX', 1, true) ~= nil and read_log() == '',
    'oversized message text rejected pre-spawn'
)

-- [A] out-of-contract limits are rejected: 0, above the max, and a
-- non-number all return nil + error.
local lim_a, lim_a_err = signal.receive(0)
local lim_b, lim_b_err = signal.receive(101)
---@diagnostic disable-next-line: param-type-mismatch -- deliberate: runtime validation must reject it
local lim_c, lim_c_err = signal.receive('ten')
adv_check(
    lim_a == nil and lim_a_err ~= nil and lim_b == nil and lim_b_err ~= nil and lim_c == nil and lim_c_err ~= nil,
    'receive limits 0, 101, and non-number all return nil + error'
)

vim.env.PATH = saved_path

local total_failed = adv_failed + val_failed
emit(
    ('signal_adapter: validation %d/%d, adversarial %d/%d'):format(
        val_passed,
        val_passed + val_failed,
        adv_passed,
        adv_passed + adv_failed
    )
)
local report = io.open(report_path, 'w')
assert(report ~= nil, 'cannot write report ' .. report_path)
report:write(table.concat(log_lines, '\n') .. '\n')
report:close()
print(log_lines[#log_lines])
os.exit(total_failed > 0 and 1 or 0)
