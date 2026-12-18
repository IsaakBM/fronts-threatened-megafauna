# Analysis outputs

## Full paper

The local manuscript assets come from GRIT run `fronts-analysis-106-f0cd107`.
The run used the verified pilot front and ocean masks, and the species maps
from the data-prep working batch.

| Product | Location |
| --- | --- |
| Main map | [Figure 1](figures/main/figure_1.png) |
| Regional results | [Area summary](tables/main/area_stats_inside_outside_by_lat_band.csv) and [inside-to-outside ratios](tables/main/inside_outside_exposure_ratio_summary.csv) |
| Species checks | [Exposure QC](tables/qc/species_exposure_qc.csv) |
| Gridded counts | [Exposure GeoTIFF](exposure/species_exposure.tif) |
| Run records | [Input inventories, settings, manifest, and checksums](provenance/fronts-analysis-106-f0cd107/) |

The ratio report was generated locally from the copied production area table.
From the repository root, verify the manuscript copies and front reference
files with:

```bash
shasum -a 256 -c outputs/provenance/fronts-analysis-106-f0cd107/SHA256SUMS
```

## Front products and boundaries

- [Velocity persistence rasters](fronts/velocity/persistence/) include the
  archived Q3 raster used to verify the velocity reconstruction.
- [Velocity polygons](fronts/velocity/polygons/) and [thermal polygons](fronts/thermal/polygons/)
  hold the verified reference masks used in stage 03.
- [Longhurst boundaries](boundaries/longhurst/) belong to the archived
  bioregional trial.

## Brief Report

The historical [figures](brief_report/figures/), [tables](brief_report/tables/),
and [exposure rasters](brief_report/exposure/) support baseline comparisons.
See the [baseline record](../docs/brief_report_baseline.md) for their revisions,
checksums, and historical calculation. New GRIT jobs write to separate shared
run directories. See the [GRIT run guide](../docs/roadmap-analysis-on-grit.md).
