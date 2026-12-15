
# Generate the SCIP index that diver's dev.scip layer consumes, on demand.
# The index is a generated artefact: gitignored, never committed.
# Route follows lua/dev/scip/config.lua's lua indexer registration
# (command `scip-lua`, args `index .`); the index lands at the root
# index.scip path that dev.scip's index_file setting resolves.
scip:
    #!/usr/bin/env bash
    set -euo pipefail
    if command -v scip-lua >/dev/null 2>&1; then
        scip-lua index .
    else
        echo "scip: no SCIP indexer found (need scip-lua on PATH)" >&2
        exit 1
    fi
