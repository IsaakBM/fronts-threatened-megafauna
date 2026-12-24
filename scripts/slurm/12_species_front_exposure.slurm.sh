#!/usr/bin/env bash
#SBATCH --job-name=roadmap-12_species_front_exposure
#SBATCH --partition=grit_nodes
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=24G
#SBATCH --time=04:00:00

# ==============================================================================
#  Ocean Fronts Roadmap | Compare exposure within each species range on GRIT
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Measure the share of each species' mapped ocean range with positive
#    effort inside and outside fronts for Figure S5.
#
#  Submit through
#    scripts/runners/run_12_species_front_exposure.sh
#    The runner supplies the output directory first and exports the checkout
#    revision and scratch root for scripts/slurm/analysis_job.sh.
#
#  Outputs
#    species_front_exposure.csv and species_front_groups.csv.
#    Each run also records input_files.csv and settings.txt.
# ==============================================================================

set -euo pipefail

# --- 1) Load the shared checkout, scratch and staging functions ---------------

source scripts/slurm/analysis_job.sh

# --- 2) Run the R stage and publish the completed directory -------------------

run_analysis_stage scripts/pipeline/12_species_front_exposure.R "$@"
