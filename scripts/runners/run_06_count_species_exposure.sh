#!/usr/bin/env bash
# ==============================================================================
# Ocean Fronts Roadmap | Count exposed species from the fishing-effort manifest
#
# Purpose
#   Preview the GRIT job. Set DRY_RUN=0 to submit an authorized run.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate arguments ------------------------------
repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"
usage() {
  echo "Usage: bash scripts/runners/run_06_count_species_exposure.sh OUTPUT_DIR SPECIES_OVERLAP_DIR [--pilot|--all]" >&2
  exit 1
}
if [[ $# != 2 && $# != 3 ]]; then usage; fi
if [[ $# == 2 ]]; then set -- "$@" --pilot; fi
if [[ "$3" != --pilot && "$3" != --all ]]; then usage; fi

# --- 2) Preview the stage and its resource request -------------------------------
source scripts/runners/analysis_job.sh
run_analysis_job 06_count_species_exposure 1 24G 04:00:00 "$@"
