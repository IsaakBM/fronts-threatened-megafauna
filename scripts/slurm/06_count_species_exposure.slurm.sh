#!/usr/bin/env bash
#SBATCH --job-name=roadmap-06_count_species_exposure
#SBATCH --partition=grit_nodes
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=24G
#SBATCH --time=04:00:00

# ==============================================================================
#  Ocean Fronts Roadmap | Count species exposed to fishing on GRIT
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Read the species-overlap directory and the --pilot or --all selection.
#    Process the aligned fishing-effort layers in blocks of 32 raster rows.
#
#  Submit through
#    scripts/runners/run_06_count_species_exposure.sh
#    The runner supplies the output directory first and exports the checkout
#    revision and scratch root for scripts/slurm/analysis_job.sh.
#
#  Outputs
#    species_exposure.tif, species_exposure_qc.csv and species_manifest.csv.
#    The count raster supplies both Steps 07 and 09.
#    Each run also records input_files.csv and settings.txt.
# ==============================================================================

set -euo pipefail

# --- 1) Load the shared checkout, scratch and staging functions ---------------

source scripts/slurm/analysis_job.sh

# --- 2) Run the R stage and publish the completed directory -------------------

run_analysis_stage scripts/pipeline/06_count_species_exposure.R "$@"
