#!/usr/bin/env bash
#SBATCH --job-name=roadmap-02_compute_fsle_persistence_global
#SBATCH --partition=grit_nodes
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=10
#SBATCH --mem=128G
#SBATCH --time=24:00:00

# ==============================================================================
# Ocean Fronts Roadmap | Compute global velocity-front persistence
#
# Purpose
#   Run the R stage on a GRIT compute node and publish completed outputs.
# ==============================================================================

set -euo pipefail

# --- 1) Load the shared worker runtime -------------------------------------------
source scripts/slurm/analysis_job.sh

# --- 2) Execute the R entry point ------------------------------------------------
run_analysis_stage scripts/pipeline/02_compute_fsle_persistence_global.R "$@"
