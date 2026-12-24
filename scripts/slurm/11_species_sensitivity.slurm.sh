#!/usr/bin/env bash
#SBATCH --job-name=roadmap-11_species_sensitivity
#SBATCH --partition=grit_nodes
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=24G
#SBATCH --time=04:00:00

# ==============================================================================
#  Ocean Fronts Roadmap | Compare exposure across species groups and omissions on GRIT
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Omit one species at a time and compare each taxonomic group and
#    range source with its complement on the original ocean grid.
#
#  Submit through
#    scripts/runners/run_11_species_sensitivity.sh
#    The runner supplies the output directory first and exports the checkout
#    revision and scratch root for scripts/slurm/analysis_job.sh.
#
#  Outputs
#    full_cohort.csv, species_leave_one_out.csv and group_sensitivity.csv.
#    Each run also records input_files.csv and settings.txt.
# ==============================================================================

set -euo pipefail

# --- 1) Load the shared checkout, scratch and staging functions ---------------

source scripts/slurm/analysis_job.sh

# --- 2) Run the R stage and publish the completed directory -------------------

run_analysis_stage scripts/pipeline/11_species_sensitivity.R "$@"
