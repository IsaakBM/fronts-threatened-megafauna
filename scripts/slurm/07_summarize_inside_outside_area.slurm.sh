#!/usr/bin/env bash
#SBATCH --job-name=roadmap-07_summarize_inside_outside_area
#SBATCH --partition=grit_nodes
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=16G
#SBATCH --time=02:00:00

# ==============================================================================
#  Ocean Fronts Roadmap | Summarize exposure by front and latitude on GRIT
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Read the Step 03 masks and the Step 06 exposure raster. Each front
#    definition uses the same ocean domain and global richness cutoff.
#
#  Submit through
#    scripts/runners/run_07_summarize_inside_outside_area.sh
#    The runner supplies the output directory first and exports the checkout
#    revision and scratch root for scripts/slurm/analysis_job.sh.
#
#  Outputs
#    Three CSVs with zone totals, inside-to-outside comparisons and the
#    prevalence of the highest Figure 1 richness class.
#    Each run also records input_files.csv and settings.txt.
# ==============================================================================

set -euo pipefail

# --- 1) Load the shared checkout, scratch and staging functions ---------------

source scripts/slurm/analysis_job.sh

# --- 2) Run the R stage and publish the completed directory -------------------

run_analysis_stage scripts/pipeline/07_summarize_inside_outside_area.R "$@"
