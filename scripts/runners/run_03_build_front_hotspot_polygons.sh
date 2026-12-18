#!/usr/bin/env bash
# ==============================================================================
# Ocean Fronts Roadmap | Prepare aligned front and ocean masks
#
# Purpose
#   Preview the GRIT job. Set DRY_RUN=0 to submit an authorized run.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate arguments ------------------------------
repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"
usage() {
  echo "Usage: bash scripts/runners/run_03_build_front_hotspot_polygons.sh OUTPUT_DIR VELOCITY_RDS_OR_Q3_TIF THERMAL_RDS_OR_MEDIAN39_NC LAND_FILE_OR_naturalearth [--verify-archive]" >&2
  exit 1
}
if [[ $# != 4 && $# != 5 ]]; then usage; fi
if [[ $# == 5 && "$5" != --verify-archive ]]; then usage; fi

# --- 2) Preview the stage and its resource request -------------------------------
source scripts/runners/analysis_job.sh
run_analysis_job 03_build_front_hotspot_polygons 2 16G 02:00:00 "$@"
