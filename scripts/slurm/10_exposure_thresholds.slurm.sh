#!/usr/bin/env bash
#SBATCH --job-name=roadmap-10_exposure_thresholds
#SBATCH --partition=grit_nodes
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=16G
#SBATCH --time=02:00:00

# ==============================================================================
#  Ocean Fronts Roadmap | Compare exposure across species counts on GRIT
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Summarize the area with exactly k exposed species and the area with
#    at least k exposed species for each front and latitude band.
#
#  Submit through
#    scripts/runners/run_10_exposure_thresholds.sh
#    The runner supplies the output directory first and exports the checkout
#    revision and scratch root for scripts/slurm/analysis_job.sh.
#
#  Outputs
#    exposure_distribution.csv and exposure_thresholds.csv.
#    Each run also records input_files.csv and settings.txt.
# ==============================================================================

set -euo pipefail

# --- 1) Load the shared checkout, scratch and staging functions ---------------

source scripts/slurm/analysis_job.sh

# --- 2) Run the R stage and publish the completed directory -------------------

run_analysis_stage scripts/pipeline/10_exposure_thresholds.R "$@"
