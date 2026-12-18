#!/usr/bin/env bash
# ==============================================================================
# Ocean Fronts Roadmap | Summarize exposure by front zone and latitude band
#
# Purpose
#   Preview the GRIT job. Set DRY_RUN=0 to submit an authorized run.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate arguments ------------------------------
repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"
usage() {
  echo "Usage: bash scripts/runners/run_07_summarize_inside_outside_area.sh OUTPUT_DIR FRONT_OUTPUT_DIR EXPOSURE_OUTPUT_DIR" >&2
  exit 1
}
if [[ $# != 3 ]]; then usage; fi

# --- 2) Preview the stage and its resource request -------------------------------
source scripts/runners/analysis_job.sh
run_analysis_job 07_summarize_inside_outside_area 1 16G 02:00:00 "$@"
