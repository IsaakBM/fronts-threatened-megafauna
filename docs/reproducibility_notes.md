# Reproducibility notes

## 1. Check the manuscript files locally

The [output index](../outputs/README.md) lists the full-paper files and
the separate Brief Report references. From the repository root, verify
the saved files against the recorded SHA-256 checksums.

```bash
shasum -a 256 -c outputs/provenance/fronts-analysis-106-1237b03/SHA256SUMS
```

The [run records](../outputs/provenance/fronts-analysis-106-1237b03/)
document the corrected GRIT run. The analysis used revision `1237b03`
and data-prep revision `1024f78`. It reused the saved front and ocean
masks. Only the AquaX range rule changed.

| Product | GRIT job |
| --- | --- |
| Species maps, full native review and atlas | 1370600, 1370601, 1370602 |
| Exposure counts, QC and area summaries | 1370603, 1370604 |
| Figure 1 and both variants | 1370605, 1370618 |
| Species inputs and latitude comparisons | 1370606, 1370607 |
| Sensitivity analyses | 1370608–1370611 |
| Range comparison and publication exports | 1370612, 1370613 |

## 2. Check the area comparisons from the tables

The following R commands use the saved data without writing any files.
The first comparison uses the same function as Step 07. The second
uses the four areas in the global union row of the high-exposure table.

```r
source("R/roadmap_analysis.R")

area <- read.csv("outputs/tables/main/area_stats_inside_outside_by_lat_band.csv")
ratios <- read.csv("outputs/tables/main/inside_outside_exposure_ratio_summary.csv")
all.equal(roadmap_exposure_ratios(area), ratios, tolerance = 1e-10)

high <- read.csv("outputs/tables/main/high_exposure_inside_outside_by_lat_band.csv")
global <- subset(high, front_definition == "union" & latitude_band == "global")

inside <- global$inside_high_exposure_area_km2 / global$inside_ocean_area_km2
outside <- global$outside_high_exposure_area_km2 / global$outside_ocean_area_km2

c(inside_pct = 100 * inside, outside_pct = 100 * outside,
  ratio = inside / outside, relative_difference_pct = 100 * (inside / outside - 1))
```

The first check returns `TRUE`. The global shares are 17.97% inside and
11.67% outside. Using the unrounded values gives a ratio of 1.539009 and
a relative difference of 53.90%. This checks the arithmetic. Rebuilding
the high-exposure areas from individual cells requires the ocean and
front masks.

## 3. Rebuild the spatial products

Use the [GRIT guide](roadmap-analysis-on-grit.md) and the [data handoff](full_paper_data_handoff.md)
to match input paths and hashes. Step 06 requires all 106 species maps
for the full analysis. The saved count raster can be reused directly
with the prepared Step 03 outputs for Steps 07 and 09. Step 09 also
reads the saved land and front geometries.

The [reference polygons](data_sources.md) support a new Step 03 build.
Check the ocean mask separately when using a different Natural Earth
version. The archive comparison covers the two front layers. Rebuilding
FSLE from daily layers or the thermal polygon from the original NetCDF
requires the corresponding upstream data.

## 4. Identify the software environment

The [exposure](../outputs/provenance/fronts-analysis-106-1237b03/exposure/settings.txt),
[table](../outputs/provenance/fronts-analysis-106-1237b03/tables/settings.txt)
and [figure](../outputs/provenance/fronts-analysis-106-1237b03/figure/settings.txt)
records show R 4.6.2, `terra` 1.9-67 and `digest` 0.6.39.
The figure record also lists `sf` 1.1-4 and `ggplot2` 4.0.5. These versions
describe the recorded run. Each new stage saves its own settings and
input inventory. Step 02 records file sizes and daily-layer counts.
Steps 03, 06, 07 and 09 also record input hashes.

See the [Brief Report baseline](brief_report_baseline.md) for historical
revisions, products and calculation conventions.
