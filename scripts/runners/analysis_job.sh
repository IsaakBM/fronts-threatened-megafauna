#!/usr/bin/env bash
# ==============================================================================
# Ocean Fronts Roadmap | Shared dry-run and submission logic for analysis stages
# ==============================================================================

# --- 1) Resolve the checkout, resources, and destination -------------------------
run_analysis_job() {
  local stage="$1" cpus="$2" memory="$3" walltime="$4"
  shift 4
  local output="$1"
  shift
  local dry_run="${DRY_RUN:-1}" log_dir="$PWD/logs"

  if [[ "$dry_run" != 0 && "$dry_run" != 1 ]]; then
    echo "DRY_RUN must be 0 (submit) or 1 (preview)." >&2
    return 1
  fi
  if [[ "$output" != /* ]]; then output="$PWD/$output"; fi
  export ROADMAP_ANALYSIS_COMMIT
  ROADMAP_ANALYSIS_COMMIT=$(git rev-parse HEAD)
  export ROADMAP_SCRATCH_ROOT="${ROADMAP_SCRATCH_ROOT:-/home/hpc-scratch/${USER}/fronts-threatened-megafauna}"

  # --- 2) Print the exact command before any submission --------------------------
  local command=(sbatch --parsable --chdir="$PWD" --cpus-per-task="$cpus"
    --mem="$memory" --time="$walltime"
    --output="$log_dir/$stage-%j.out" --error="$log_dir/$stage-%j.err")
  if [[ -n "${ROADMAP_SLURM_EXCLUDE:-}" ]]; then
    command+=(--exclude="$ROADMAP_SLURM_EXCLUDE")
  fi
  command+=("scripts/slurm/$stage.slurm.sh" "$output" "$@")

  printf 'Stage: %s\nAnalysis revision: %s\nOutput: %s\nScratch fallback: %s\n' \
    "$stage" "$ROADMAP_ANALYSIS_COMMIT" "$output" "$ROADMAP_SCRATCH_ROOT"
  printf 'Inputs and settings:'
  printf ' %q' "$@"
  printf '\nSlurm command:'
  printf ' %q' "${command[@]}"
  printf '\n'
  if [[ "$dry_run" == 1 ]]; then
    echo "Dry run. No job submitted."
    return 0
  fi

  # --- 3) Check that the recorded revision can be reproduced ---------------------
  if [[ -n "$(git --no-optional-locks status --porcelain)" ]]; then
    echo "Commit the analysis changes before submitting to GRIT." >&2
    return 1
  fi
  if [[ -e "$output" || -L "$output" ]]; then
    echo "Choose a new output directory: $output" >&2
    return 1
  fi
  mkdir -p -- "$log_dir"
  "${command[@]}"
}
