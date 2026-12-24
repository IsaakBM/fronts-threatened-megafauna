#!/usr/bin/env bash
# ==============================================================================
#  Ocean Fronts Roadmap | Check the Figure S5 and Table S3 launchers
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Extend the sensitivity launcher checks to Step 12 and both ways of
#    running Step 13, without contacting the scheduler.
#
#  Inputs
#    Stage runners and workers in this checkout.
#
#  Outputs
#    Report checks to the console. Use the same temporary worker as the
#    checks for Steps 10 and 11.
#
#  Run from the repository root
#    bash tests/check_supplement_launchers.sh
# ==============================================================================

set -euo pipefail

# --- 1) Run the existing launcher checks and reuse their temporary worker -----

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$repo_root"
source tests/check_sensitivity_launchers.sh

# --- 2) Check the species inputs and the optional regional comparison ---------

check_stage 12_species_front_exposure 24G 04:00:00 "front masks" "exposure counts" \
  "species maps" "sensitivity inputs"
check_stage 13_table_s3_sensitivity 2G 00:15:00 "step 10 tables"
check_stage 13_table_s3_sensitivity 2G 00:15:00 --regions-only

if bash scripts/runners/run_13_table_s3_sensitivity.sh output --invalid >/dev/null 2>&1; then
  echo "Unexpected acceptance of an unknown Step 13 option" >&2
  exit 1
fi
