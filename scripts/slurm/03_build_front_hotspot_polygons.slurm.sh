#!/usr/bin/env bash
#SBATCH --job-name=roadmap-03_build_front_hotspot_polygons
#SBATCH --partition=grit_nodes
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=2
#SBATCH --mem=16G
#SBATCH --time=02:00:00

# ==============================================================================
#  Ocean Fronts Roadmap | Prepare front and ocean masks on GRIT
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Read velocity and thermal products followed by the land source and
#    optional --verify-archive. The check compares front membership by cell.
#
#  Submit through
#    scripts/runners/run_03_build_front_hotspot_polygons.sh
#    The runner supplies the output directory first and exports the checkout
#    revision and scratch root for scripts/slurm/analysis_job.sh.
#
#  Outputs
#    front_masks.tif, the three plotting geometries and front_mask_qc.csv.
#    Use this same mask directory for Steps 07 and 09.
#    Each run also records input_files.csv and settings.txt.
# ==============================================================================

set -euo pipefail

# --- 1) Load the shared checkout, scratch and staging functions ---------------

source scripts/slurm/analysis_job.sh

# --- 2) Run the R stage and publish the completed directory -------------------

run_analysis_stage scripts/pipeline/03_build_front_hotspot_polygons.R "$@"
