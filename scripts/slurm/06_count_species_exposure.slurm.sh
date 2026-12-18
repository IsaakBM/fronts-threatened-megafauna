#!/usr/bin/env bash
#SBATCH --job-name=roadmap-06_count_species_exposure
#SBATCH --partition=grit_nodes
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=24G
#SBATCH --time=04:00:00

# ==============================================================================
# Ocean Fronts Roadmap | Count exposed species from the fishing-effort manifest
#
# Purpose
#   Run the R stage on a GRIT compute node and publish completed outputs.
# ==============================================================================

set -euo pipefail

# --- 1) Load the shared worker runtime -------------------------------------------
source scripts/slurm/analysis_job.sh

# --- 2) Execute the R entry point ------------------------------------------------
run_analysis_stage scripts/pipeline/06_count_species_exposure.R "$@"
