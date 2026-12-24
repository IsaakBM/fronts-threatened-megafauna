# Reproducibility notes

## 1. Check the manuscript files locally

The [output index](../outputs/README.md) lists the full-paper files and
the separate Brief Report references. From the repository root, verify
the saved files against the recorded SHA-256 checksums.

```bash
shasum -a 256 -c outputs/provenance/fronts-analysis-106-f0cd107/SHA256SUMS
```

The [run records](../outputs/provenance/fronts-analysis-106-f0cd107/)
describe the original GRIT run. The checkout also includes later results
calculated from those inputs.

| Product | Origin |
| --- | --- |
| Species counts and QC, area table and full-globe Figure 1 | GRIT run `fronts-analysis-106-f0cd107` using the saved pilot masks |
| Inside-to-outside ratios for any exposure and mean richness | Calculated locally from the copied area table, included in `7fec2a8` |
| High-exposure area summary | Calculated locally from the verified exposure raster and pilot masks, included in `3375ebe` |
| Cropped and simplified Figure 1 | Rendered locally with the same global breaks, included in `b3ebd3e` |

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

The first check returns `TRUE`. The global shares are 15.99% inside and
10.00% outside. Using the unrounded values gives a ratio of 1.598653 and
a relative difference of 59.87%. This checks the arithmetic. Rebuilding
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

The [exposure](../outputs/provenance/fronts-analysis-106-f0cd107/exposure/settings.txt),
[table](../outputs/provenance/fronts-analysis-106-f0cd107/tables/settings.txt)
and [figure](../outputs/provenance/fronts-analysis-106-f0cd107/figure/settings.txt)
records show R 4.6.1 on Ubuntu 24.04.4, `terra` 1.9-50 and `digest` 0.6.39.
The figure record also lists `sf` 1.1-3 and `ggplot2` 4.0.3. These versions
describe the recorded run. Each new stage saves its own settings and
input inventory. Step 02 records file sizes and daily-layer counts.
Steps 03, 06, 07 and 09 also record input hashes.

See the [Brief Report baseline](brief_report_baseline.md) for historical
revisions, products and calculation conventions.
