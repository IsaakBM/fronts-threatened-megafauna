#!/usr/bin/env bash
# ==============================================================================
#  Ocean Fronts Roadmap | Rebuild velocity-front persistence
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Read monthly AVISO stacks and calculate three daily FSLE persistence
#    classes. Omit the month pair for January 1994 through August 2022.
#
#  Preview from the repository root
#    Set run_dir as in docs/roadmap-analysis-on-grit.md.
#    aviso_dir=/home/sandbox-sparc/AVISO_monthly_rs
#    DRY_RUN=1 bash scripts/runners/run_02_compute_fsle_persistence_global.sh \
#      "$run_dir/fsle" "$aviso_dir" 2010-01 2010-03
#
#  Options
#    The example selects three months. Use YYYY-MM for both endpoints.
#    Preview is the default. Set DRY_RUN=0 only for an authorized submission.
# ==============================================================================

set -euo pipefail

# --- 1) Resolve the checkout and validate the stage arguments -----------------

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$repo_root"

usage() {
  echo "Usage: bash scripts/runners/run_02_compute_fsle_persistence_global.sh OUTPUT_DIR AVISO_DIR [FIRST_MONTH LAST_MONTH]" >&2
  exit 1
}

if [[ $# != 2 && $# != 4 ]]; then usage; fi

# --- 2) Pass the resource request and inputs to the shared runner -------------

source scripts/runners/analysis_job.sh
run_analysis_job 02_compute_fsle_persistence_global 10 128G 24:00:00 "$@"
