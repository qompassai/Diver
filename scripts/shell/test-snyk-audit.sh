#!/usr/bin/env bash
# test-snyk-audit.sh — smoke tests for snyk-audit.sh (diver: scripts/shell/)
#
# Drives the gate against a stub `snyk` binary whose per-suite exit
# codes are set by environment variables, and asserts the gate's own
# exit code and artifacts for each case. Half the cases are adversarial:
# findings, a suite error, a missing binary, and missing auth.
#
# Usage: test-snyk-audit.sh        (exit 0 = all assertions passed)

set -euo pipefail

if ((BASH_VERSINFO[0] < 4)); then
    printf 'test-snyk-audit: bash >= 4 required\n' >&2
    exit 2
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
readonly GATE="${SCRIPT_DIR}/snyk-audit.sh"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "${WORK_DIR}"' EXIT

FAILURES=0

assert_eq() {
    local expected="$1"
    local actual="$2"
    local label="$3"
    if [[ ${expected} == "${actual}" ]]; then
        printf 'ok   %s\n' "${label}"
    else
        printf 'FAIL %s (expected %s, got %s)\n' "${label}" "${expected}" "${actual}" >&2
        FAILURES=$((FAILURES + 1))
    fi
}

assert_file() {
    local path="$1"
    local label="$2"
    if [[ -f ${path} ]]; then
        printf 'ok   %s\n' "${label}"
    else
        printf 'FAIL %s (missing file: %s)\n' "${label}" "${path}" >&2
        FAILURES=$((FAILURES + 1))
    fi
}

# The stub: honours whoami / secrets --help, writes the SARIF file it is
# handed via --sarif-file-output=, and exits with the per-suite code the
# FAKE_* variables carry (default 0).
make_stub() {
    local bin_dir="$1"
    mkdir -p "${bin_dir}"
    cat >"${bin_dir}/snyk" <<'STUB'
#!/usr/bin/env bash
set -u
case "${1:-}" in
    whoami) exit "${FAKE_WHOAMI_RC:-0}" ;;
    secrets)
        if [[ "${2:-}" == '--help' ]]; then
            exit "${FAKE_SECRETS_HELP_RC:-0}"
        fi
        exit "${FAKE_SECRETS_RC:-0}"
        ;;
esac
for arg in "$@"; do
    case "${arg}" in
        --sarif-file-output=*) : >"${arg#--sarif-file-output=}" ;;
    esac
done
case "${1:-}" in
    test) exit "${FAKE_OSS_RC:-0}" ;;
    code) exit "${FAKE_CODE_RC:-0}" ;;
    iac) exit "${FAKE_IAC_RC:-0}" ;;
esac
exit 0
STUB
    chmod +x "${bin_dir}/snyk"
}

# run_gate STUB_BIN — runs the gate in a fresh project dir under a
# scrubbed environment. Inputs arrive as ordinary shell variables in the
# caller's environment (SNYK_TOKEN, FAKE_*_RC) and are forwarded
# explicitly, so a case cannot leak state into the next. Results land in
# the globals LAST_PROJECT (the project dir) and GATE_RC (exit code);
# the function runs in the current shell on purpose — command
# substitution would run it in a subshell and the globals would be lost.
LAST_PROJECT=''
GATE_RC=0
run_gate() {
    local stub_bin="$1"
    LAST_PROJECT="$(mktemp -d "${WORK_DIR}/project.XXXXXX")"
    local rc=0
    env -i PATH="${stub_bin}:/usr/bin:/bin" HOME="${WORK_DIR}" \
        SNYK_TOKEN="${SNYK_TOKEN:-}" \
        FAKE_CODE_RC="${FAKE_CODE_RC:-0}" \
        FAKE_IAC_RC="${FAKE_IAC_RC:-0}" \
        FAKE_OSS_RC="${FAKE_OSS_RC:-0}" \
        FAKE_SECRETS_HELP_RC="${FAKE_SECRETS_HELP_RC:-0}" \
        FAKE_SECRETS_RC="${FAKE_SECRETS_RC:-0}" \
        FAKE_WHOAMI_RC="${FAKE_WHOAMI_RC:-0}" \
        "${GATE}" "${LAST_PROJECT}" >/dev/null 2>&1 || rc=$?
    GATE_RC="${rc}"
}

main() {
    [[ -x ${GATE} ]] || {
        printf 'gate script not executable: %s\n' "${GATE}" >&2
        exit 2
    }

    local stub_bin="${WORK_DIR}/bin"
    make_stub "${stub_bin}"

    # Case 1 (validation): everything clean -> gate 0, SARIF written.
    SNYK_TOKEN=test-token run_gate "${stub_bin}"
    assert_eq '0' "${GATE_RC}" 'all-clean gate exit'
    assert_file "${LAST_PROJECT}/.snyk-audit/open-source.sarif" 'open-source SARIF written'
    assert_file "${LAST_PROJECT}/.snyk-audit/code.sarif" 'code SARIF written'
    assert_file "${LAST_PROJECT}/.snyk-audit/secrets.log" 'secrets log written'

    # Case 2 (adversarial): SAST findings -> gate 1.
    SNYK_TOKEN=test-token FAKE_CODE_RC=1 run_gate "${stub_bin}"
    assert_eq '1' "${GATE_RC}" 'code findings gate exit'

    # Case 3 (adversarial): IaC suite error -> gate 2.
    SNYK_TOKEN=test-token FAKE_IAC_RC=2 run_gate "${stub_bin}"
    assert_eq '2' "${GATE_RC}" 'iac error gate exit'

    # Case 4 (adversarial): "no supported projects" is a skip -> gate 0.
    SNYK_TOKEN=test-token FAKE_OSS_RC=3 run_gate "${stub_bin}"
    assert_eq '0' "${GATE_RC}" 'no-supported-projects gate exit'

    # Case 5 (adversarial): snyk missing from PATH -> gate 2.
    SNYK_TOKEN=test-token run_gate "${WORK_DIR}/empty-bin"
    assert_eq '2' "${GATE_RC}" 'missing snyk gate exit'

    # Case 6 (adversarial): no token and whoami fails -> gate 2.
    FAKE_WHOAMI_RC=1 run_gate "${stub_bin}"
    assert_eq '2' "${GATE_RC}" 'unauthenticated gate exit'

    if ((FAILURES > 0)); then
        printf '%d assertion(s) failed\n' "${FAILURES}" >&2
        exit 1
    fi
    printf 'all assertions passed\n'
}

main "$@"
