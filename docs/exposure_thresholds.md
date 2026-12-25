# Exposure across species-count thresholds

Does the contrast inside and outside persistent fronts extend across
the exposure distribution? [Step 10](../scripts/pipeline/10_exposure_thresholds.R)
uses the corrected 106-species count raster and the same ocean and front
masks as Step 07. It leaves the Figure 1 classes unchanged.

The full run uses ≥22 species, giving 17.97% inside and 11.67% outside
combined fronts (ratio 1.539). To isolate the change in range rule, hold
the previous minimum of 24 fixed. The table below uses the same ocean
and front masks for both runs.

| AquaX range at ≥24 exposed species | Inside | Outside | Ratio |
| --- | ---: | ---: | ---: |
| All nonmissing scores (analysis checkout at `1237b03`) | 15.99% | 10.00% | 1.599 |
| Positive scores only | 14.99% | 7.94% | 1.888 |

## 1. Compare exact counts and cumulative areas

The [area calculations](../R/exposure_thresholds.R) sum ocean area and count
cells for each exposed-species count, front zone and hemispheric band.
They pool the component bands before calculating percentages. The ocean
area in each zone includes cells with zero exposed species.

| Table | One row represents | Counts for the recorded run |
| --- | --- | --- |
| `exposure_distribution.csv` | Exactly *k* exposed species | 0 through 43 |
| `exposure_thresholds.csv` | At least *k* exposed species | 1 through 43 |

Each table reports the union, velocity and thermal fronts for the globe,
three pooled latitude bands and six hemispheric bands. The primary
comparison uses `union` and `global`. Each row contains the qualifying areas
and cell counts on both sides, both ocean-area denominators, percentages,
their difference in percentage points, the inside-to-outside ratio and the
relative difference in percent. A zero outside percentage leaves the ratio
and relative difference blank. The areas show how much ocean supports a
ratio near the upper end of the distribution.

Threshold one recovers the area with any exposure. The Figure 1 upper
class starts strictly above the global 75th percentile among positive
ocean cells. The recorded cutoff is 21, so the row flagged
`figure_1_upper_class` starts at 22. Compare 21, 22 and 23 as adjacent
thresholds and report them in the context of the complete curve.
Successive thresholds include many of the same cells.

## 2. Check locally

Run from the analysis repository root with `terra`, `digest` and `sf`.

```sh
Rscript --vanilla tests/check_exposure_thresholds.R
```

The [synthetic test](../tests/check_exposure_thresholds.R) runs Steps 07 and
10 on a six-by-six grid in a temporary directory. It checks all global
frequencies and thresholds against direct cell sums. It also checks ties,
empty classes, coastal exclusions, undefined ratios and refusal of a
changed mask or occupied output directory. The synthetic values have
no interpretation as results for the paper.

## 3. Run with the original masks

The [handoff record](full_paper_data_handoff.md) identifies both required
rasters. The original `front_masks.tif` remains on GRIT. Step 10 verifies
the two raster checksums against the original inventory and reads the
saved [area](../outputs/tables/main/area_stats_inside_outside_by_lat_band.csv)
and [high-exposure](../outputs/tables/main/high_exposure_inside_outside_by_lat_band.csv)
tables from the checkout. It needs no individual species maps or new range
preparation.

For a direct R run with access to those files, supply a separate empty
output directory. This example creates a unique destination.

```sh
run_root=/home/sandbox-sparc/fronts-threatened-megafauna-data/runs
front_dir="$run_root/fronts-analysis-pilot-acfe337/fronts"
exposure_dir="$run_root/fronts-analysis-106-1237b03/exposure"
outdir=$(mktemp -d "$run_root/exposure-thresholds.XXXXXX")
Rscript --vanilla scripts/pipeline/10_exposure_thresholds.R \
  "$outdir" "$front_dir" "$exposure_dir"
```

Before writing the two tables, Step 10 checks cell counts, area denominators,
any-exposure areas, species-area totals and the Figure 1 upper class for
every region and front definition. The recorded global union ratio at 22
is 1.539009. This is the reference for the full run. The other thresholds
await the original masks. The script also writes `input_files.csv` and
`settings.txt` with input checksums, quartile breaks and software versions.

To inspect the three adjacent thresholds after a successful run, use the
output directory as `outdir` in R.

```r
thresholds <- read.csv(file.path(outdir, "exposure_thresholds.csv"))
subset(thresholds, front_definition == "union" & latitude_band == "global" &
         minimum_exposed_species %in% 21:23,
       select = c(minimum_exposed_species, inside_pct, outside_pct,
                  difference_pp, inside_to_outside_ratio))
```
