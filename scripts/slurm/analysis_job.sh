#!/usr/bin/env bash
# ==============================================================================
# Ocean Fronts Roadmap | Shared runtime and output staging for Slurm workers
# ==============================================================================

# --- 1) Verify the checkout and configure threads -------------------------------
run_analysis_stage() {
  local entry="$1" output="$2"
  shift 2
  : "${ROADMAP_ANALYSIS_COMMIT:?Submit through the corresponding runner}"
  : "${ROADMAP_SCRATCH_ROOT:?Submit through the corresponding runner}"
  if [[ "$(git rev-parse HEAD)" != "$ROADMAP_ANALYSIS_COMMIT" ||
        -n "$(git --no-optional-locks status --porcelain)" ]]; then
    echo "The analysis checkout changed after submission." >&2
    return 1
  fi

  export RENV_CONFIG_AUTOLOADER_ENABLED=FALSE
  export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1

  # --- 2) Reserve a job scratch directory and an output destination --------------
  local scratch_parent="${SLURM_TMPDIR:-$ROADMAP_SCRATCH_ROOT}"
  if [[ -e "$output" || -L "$output" ]]; then
    echo "Choose a new output directory: $output" >&2
    return 1
  fi
  mkdir -p -- "$scratch_parent" "$(dirname "$output")"
  analysis_scratch=$(mktemp -d "$scratch_parent/roadmap.${SLURM_JOB_ID:-local}.XXXXXX")
  analysis_stage=""
  analysis_lock="$output.lock"
  if ! mkdir -- "$analysis_lock"; then
    rm -rf -- "$analysis_scratch"
    echo "Another job reserved this destination: $output" >&2
    return 1
  fi
  trap 'rm -rf -- "$analysis_scratch"; if [[ -n "$analysis_stage" ]]; then rm -rf -- "$analysis_stage"; fi; rmdir -- "$analysis_lock"' EXIT
  analysis_stage=$(mktemp -d "$output.stage.XXXXXX")
  export TMPDIR="$analysis_scratch"

  # --- 3) Run in R and expose only complete stage outputs ------------------------
  printf 'Host: %s\nJob: %s\nRevision: %s\nOutput: %s\nScratch: %s\n' \
    "$(hostname)" "${SLURM_JOB_ID:-local}" "$ROADMAP_ANALYSIS_COMMIT" "$output" "$TMPDIR"
  Rscript --vanilla "$entry" "$analysis_stage" "$@"
  if [[ -e "$output" || -L "$output" ]]; then
    echo "Output appeared during the run: $output" >&2
    return 1
  fi
  mv -T -- "$analysis_stage" "$output"
  analysis_stage=""
}
