# Script inventory

## Active analysis

| Step | R entry point | GRIT runner | Product |
| --- | --- | --- | --- |
| 02 | [FSLE persistence](../scripts/pipeline/02_compute_fsle_persistence_global.R) | [Dry-run launcher](../scripts/runners/run_02_compute_fsle_persistence_global.sh) | Optional raw AVISO rebuild and daily-layer inventory |
| 03 | [Front masks](../scripts/pipeline/03_build_front_hotspot_polygons.R) | [Dry-run launcher](../scripts/runners/run_03_build_front_hotspot_polygons.sh) | Aligned velocity, thermal, union, and ocean masks |
| 06 | [Species exposure](../scripts/pipeline/06_count_species_exposure.R) | [Dry-run launcher](../scripts/runners/run_06_count_species_exposure.sh) | Exposure count raster and species-level QA |
| 07 | [Area summaries](../scripts/pipeline/07_summarize_inside_outside_area.R) | [Dry-run launcher](../scripts/runners/run_07_summarize_inside_outside_area.sh) | Combined and individual front comparisons by latitude band |
| 09 | [Figure 1](../scripts/pipeline/09_plot_main_figure.R) | [Dry-run launcher](../scripts/runners/run_09_plot_main_figure.sh) | Robinson-projected map of exposed species |

The [Slurm workers](../scripts/slurm/) match the five entry points by filename.
The [submission helper](../scripts/runners/analysis_job.sh) formats and previews
the command. The [worker helper](../scripts/slurm/analysis_job.sh) manages scratch
and publishes the completed stage output.

## Active R functions

- [Shared arguments, grids, and run records](../R/roadmap_analysis.R)
- [Global FSLE quartile persistence](../R/fsle_quartiles_global_hpc.R)
- [Front polygon preparation](../R/front_hotspot_polygons.R)

## Archived code

Steps 01, 04, 05, and 08 and their legacy helpers are in the
[Brief Report archive](../archive/brief_report/README.md). The
[bioregional archive](../archive/bioregional_front_persistence/README.md) holds
the separate Longhurst trial.
