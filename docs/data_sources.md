# Data Sources and Access Notes

## Key external inputs not redistributed here

| Data class | Example from working repo | Status in this repo | Reason |
| --- | --- | --- | --- |
| GFW raw fishing effort | `data/gfw_data_by_flag_and_gear_v20250820.parquet` | Excluded | Too large (~9.3G) |
| IUCN marine product | `data/iucn_marine_clean_v02.rds` | Excluded | Too large (~7.3G) |
| FSLE source rasters | `data/fronts_dynamical/dt_global_allsat_madt_fsle_2019-04.tif` | Excluded | Too large (~2.5G) |
| Thermal front climatology | Peter Miller netCDFs under `data/fronts_thermal/` | Excluded | Not redistributable |
| AquaX SDM source payloads | `data/aquax_sdms/*.Rdata` | Excluded | Large and externally managed |

## Thermal front climatology

Thermal front climatology source files are not redistributed through this
repository. Access requires permission from:

Peter Miller <PIM@pml.ac.uk>

## Recommended manifest fields for future archival

For each external dataset, record:

- logical dataset name
- original filename
- owner / provider
- contact
- license or restriction
- local storage location used during analysis
- checksum
- script(s) that require it
- regeneration notes


## Verified front inputs and historical reference products

The velocity and thermal polygons are active analysis inputs. The Q3 raster
provides the archived velocity-polygon reconstruction input. The remaining
products below support historical comparisons. The
[full-paper handoff](full_paper_data_handoff.md) identifies the active species data.

- `outputs/brief_report/figures/species_threat_fronts_AquaXBirdlife_insideOutside_dualPoly_v01a_simplified_FINAL.png`
- `outputs/brief_report/figures/species_threat_fronts_AquaXBirdlife_insideOutside_dualPoly_v01a_simplified_FINAL_cropped.png`
- `outputs/brief_report/tables/area_stats_inside_outside_by_lat_band.csv`
- `outputs/brief_report/tables/fronts_analysis_tables.xlsx`
- `outputs/fronts/velocity/polygons/fsle_quartiles_1994_2022_Q3_pct_cut50.rds`
- `outputs/fronts/thermal/polygons/thermal_front_persistence_q75_data_median39.rds`
- `outputs/fronts/velocity/persistence/fsle_quartiles_1994_2022_Q1_pct.tif`
- `outputs/fronts/velocity/persistence/fsle_quartiles_1994_2022_Q2_pct.tif`
- `outputs/fronts/velocity/persistence/fsle_quartiles_1994_2022_Q3_pct.tif`
- `outputs/brief_report/exposure/count_per_pixel_birdlife_plus_sdms.tif`
- `outputs/brief_report/exposure/combined_masked_sum_spsN.rds`
- `outputs/boundaries/longhurst/longhurst_prov_lookup.csv`
- `outputs/boundaries/longhurst/longhurst_prov_id_fslegrid.tif`
- `data/raw/metadata/meta_species.csv`
- `data/raw/metadata/seabird_gfw_roadmap.csv`

## Requesting excluded data

For omitted non-thermal source data, large intermediates, or additional working products not distributed in this compendium, contact:

Isaac Brito Morales <ibrito@conservation.org>

For thermal front climatology source data, contact:

Peter Miller <PIM@pml.ac.uk>
