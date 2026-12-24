#!/usr/bin/env bash
# ==============================================================================
#  Ocean Fronts Roadmap | Compare geographic and threshold sensitivity
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Omit each hemispheric latitude band in turn and calculate a global
#    area-weighted upper quartile for Table S3.
#
#  Preview from the repository root
#    Set the paths as in docs/supplement-analyses.md.
#    DRY_RUN=1 bash scripts/runners/run_13_table_s3_sensitivity.sh \
#      "$run_dir/table-s3" "$run_dir/thresholds"
#
#  Options
#    Pass the completed Step 10 directory for both comparisons. To run
#    only the geographic comparison, use --regions-only in its place.
#    Preview is the default. Set DRY_RUN=0 only for an authorized submission.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate the stage arguments -----------------

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"

usage() {
  echo "Usage: bash scripts/runners/run_13_table_s3_sensitivity.sh OUTPUT_DIR STEP_10_DIR|--regions-only" >&2
  exit 1
}

if [[ $# != 2 ]]; then usage; fi
for path in "$@"; do
  if [[ -z "$path" ]]; then usage; fi
done
if [[ "$2" == --* && "$2" != --regions-only ]]; then usage; fi

# --- 2) Pass the resource request and inputs to the shared runner -------------

source scripts/runners/analysis_job.sh
run_analysis_job 13_table_s3_sensitivity 1 2G 00:15:00 "$@"
