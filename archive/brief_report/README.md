# Brief Report code archive

This folder preserves superseded code and historical job wrappers. The current
R pipeline and GRIT launch commands are in the [GRIT run guide](../../docs/roadmap-analysis-on-grit.md).

| Archived step | Historical role | Current workflow |
| --- | --- | --- |
| [01](scripts/pipeline/01_aggregate_fishing_effort.R) | Aggregate the older GFW delivery by cell and gear | Data-prep supplies the prepared 2016–2025 effort inputs |
| [04](scripts/pipeline/04_build_birdlife_fishing_overlap.R) | Generate historical BirdLife fishing overlap rasters | Data-prep supplies the manifest and BirdLife species maps |
| [05](scripts/pipeline/05_build_aquax_fishing_overlap.R) | Generate historical AquaX fishing overlap rasters | Data-prep supplies the manifest and AquaX species maps |
| [08](scripts/pipeline/08_summarize_latitude_bands.R) | Compare the archived count raster against separate fronts | Active step 07 uses the shared masks for separate and combined comparisons |

`R/` holds the legacy helpers and `scripts/slurm/` holds the historical workers
for steps 01, 04, and 05. Files retain their original paths inside the code,
historical package assumptions, and site-specific settings. For a historical
rerun, inspect revision `7f510ab` in an isolated checkout with the matching
historical inputs. For the archived Brief Report values and provenance, use the
[baseline record](../../docs/brief_report_baseline.md).

The current checkout stores historical manuscript results under
[`outputs/brief_report/`](../../outputs/brief_report/). The archived scripts
refer to paths from the historical checkout. The current manuscript paths
under `outputs/figures/main/` and `outputs/tables/main/` hold full-paper results.
