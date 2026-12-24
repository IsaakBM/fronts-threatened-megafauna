#!/usr/bin/env bash
#SBATCH --job-name=roadmap-13_table_s3_sensitivity
#SBATCH --partition=grit_nodes
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=2G
#SBATCH --time=00:15:00

# ==============================================================================
#  Ocean Fronts Roadmap | Compare geographic and threshold sensitivity on GRIT
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Omit each hemispheric latitude band in turn and calculate a global
#    area-weighted upper quartile for Table S3.
#
#  Submit through
#    scripts/runners/run_13_table_s3_sensitivity.sh
#    The runner supplies the output directory first and exports the checkout
#    revision and scratch root for scripts/slurm/analysis_job.sh.
#
#  Outputs
#    leave_one_region_out.csv and, with Step 10, area_weighted_threshold.csv.
#    Each run also records input_files.csv and settings.txt.
# ==============================================================================

set -euo pipefail

# --- 1) Load the shared checkout, scratch and staging functions ---------------

source scripts/slurm/analysis_job.sh

# --- 2) Run the R stage and publish the completed directory -------------------

run_analysis_stage scripts/pipeline/13_table_s3_sensitivity.R "$@"
