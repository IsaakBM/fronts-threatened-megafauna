# Script Inventory

This inventory lists the curated scripts retained from `gfw_roadmap`.

## Reusable functions in `R/`

| File | Role |
| --- | --- |
| `load_packages.R` | Central package loader and `renv`-friendly setup |
| `utils_helpers.R` | Shared helper utilities |
| `aggregate_gfw_by_cell_hpc.R` | GFW aggregation by cell and gear |
| `fsle_quartiles_global_hpc.R` | Global FSLE quartile persistence |
| `fsle_quartiles_provinces_hpc.R` | Province-relative FSLE quartile persistence |
| `front_hotspot_polygons.R` | Front hotspot polygon generation |
| `birdlife_gfw_fishing_effort.R` | BirdLife x GFW exposure rasters |
| `sdm_gfw_fishing_effort.R` | AquaX SDM x GFW exposure rasters |
| `longhurst_fsle_grid.R` | Longhurst-to-FSLE grid alignment |
| `earth_outline_robinson.R` | Robinson outline helper |

## Pipeline scripts in `scripts/analysis/`

| Step | File | Role |
| ---: | --- | --- |
| 1 | `01_aggregate_fishing_effort.R` | Aggregate GFW effort |
| 2 | `02_compute_fsle_persistence_global.R` | Global FSLE persistence |
| 3 | `03_build_front_hotspot_polygons.R` | Thermal and velocity hotspot polygons |
| 4 | `04_build_birdlife_fishing_overlap.R` | BirdLife exposure rasters |
| 5 | `05_build_aquax_fishing_overlap.R` | AquaX exposure rasters |
| 6 | `06_count_species_exposure.R` | Species count raster generation |
| 7 | `07_summarize_inside_outside_area.R` | Area statistics |
| 8 | `08_summarize_latitude_bands.R` | Latitude-band summary tables |
| 9 | `09_plot_main_figure.R` | Main paper figure |

## Cluster runners in `scripts/slurm/`

These SLURM launchers mirror the numbered analysis scripts and are kept under
`scripts/` so that all runnable entrypoints live in one place.

## Archived branch

| File | Role |
| --- | --- |
| `archive/bioregional_front_persistence/02b_compute_fsle_persistence_by_province.R` | Discarded bioregional / Longhurst-style FSLE trial |
| `archive/bioregional_front_persistence/02b_compute_fsle_persistence_by_province.slurm.sh` | Cluster runner for the archived trial |
