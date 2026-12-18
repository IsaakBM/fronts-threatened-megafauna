#!/usr/bin/env bash
#SBATCH --job-name=roadmap-07_summarize_inside_outside_area
#SBATCH --partition=grit_nodes
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=16G
#SBATCH --time=02:00:00

# ==============================================================================
# Ocean Fronts Roadmap | Summarize exposure by front zone and latitude band
#
# Purpose
#   Run the R stage on a GRIT compute node and publish completed outputs.
# ==============================================================================

set -euo pipefail

# --- 1) Load the shared worker runtime -------------------------------------------
source scripts/slurm/analysis_job.sh

# --- 2) Execute the R entry point ------------------------------------------------
run_analysis_stage scripts/pipeline/07_summarize_inside_outside_area.R "$@"
