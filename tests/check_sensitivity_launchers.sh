#!/usr/bin/env bash
# ==============================================================================
#  Ocean Fronts Roadmap | Check the sensitivity launchers and workers
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Check default previews, resources and argument order for Steps 10 and
#    11 without access to GRIT, the individual species maps or Slurm.
#
#  Inputs
#    The two stage runners, workers and R entry points in this checkout.
#
#  Outputs
#    Report checks to the console. Keep temporary files outside the checkout.
#
#  Run from the repository root
#    bash tests/check_sensitivity_launchers.sh
# ==============================================================================

set -euo pipefail

# --- 1) Keep the scheduler and the R stages out of the local check ------------

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$repo_root"
work=$(mktemp -d "${TMPDIR:-/tmp}/roadmap-launchers.XXXXXX")
trap 'rm -rf -- "$work"' EXIT

# Clear inherited settings before checking the default. If a preview
# ever reaches sbatch, fail locally before it can contact the scheduler.
unset DRY_RUN ROADMAP_SLURM_EXCLUDE
printf '%s\n' '#!/usr/bin/env bash' 'exit 1' > "$work/sbatch"
chmod +x "$work/sbatch"
export PATH="$work:$PATH"

# Run each worker from the temporary directory. Capture the arguments
# where the shared worker would start the R stage.
mkdir -p "$work/scripts/slurm"
cat > "$work/scripts/slurm/analysis_job.sh" <<'EOF'
run_analysis_stage() {
  printf '%s\n' "$@"
}
EOF

# --- 2) Match the preview and worker to the expected stage and resources ------

check_stage() {
  local stage="$1" memory="$2" walltime="$3"
  shift 3
  local runner="scripts/runners/run_$stage.sh"
  local worker="scripts/slurm/$stage.slurm.sh"
  local entry="scripts/pipeline/$stage.R"
  local output="$work/new run/$stage" preview command

  bash -n "$runner"
  bash -n "$worker"
  test -f "$entry"
  grep -Fxq "#SBATCH --cpus-per-task=1" "$worker"
  grep -Fxq "#SBATCH --mem=$memory" "$worker"
  grep -Fxq "#SBATCH --time=$walltime" "$worker"

  preview=$(bash "$runner" "$output" "$@")
  command=$(printf ' %q' "$worker" "$output" "$@")
  grep -Fq -- "--cpus-per-task=1 --mem=$memory --time=$walltime" <<< "$preview"
  grep -Fq -- "$command" <<< "$preview"
  grep -Fxq "Dry run. No job submitted." <<< "$preview"
  test ! -e "$work/new run"

  # Pass a path containing spaces at each position. A missing quote
  # would turn one directory into two arguments.
  printf '%s\n' "$entry" "$output" "$@" > "$work/expected"
  (cd "$work" && bash "$repo_root/$worker" "$output" "$@") > "$work/observed"
  cmp "$work/expected" "$work/observed"

  if bash "$runner" "$@" >/dev/null 2>&1 ||
     bash "$runner" "$output" "$@" extra >/dev/null 2>&1 ||
     bash "$runner" "" "$@" >/dev/null 2>&1 ||
     DRY_RUN=invalid bash "$runner" "$output" "$@" >/dev/null 2>&1; then
    echo "Unexpected acceptance of invalid arguments for $stage" >&2
    exit 1
  fi
  echo "PASS  $stage preview, resources, worker arguments and invalid inputs"
}

# --- 3) Check the common raster inputs and the two extra species directories --

check_stage 10_exposure_thresholds 16G 02:00:00 "front masks" "exposure counts"
check_stage 11_species_sensitivity 24G 04:00:00 "front masks" "exposure counts" \
  "species maps" "sensitivity inputs"
