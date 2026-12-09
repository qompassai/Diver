#!/bin/sh
# Import ORCID-auto-sync-capable public researcher identifiers into pass.
# Existing entries are preserved unless FORCE=1 is set.
set -eu

: "${PASS_PREFIX:=identities/research}"
: "${FORCE:=0}"

command -v pass >/dev/null 2>&1 || {
    printf '%s\n' 'error: pass is not installed or not in PATH' >&2
    exit 127
}

put_entry() {
    key=$1
    value=$2
    type=$3
    url=$4
    sync=$5

    if pass show "$key" >/dev/null 2>&1 && [ "$FORCE" != 1 ]; then
        printf 'skip: %s already exists (set FORCE=1 to replace)\n' "$key" >&2
        return 0
    fi

    {
        printf '%s\n' "$value"
        printf 'type: %s\n' "$type"
        printf 'url: %s\n' "$url"
        printf 'orcid-auto-sync: %s\n' "$sync"
        printf 'visibility: public\n'
        printf 'verified: 2026-10-12\n'
    } | pass insert -m -f "$key" >/dev/null

    printf 'saved: %s\n' "$key"
}

put_entry \
    "$PASS_PREFIX/orcid" \
    '0000-0002-0302-4812' \
    'ORCID iD' \
    'https://orcid.org/0000-0002-0302-4812' \
    'hub'

put_entry \
    "$PASS_PREFIX/web-of-science-researcherid" \
    'HNQ-0292-2023' \
    'Web of Science ResearcherID' \
    'https://www.webofscience.com/wos/author/record/HNQ-0292-2023' \
    'bidirectional-configurable'
