#!/usr/bin/env bash
# ==============================================================================
#  Ocean Fronts Roadmap | Shared Slurm worker function
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Run an R stage from the revision selected at submission. Publish the
#    complete output directory only after R exits successfully.
#
#  Arguments to run_analysis_stage
#    R script path, final output directory, then the stage-specific inputs.
#
#  Environment
#    The runner exports ROADMAP_ANALYSIS_COMMIT and ROADMAP_SCRATCH_ROOT.
#    Use SLURM_TMPDIR when available for temporary R and terra files.
# ==============================================================================

run_analysis_stage() {
  # --- 1) Verify the checkout before reading stage inputs ---------------------

  local entry="$1" output="$2"
  shift 2
  : "${ROADMAP_ANALYSIS_COMMIT:?Submit through the corresponding runner}"
  : "${ROADMAP_SCRATCH_ROOT:?Submit through the corresponding runner}"
  if [[ "$(git rev-parse HEAD)" != "$ROADMAP_ANALYSIS_COMMIT" ||
        -n "$(git --no-optional-locks status --porcelain)" ]]; then
    echo "The analysis checkout changed after submission." >&2
    return 1
  fi

  # Keep each numerical library on one thread when R starts several workers.
  export RENV_CONFIG_AUTOLOADER_ENABLED=FALSE
  export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1

  # --- 2) Prepare temporary storage and reserve the output path ---------------

  local scratch_parent="${SLURM_TMPDIR:-$ROADMAP_SCRATCH_ROOT}"
  if [[ -e "$output" || -L "$output" ]]; then
    echo "Choose a new output directory: $output" >&2
    return 1
  fi

  mkdir -p -- "$scratch_parent" "$(dirname "$output")"
  analysis_scratch=$(mktemp -d "$scratch_parent/roadmap.${SLURM_JOB_ID:-local}.XXXXXX")
  analysis_stage=""

  # Only one worker can create the lock directory for this destination.
  analysis_lock="$output.lock"
  if ! mkdir -- "$analysis_lock"; then
    rm -rf -- "$analysis_scratch"
    echo "Another job reserved this destination: $output" >&2
    return 1
  fi

  # The exit trap removes scratch, any unpublished results and the lock.
  # Stage beside the final destination so the move stays on one filesystem.
  trap 'rm -rf -- "$analysis_scratch"; if [[ -n "$analysis_stage" ]]; then rm -rf -- "$analysis_stage"; fi; rmdir -- "$analysis_lock"' EXIT
  analysis_stage=$(mktemp -d "$output.stage.XXXXXX")
  export TMPDIR="$analysis_scratch"

  # --- 3) Run R with the empty staging directory as its first argument --------

  printf 'Host: %s\nJob: %s\nRevision: %s\nOutput: %s\nScratch: %s\n' \
    "$(hostname)" "${SLURM_JOB_ID:-local}" "$ROADMAP_ANALYSIS_COMMIT" "$output" "$TMPDIR"

  Rscript --vanilla "$entry" "$analysis_stage" "$@"

  # --- 4) Check the destination again before publishing the results -----------

  if [[ -e "$output" || -L "$output" ]]; then
    echo "Output appeared during the run: $output" >&2
    return 1
  fi
  mv -T -- "$analysis_stage" "$output"

  # The directory now has its final name. Clear the staging path for EXIT.
  analysis_stage=""
}
