#!/usr/bin/env bash
# ==============================================================================
#  Ocean Fronts Roadmap | Count species exposed to fishing
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Combine the species maps listed in the data-preparation manifest.
#
#  Preview from the repository root
#    Set run_dir as in docs/roadmap-analysis-on-grit.md.
#    overlap_dir="$ROADMAP_RUN_DIR/overlap"
#    DRY_RUN=1 bash scripts/runners/run_06_count_species_exposure.sh \
#      "$run_dir/exposure" "$overlap_dir" --all
#
#  Options
#    Default to all 106 completed species.
#    Preview is the default. Set DRY_RUN=0 only for an authorized submission.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate the stage arguments -----------------

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"

usage() {
  echo "Usage: bash scripts/runners/run_06_count_species_exposure.sh OUTPUT_DIR SPECIES_OVERLAP_DIR [--pilot|--all]" >&2
  exit 1
}

if [[ $# != 2 && $# != 3 ]]; then usage; fi
if [[ $# == 2 ]]; then set -- "$@" --all; fi
if [[ "$3" != --pilot && "$3" != --all ]]; then usage; fi
export ROADMAP_AQUAX_RANGE_RULE="${ROADMAP_AQUAX_RANGE_RULE-positive}"
case "$ROADMAP_AQUAX_RANGE_RULE" in
  positive|nonmissing) printf 'Expected AquaX Current range rule: %s\n' "$ROADMAP_AQUAX_RANGE_RULE" ;;
  *) echo "Use positive or nonmissing for ROADMAP_AQUAX_RANGE_RULE." >&2; exit 1 ;;
esac

# --- 2) Pass the resource request and inputs to the shared runner -------------

source scripts/runners/analysis_job.sh
run_analysis_job 06_count_species_exposure 1 24G 04:00:00 "$@"
