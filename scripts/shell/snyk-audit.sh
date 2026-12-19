#!/usr/bin/env bash
# snyk-audit.sh — pre-submission Snyk audit gate (diver: scripts/shell/)
#
# Purpose:
#   Run the same Snyk suites an external assessor runs, locally and
#   strictly, before a project is submitted anywhere: Snyk Open Source
#   (dependency vulnerabilities + licences), Snyk Code (SAST), and Snyk
#   IaC. A fourth suite, Snyk Secrets, runs only when the installed CLI
#   provides it (probed, never assumed). Findings are gated at
#   --severity-threshold=low: anything Snyk reports fails the gate.
#
# Usage:
#   snyk-audit.sh [PROJECT_DIR]        (default: current directory)
#
# Outputs (side effects):
#   <PROJECT_DIR>/.snyk-audit/    one SARIF report + one console log per
#                                 suite (add this directory to .gitignore)
#   stdout                        one verdict line per suite
#   stderr                        progress + error diagnostics
#
# Exit codes:
#   0   every suite clean at the threshold (a suite reporting "no
#       supported projects" counts as skipped, not failed)
#   1   at least one suite found issues at or above the threshold
#   2   usage error, missing prerequisite, or a suite errored
#
# Required: the snyk CLI on PATH (https://docs.snyk.io/snyk-cli), and
#   Snyk authentication: SNYK_TOKEN set, or a token in the pass store
#   (snyk/pat, then snyk/api), or a stored login from `snyk auth`.
#
#   A zeroth suite, corpus, runs first (FOSS first pass): the local
#   vulncorpus audit over the project's dependency manifests — no
#   network, no quota, Snyk remains the ground truth. Its exit
#   contract mirrors this gate's: 0 clean, 1 findings, 2 cannot fully
#   evaluate (verdict UNKNOWN), 3 no supported manifests (skipped).
#   A missing vulncorpus binary is a reported skip, never a silent
#   pass. Binary and data dir override via VULNCORPUS_BIN /
#   VULNCORPUS_DATA_DIR.
#   timeout(1) from coreutils bounds every network call.

set -euo pipefail

if ((BASH_VERSINFO[0] < 4)); then
    printf 'snyk-audit: bash >= 4 required (found %s)\n' "${BASH_VERSION}" >&2
    exit 2
fi

readonly AUDIT_DIR_NAME='.snyk-audit'
readonly AUTH_PROBE_TIMEOUT_S=30
readonly PROBE_TIMEOUT_S=30
readonly SCAN_TIMEOUT_S=600
readonly SEVERITY_THRESHOLD='low'
readonly VULNCORPUS_BIN="${VULNCORPUS_BIN:-${HOME}/workspace/vuln-corpus/target/release/vulncorpus}"
readonly VULNCORPUS_DATA_DIR="${VULNCORPUS_DATA_DIR:-${HOME}/workspace/vuln-corpus/data}"

# Set by main() once the project dir is validated; run_suite reads it.
OUT_DIR=''

die() {
    printf 'snyk-audit: %s\n' "$1" >&2
    exit 2
}

usage() {
    printf 'usage: snyk-audit.sh [PROJECT_DIR]\n' >&2
    exit 2
}

# run_suite NAME SARIF_NAME SUITE_ARGS...
# Runs one Snyk suite under the scan timeout, capturing its console log.
# Snyk's exit contract: 0 clean, 1 issues at/above threshold, 2 error,
# 3 no supported projects detected (a skip, not a failure). The numeric
# code is echoed on stdout; all diagnostics go to stderr and the log.
run_suite() {
    local name="$1"
    local sarif_name="$2"
    shift 2
    local log_file="${OUT_DIR}/${name}.log"
    local rc=0
    printf 'snyk-audit: running %s ...\n' "${name}" >&2
    timeout "${SCAN_TIMEOUT_S}s" snyk "$@" \
        --severity-threshold="${SEVERITY_THRESHOLD}" \
        --sarif-file-output="${OUT_DIR}/${sarif_name}" \
        >"${log_file}" 2>&1 || rc=$?
    printf '%s' "${rc}"
}

main() {
    if (($# > 1)); then
        usage
    fi
    local project_dir="${1:-$PWD}"
    [[ -d ${project_dir} ]] || die "project dir not found: ${project_dir}"
    project_dir="$(cd "${project_dir}" && pwd)"

    command -v snyk >/dev/null 2>&1 ||
        die 'snyk CLI not on PATH (install: https://docs.snyk.io/snyk-cli)'
    command -v timeout >/dev/null 2>&1 || die 'timeout(1) not on PATH'

    # Auth: an explicit token wins; otherwise the token is read from
    # the pass store (snyk/pat, then snyk/api); otherwise fall back to
    # a stored `snyk auth` login, probed with a bounded whoami.
    if [[ -z ${SNYK_TOKEN:-} ]] && command -v pass >/dev/null 2>&1; then
        local pass_entry pass_token
        for pass_entry in snyk/pat snyk/api; do
            if pass_token="$(timeout 10 pass show "${pass_entry}" 2>/dev/null)" &&
                [[ -n ${pass_token} ]]; then
                SNYK_TOKEN="${pass_token}"
                export SNYK_TOKEN
                break
            fi
        done
    fi
    if [[ -z ${SNYK_TOKEN:-} ]]; then
        local whoami_rc=0
        timeout "${AUTH_PROBE_TIMEOUT_S}s" snyk whoami >/dev/null 2>&1 || whoami_rc=$?
        if ((whoami_rc != 0)); then
            die 'no SNYK_TOKEN, no pass entry, and no stored snyk login (run: snyk auth, export SNYK_TOKEN, or pass insert snyk/pat)'
        fi
    fi

    OUT_DIR="${project_dir}/${AUDIT_DIR_NAME}"
    mkdir -p "${OUT_DIR}"

    local -a suite_names=()
    local -a suite_codes=()
    local name rc

    # Corpus suite: the FOSS first pass (see header). Probed like the
    # secrets suite: absence is reported on stderr, never silent.
    if [[ -x ${VULNCORPUS_BIN} ]]; then
        rc=0
        printf 'snyk-audit: running corpus ...\n' >&2
        timeout "${SCAN_TIMEOUT_S}s" "${VULNCORPUS_BIN}" \
            --data-dir "${VULNCORPUS_DATA_DIR}" audit "${project_dir}" \
            >"${OUT_DIR}/corpus.log" 2>&1 || rc=$?
        suite_names+=('corpus')
        suite_codes+=("${rc}")
    else
        printf 'snyk-audit: corpus suite skipped (no vulncorpus binary at %s)\n' \
            "${VULNCORPUS_BIN}" >&2
    fi

    name='open-source'
    rc="$(run_suite "${name}" 'open-source.sarif' test "${project_dir}")"
    suite_names+=("${name}")
    suite_codes+=("${rc}")

    name='code'
    rc="$(run_suite "${name}" 'code.sarif' code test "${project_dir}")"
    suite_names+=("${name}")
    suite_codes+=("${rc}")

    name='iac'
    rc="$(run_suite "${name}" 'iac.sarif' iac test "${project_dir}")"
    suite_names+=("${name}")
    suite_codes+=("${rc}")

    # Secrets: probe-gated. The subcommand is newer than the rest of the
    # surface, so its absence is a reported skip, never a silent pass.
    # It is invoked with no reporting flags: its flag surface is not
    # assumed, only its exit code is read.
    local probe_rc=0
    timeout "${PROBE_TIMEOUT_S}s" snyk secrets --help >/dev/null 2>&1 || probe_rc=$?
    if ((probe_rc == 0)); then
        rc=0
        printf 'snyk-audit: running secrets ...\n' >&2
        timeout "${SCAN_TIMEOUT_S}s" snyk secrets test "${project_dir}" \
            >"${OUT_DIR}/secrets.log" 2>&1 || rc=$?
        suite_names+=('secrets')
        suite_codes+=("${rc}")
    else
        printf 'snyk-audit: secrets suite skipped (this CLI has no snyk secrets command)\n' >&2
    fi

    # Verdicts: findings fail the gate (1); a suite error fails it
    # harder (2) but never masks a findings verdict already earned.
    local gate=0
    local i verdict
    for i in "${!suite_names[@]}"; do
        if [[ ${suite_names[$i]} == 'corpus' ]]; then
            case "${suite_codes[$i]}" in
                0)
                    verdict='CLEAN'
                    ;;
                1)
                    verdict='FINDINGS (gate failed)'
                    gate=1
                    ;;
                2)
                    verdict='UNKNOWN (corpus cannot fully evaluate)'
                    if ((gate == 0)); then
                        gate=2
                    fi
                    ;;
                3)
                    verdict='SKIPPED (no supported projects)'
                    ;;
                *)
                    verdict="ERROR (vulncorpus exit ${suite_codes[$i]})"
                    if ((gate == 0)); then
                        gate=2
                    fi
                    ;;
            esac
            printf '%-12s %s\n' "${suite_names[$i]}" "${verdict}"
            continue
        fi
        case "${suite_codes[$i]}" in
            0)
                verdict='CLEAN'
                ;;
            1)
                verdict='FINDINGS (gate failed)'
                gate=1
                ;;
            3)
                verdict='SKIPPED (no supported projects)'
                ;;
            *)
                verdict="ERROR (snyk exit ${suite_codes[$i]})"
                if ((gate == 0)); then
                    gate=2
                fi
                ;;
        esac
        printf '%-12s %s\n' "${suite_names[$i]}" "${verdict}"
    done
    printf 'snyk-audit: reports in %s\n' "${OUT_DIR}" >&2
    exit "${gate}"
}

main "$@"
