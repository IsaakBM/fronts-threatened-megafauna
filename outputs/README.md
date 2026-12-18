# Tracked reference inputs and historical outputs

| Location | Role |
| --- | --- |
| [Velocity polygons](fsle_front_polygons/) and [thermal polygons](thermal_front_polygons/) | Verified inputs used by the active front-preparation stage |
| [Global FSLE quartile rasters](fsle_quartiles_global/) | Archived persistence products. Q3 supports reconstruction of the verified velocity mask. |
| [Main figures](figures/main/) and [main tables](tables/main/) | Brief Report comparison assets |
| [Historical count raster](count_per_pixel_birdlife_plus_sdms.tif) and [combined count RDS](combined_masked_sum_spsN.rds) | Historical exposure derivatives |
| [Boundaries](boundaries/) | Historical Longhurst trial inputs |

The [Brief Report baseline](../docs/brief_report_baseline.md) lists the archived
reference checksums. The current workflow writes new run directories under
shared GRIT storage. See the [GRIT run guide](../docs/roadmap-analysis-on-grit.md)
for the locations and dry-run commands.
