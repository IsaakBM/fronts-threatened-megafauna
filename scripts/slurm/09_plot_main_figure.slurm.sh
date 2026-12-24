#!/usr/bin/env bash
#SBATCH --job-name=roadmap-09_plot_main_figure
#SBATCH --partition=grit_nodes
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=24G
#SBATCH --time=02:00:00

# ==============================================================================
#  Ocean Fronts Roadmap | Render Figure 1 on GRIT
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Read the front directory, exposure directory and optional view flag.
#    R uses the Cairo PNG device on the compute node.
#
#  Submit through
#    scripts/runners/run_09_plot_main_figure.sh
#    The runner supplies the output directory first and exports the checkout
#    revision and scratch root for scripts/slurm/analysis_job.sh.
#
#  Outputs
#    One Figure 1 PNG. The default is the full globe. The two alternatives
#    use the suffixes _cropped and _simplified.
#    Each run also records input_files.csv and settings.txt.
# ==============================================================================

set -euo pipefail

# --- 1) Load the shared checkout, scratch and staging functions ---------------

source scripts/slurm/analysis_job.sh

# --- 2) Run the R stage and publish the completed directory -------------------

run_analysis_stage scripts/pipeline/09_plot_main_figure.R "$@"
