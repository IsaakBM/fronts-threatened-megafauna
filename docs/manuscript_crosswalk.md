# Manuscript Crosswalk

## Manuscript title

*Ocean Fronts Concentrate Fishing Pressure on Threatened Megafauna*

## Repository linkage

### Methods

- Fishing effort aggregation:
  - `R/aggregate_gfw_by_cell_hpc.R`
  - `scripts/pipeline/01_aggregate_fishing_effort.R`
- Velocity-front persistence:
  - `R/fsle_quartiles_global_hpc.R`
  - `R/fsle_quartiles_provinces_hpc.R`
  - `scripts/pipeline/02_compute_fsle_persistence_global.R`
  - archived trial: `archive/bioregional_front_persistence/02b_compute_fsle_persistence_by_province.R`
- Thermal and velocity front hotspots:
  - `R/front_hotspot_polygons.R`
  - `scripts/pipeline/03_build_front_hotspot_polygons.R`
- Species-by-gear overlap:
  - `R/birdlife_gfw_fishing_effort.R`
  - `R/sdm_gfw_fishing_effort.R`
  - `scripts/pipeline/04_build_birdlife_fishing_overlap.R`
  - `scripts/pipeline/05_build_aquax_fishing_overlap.R`
  - `scripts/pipeline/06_count_species_exposure.R`
- Summary tables:
  - `scripts/pipeline/07_summarize_inside_outside_area.R`
  - `scripts/pipeline/08_summarize_latitude_bands.R`

### Main figure

- `scripts/pipeline/09_plot_main_figure.R`

### Final outputs target

- `outputs/figures/main/`
- `outputs/tables/main/`
