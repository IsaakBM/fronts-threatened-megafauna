#!/usr/bin/env bash
# ==============================================================================
#  Ocean Fronts Roadmap | Compare exposure within each species range
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Measure the share of each species' mapped ocean range with positive
#    effort inside and outside fronts for Figure S5.
#
#  Preview from the repository root
#    Set the paths as in docs/supplement-analyses.md.
#    DRY_RUN=1 bash scripts/runners/run_12_species_front_exposure.sh \
#      "$run_dir/species-fronts" "$front_dir" "$exposure_dir" \
#      "$overlap_dir" "$metadata_dir"
#
#  Options
#    Use the same maps and metadata as Step 11. Step 12 reads the original
#    inputs directly and can run independently of the omission analysis.
#    Preview is the default. Set DRY_RUN=0 only for an authorized submission.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate the stage arguments -----------------

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"

usage() {
  echo "Usage: bash scripts/runners/run_12_species_front_exposure.sh OUTPUT_DIR FRONT_OUTPUT_DIR EXPOSURE_OUTPUT_DIR SPECIES_OVERLAP_DIR SENSITIVITY_INPUT_DIR" >&2
  exit 1
}

if [[ $# != 5 ]]; then usage; fi
for path in "$@"; do
  if [[ -z "$path" ]]; then usage; fi
done

# --- 2) Pass the resource request and inputs to the shared runner -------------

source scripts/runners/analysis_job.sh
run_analysis_job 12_species_front_exposure 1 24G 04:00:00 "$@"
