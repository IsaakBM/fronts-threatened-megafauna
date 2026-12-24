#!/usr/bin/env bash
# ==============================================================================
#  Ocean Fronts Roadmap | Summarize exposure by front and latitude
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Compare ocean area, exposure coverage and exposed-species richness.
#    The front and exposure directories must refer to the same 0.05° grid.
#
#  Preview from the repository root
#    Set run_root and run_dir as in docs/roadmap-analysis-on-grit.md.
#    front_dir="$run_root/fronts-analysis-pilot-acfe337/fronts"
#    DRY_RUN=1 bash scripts/runners/run_07_summarize_inside_outside_area.sh \
#      "$run_dir/tables" "$front_dir" "$run_dir/exposure"
#
#  Options
#    Pass the Step 03 directory first and the Step 06 directory second.
#    Reuse the same pair for Figure 1.
#    Preview is the default. Set DRY_RUN=0 only for an authorized submission.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate the stage arguments -----------------

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"

usage() {
  echo "Usage: bash scripts/runners/run_07_summarize_inside_outside_area.sh OUTPUT_DIR FRONT_OUTPUT_DIR EXPOSURE_OUTPUT_DIR" >&2
  exit 1
}

if [[ $# != 3 ]]; then usage; fi

# --- 2) Pass the resource request and inputs to the shared runner -------------

source scripts/runners/analysis_job.sh
run_analysis_job 07_summarize_inside_outside_area 1 16G 02:00:00 "$@"
