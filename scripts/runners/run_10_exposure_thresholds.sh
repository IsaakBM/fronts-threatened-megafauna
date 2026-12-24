#!/usr/bin/env bash
# ==============================================================================
#  Ocean Fronts Roadmap | Compare exposure across species counts
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Summarize the area with exactly k exposed species and the area with
#    at least k exposed species for each front and latitude band.
#
#  Preview from the repository root
#    Set the paths as in docs/sensitivity-on-grit.md.
#    DRY_RUN=1 bash scripts/runners/run_10_exposure_thresholds.sh \
#      "$run_dir/thresholds" "$front_dir" "$exposure_dir"
#
#  Options
#    Use the pilot masks and the 106-species exposure raster from Step 07.
#    Choose a new directory for the threshold tables.
#    Preview is the default. Set DRY_RUN=0 only for an authorized submission.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate the stage arguments -----------------

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"

usage() {
  echo "Usage: bash scripts/runners/run_10_exposure_thresholds.sh OUTPUT_DIR FRONT_OUTPUT_DIR EXPOSURE_OUTPUT_DIR" >&2
  exit 1
}

if [[ $# != 3 ]]; then usage; fi
for path in "$@"; do
  if [[ -z "$path" ]]; then usage; fi
done

# --- 2) Pass the resource request and inputs to the shared runner -------------

source scripts/runners/analysis_job.sh
run_analysis_job 10_exposure_thresholds 1 16G 02:00:00 "$@"
