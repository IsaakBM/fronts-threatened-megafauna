#!/usr/bin/env bash
# ==============================================================================
#  Ocean Fronts Roadmap | Shared Slurm submission function
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Build the sbatch command once for preview and submission. Source this
#    file from a stage runner after changing to the repository root.
#
#  Arguments to run_analysis_job
#    Stage name, CPUs, memory, wall time, output directory, then R inputs.
#    The stage name selects the matching worker under scripts/slurm/.
#
#  Environment
#    DRY_RUN defaults to 1. Only 0 enables submission.
#    ROADMAP_SLURM_EXCLUDE optionally lists nodes to exclude.
#    ROADMAP_SCRATCH_ROOT supplies scratch space when SLURM_TMPDIR is unset.
#
#  Outputs
#    The preview prints the absolute destination, revision and quoted command.
#    Submitted jobs write standard output and error under logs/.
# ==============================================================================

run_analysis_job() {
  # --- 1) Separate scheduler resources from the arguments for R ---------------

  local stage="$1" cpus="$2" memory="$3" walltime="$4"
  shift 4
  local output="$1"
  shift
  local dry_run="${DRY_RUN:-1}" log_dir="$PWD/logs"

  if [[ "$dry_run" != 0 && "$dry_run" != 1 ]]; then
    echo "DRY_RUN must be 0 (submit) or 1 (preview)." >&2
    return 1
  fi

  # Record the revision now so the worker can detect a checkout change
  # while the job waits in the queue.
  if [[ "$output" != /* ]]; then output="$PWD/$output"; fi
  export ROADMAP_ANALYSIS_COMMIT
  ROADMAP_ANALYSIS_COMMIT=$(git rev-parse HEAD)
  export ROADMAP_SCRATCH_ROOT="${ROADMAP_SCRATCH_ROOT:-/home/hpc-scratch/${USER}/fronts-threatened-megafauna}"

  # --- 2) Build and print the exact submission command ------------------------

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

  # Return before creating logs or contacting the scheduler. A preview
  # displays the command even when the destination already exists.
  if [[ "$dry_run" == 1 ]]; then
    echo "Dry run. No job submitted."
    return 0
  fi

  # --- 3) Verify the checkout and check that the destination is unused --------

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
