#!/usr/bin/env bash
# ==============================================================================
#  Ocean Fronts Roadmap | Compare exposure across species groups and omissions
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Omit one species at a time and compare each taxonomic group and
#    range source with its complement on the original ocean grid.
#
#  Preview from the repository root
#    Set the paths as in docs/sensitivity-on-grit.md.
#    DRY_RUN=1 bash scripts/runners/run_11_species_sensitivity.sh \
#      "$run_dir/species-sensitivity" "$front_dir" "$exposure_dir" \
#      "$overlap_dir" "$metadata_dir"
#
#  Options
#    Use the 106 reviewed maps and the sensitivity tables from data-prep.
#    The final input directory contains the three metadata CSVs.
#    Preview is the default. Set DRY_RUN=0 only for an authorized submission.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate the stage arguments -----------------

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"

usage() {
  echo "Usage: bash scripts/runners/run_11_species_sensitivity.sh OUTPUT_DIR FRONT_OUTPUT_DIR EXPOSURE_OUTPUT_DIR SPECIES_OVERLAP_DIR SENSITIVITY_INPUT_DIR" >&2
  exit 1
}

if [[ $# != 5 ]]; then usage; fi
for path in "$@"; do
  if [[ -z "$path" ]]; then usage; fi
done

# --- 2) Pass the resource request and inputs to the shared runner -------------

source scripts/runners/analysis_job.sh
run_analysis_job 11_species_sensitivity 1 24G 04:00:00 "$@"
