#!/usr/bin/env bash
# ==============================================================================
#  Ocean Fronts Roadmap | Prepare front and ocean masks
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Align the front definitions and land geometry to the exposure grid.
#    Use archived polygons below or supply the Q3 TIFF and median39 NetCDF.
#
#  Preview from the repository root
#    Set run_dir as in docs/roadmap-analysis-on-grit.md.
#    velocity=outputs/fronts/velocity/polygons/fsle_quartiles_1994_2022_Q3_pct_cut50.rds
#    thermal=outputs/fronts/thermal/polygons/thermal_front_persistence_q75_data_median39.rds
#    DRY_RUN=1 bash scripts/runners/run_03_build_front_hotspot_polygons.sh \
#      "$run_dir/fronts" "$velocity" "$thermal" naturalearth --verify-archive
#
#  Options
#    Use naturalearth or a land geometry file. The optional --verify-archive
#    checks both individual front masks against the reference polygons.
#    Preview is the default. Set DRY_RUN=0 only for an authorized submission.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate the stage arguments -----------------

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"

usage() {
  echo "Usage: bash scripts/runners/run_03_build_front_hotspot_polygons.sh OUTPUT_DIR VELOCITY_RDS_OR_Q3_TIF THERMAL_RDS_OR_MEDIAN39_NC LAND_FILE_OR_naturalearth [--verify-archive]" >&2
  exit 1
}

if [[ $# != 4 && $# != 5 ]]; then usage; fi
if [[ $# == 5 && "$5" != --verify-archive ]]; then usage; fi

# --- 2) Pass the resource request and inputs to the shared runner -------------

source scripts/runners/analysis_job.sh
run_analysis_job 03_build_front_hotspot_polygons 2 16G 02:00:00 "$@"
