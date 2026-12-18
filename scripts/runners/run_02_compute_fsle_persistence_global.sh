#!/usr/bin/env bash
# ==============================================================================
# Ocean Fronts Roadmap | Compute global velocity-front persistence
#
# Purpose
#   Preview the GRIT job. Set DRY_RUN=0 to submit an authorized run.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate arguments ------------------------------
repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"
usage() {
  echo "Usage: bash scripts/runners/run_02_compute_fsle_persistence_global.sh OUTPUT_DIR AVISO_DIR [FIRST_MONTH LAST_MONTH]" >&2
  exit 1
}
if [[ $# != 2 && $# != 4 ]]; then usage; fi

# --- 2) Preview the stage and its resource request -------------------------------
source scripts/runners/analysis_job.sh
run_analysis_job 02_compute_fsle_persistence_global 10 128G 24:00:00 "$@"
