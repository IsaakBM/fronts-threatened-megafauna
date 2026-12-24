#!/usr/bin/env bash
#SBATCH --job-name=roadmap-02_compute_fsle_persistence_global
#SBATCH --partition=grit_nodes
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=10
#SBATCH --mem=128G
#SBATCH --time=24:00:00

# ==============================================================================
#  Ocean Fronts Roadmap | Rebuild velocity-front persistence on GRIT
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Read AVISO_DIR and the optional first and last months. Each R worker
#    processes one stack at a time using the CPUs available to the job.
#
#  Submit through
#    scripts/runners/run_02_compute_fsle_persistence_global.sh
#    The runner supplies the output directory first and exports the checkout
#    revision and scratch root for scripts/slurm/analysis_job.sh.
#
#  Outputs
#    Three percentage rasters and aviso_months.csv. Step 03 can use the
#    upper-quartile persistence raster to rebuild the velocity footprint.
#    Each run also records input_files.csv and settings.txt.
# ==============================================================================

set -euo pipefail

# --- 1) Load the shared checkout, scratch and staging functions ---------------

source scripts/slurm/analysis_job.sh

# --- 2) Run the R stage and publish the completed directory -------------------

run_analysis_stage scripts/pipeline/02_compute_fsle_persistence_global.R "$@"
