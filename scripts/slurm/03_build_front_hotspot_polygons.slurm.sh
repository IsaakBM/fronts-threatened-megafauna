#!/usr/bin/env bash
#SBATCH --job-name=roadmap-03_build_front_hotspot_polygons
#SBATCH --partition=grit_nodes
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=2
#SBATCH --mem=16G
#SBATCH --time=02:00:00

# ==============================================================================
# Ocean Fronts Roadmap | Prepare aligned front and ocean masks
#
# Purpose
#   Run the R stage on a GRIT compute node and publish completed outputs.
# ==============================================================================

set -euo pipefail

# --- 1) Load the shared worker runtime -------------------------------------------
source scripts/slurm/analysis_job.sh

# --- 2) Execute the R entry point ------------------------------------------------
run_analysis_stage scripts/pipeline/03_build_front_hotspot_polygons.R "$@"
