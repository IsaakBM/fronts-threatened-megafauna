#!/usr/bin/env bash
# ==============================================================================
#  Ocean Fronts Roadmap | Render Figure 1
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Plot the Step 06 exposure raster using the Step 03 masks and polygons.
#    Use the same two input directories as the Step 07 summaries.
#
#  Preview from the repository root
#    Set run_root and run_dir as in docs/roadmap-analysis-on-grit.md.
#    front_dir="$run_root/fronts-analysis-pilot-acfe337/fronts"
#    DRY_RUN=1 bash scripts/runners/run_09_plot_main_figure.sh \
#      "$run_dir/figure" "$front_dir" "$run_dir/exposure"
#
#  Options
#    For a different view append --crop-poles or --simplified and choose
#    a fresh output directory. All views retain the global class breaks.
#    Preview is the default. Set DRY_RUN=0 only for an authorized submission.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate the stage arguments -----------------

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"

usage() {
  echo "Usage: bash scripts/runners/run_09_plot_main_figure.sh OUTPUT_DIR FRONT_OUTPUT_DIR EXPOSURE_OUTPUT_DIR [--crop-poles|--simplified]" >&2
  exit 1
}

if [[ $# != 3 && $# != 4 ]]; then usage; fi
if [[ $# == 4 && "$4" != --crop-poles && "$4" != --simplified ]]; then usage; fi

# --- 2) Pass the resource request and inputs to the shared runner -------------

source scripts/runners/analysis_job.sh
run_analysis_job 09_plot_main_figure 1 24G 02:00:00 "$@"
