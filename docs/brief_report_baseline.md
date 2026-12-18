# Brief Report baseline

This baseline preserves the April draft figure and historical table lineage for comparison with the full paper. The exact PNAS submission upload for manuscript 2026-19804 remains unverified.
The [Brief Report code archive](../archive/brief_report/README.md) describes the
superseded scripts and the historical checkout for reruns. The main table used
the historical full-grid area denominator. The active full-paper summaries use
ocean-only area.

| Reference | Git revision |
| --- | --- |
| Curated `fronts-threatened-megafauna` starting point | `768ac533e91ed0155f65b58673d039bebd4aa347` |
| `gfw_roadmap` commit carrying the exact April draft figure | `232b2a30c94341764b302e51a31bb7d3e8df199a` |
| `gfw_roadmap` audited head | `13e63c19b817134c76e53b0c725b18f4ff59025a` |

| Product | Location | SHA-256 |
| --- | --- | --- |
| April draft Figure 1 | Legacy `outputs/figures/final/species_threat_fronts_AquaXBirdlife_insideOutside_dualPoly_v01a_simplified.png` | `6c630b08e617184521f5e8ecb54bfedb75b3f524046912a53a219d37b58b8ed9` |
| April results workbook | `outputs/brief_report/tables/fronts_analysis_tables.xlsx` | `c914486bc3b9c2259d4617076d2839bf07469225388fc6bd01bdf5430af77053` |
| Latitude-band table | `outputs/brief_report/tables/area_stats_inside_outside_by_lat_band.csv` | `be08c82fe9842b56212d679829784a4c0511f446f10cd771d1073b2011555977` |
| Exposure count | `outputs/brief_report/exposure/count_per_pixel_birdlife_plus_sdms.tif` | `94d8bfde4e40dbaa9454c030e5cae28cacb196dacbb3a7362352f59962365c5b` |
| Velocity-front mask | `outputs/fronts/velocity/polygons/fsle_quartiles_1994_2022_Q3_pct_cut50.rds` | `58420350fd812276c40f756906bbcfbed3f5382cdfebe1bea3b757c6997e7d4d` |
| Thermal-front mask | `outputs/fronts/thermal/polygons/thermal_front_persistence_q75_data_median39.rds` | `52788b93d452b2a0188085a5bc65dd9061fd8a1824540f2118ff4bddcbf31ef0` |

Historical GRIT inputs include `/home/sandbox-sparc/gfw_data/gfw_data_by_flag_and_gear_v20250820.parquet`, AquaX files in `/home/sandbox-sparc/z_SDMs_roadmap/SDM`, BirdLife 2025 files in `/home/sandbox-sparc/z_BirdLife_roadmap`, and the velocity-front stacks in `/home/sandbox-sparc/AVISO_monthly_rs`. The historical per-gear and exposure products are under `/home/sandbox-sparc/gfw_roadmap`. The exact April figure also remains in that checkout.
