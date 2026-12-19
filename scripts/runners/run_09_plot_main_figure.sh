#!/usr/bin/env bash
# ==============================================================================
# Ocean Fronts Roadmap | Render Figure 1 using the shared front and species grids
#
# Purpose
#   Preview the GRIT job. Set DRY_RUN=0 to submit an authorized run.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate arguments ------------------------------
repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"
usage() {
  echo "Usage: bash scripts/runners/run_09_plot_main_figure.sh OUTPUT_DIR FRONT_OUTPUT_DIR EXPOSURE_OUTPUT_DIR [--crop-poles|--simplified]" >&2
  exit 1
}
if [[ $# != 3 && $# != 4 ]]; then usage; fi
if [[ $# == 4 && "$4" != --crop-poles && "$4" != --simplified ]]; then usage; fi

# --- 2) Preview the stage and its resource request -------------------------------
source scripts/runners/analysis_job.sh
run_analysis_job 09_plot_main_figure 1 24G 02:00:00 "$@"
