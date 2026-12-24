# Exposure by latitude and front type

High exposure covers **15.99% of ocean area inside persistent fronts and
10.00% outside** when either type of front is present. Giving the two zones
the same distribution of ocean area across latitude bands changes the ratio
from 1.60 to 1.59 or 1.67, depending on the grouping.

## 1. Does the latitude distribution account for the global contrast?

| Front definition | Observed inside | Observed outside | Observed ratio | Three bands | Six bands |
| --- | ---: | ---: | ---: | ---: | ---: |
| Either front (union) | 15.99% | 10.00% | 1.60 | 1.59 | 1.67 |
| Velocity | 23.20% | 9.70% | 2.39 | 2.16 | 2.22 |
| Thermal | 12.40% | 11.47% | 1.08 | 1.22 | 1.27 |

Each ratio divides the percentage inside by the percentage outside the
same front definition. High exposure means at least 24 exposed species,
the highest Figure 1 class (24–43). The global upper quartile of positive
ocean-cell counts was 23. The threshold stays fixed in every band.
All ocean area in the zone enters the denominator, including zero-exposure cells.

For direct standardization, each band receives a [weight](../outputs/tables/robustness/latitude_weights.csv)
equal to its share of global ocean area, calculated from the combined inside
and outside areas of the union. The three bands use the Step 07 boundaries
at 23.5° and 60° in both hemispheres. The six bands separate north and south.
Within each grouping, multiply the percentage in each band by its weight
and sum separately inside and outside. Divide the two weighted percentages.
This retains the polar bands even though their high-exposure ratios are undefined.

For the union, the three-band percentages are 16.73% inside and 10.53%
outside. The six-band percentages are 17.33% and 10.37%. The contrast
persists after accounting for these broad differences in latitude. The
comparison leaves geographic differences within bands, including ocean
basin and proximity to coasts, unresolved.

The [standardized table](../outputs/tables/robustness/latitude_standardization.csv)
also reports any exposure and the area-weighted mean number of exposed
species. For the union, the observed, three-band and six-band ratios are
0.84, 0.92 and 0.96 for any exposure and 0.95, 1.00 and 1.05 for the mean.
The larger difference occurs in the upper exposure class. The difference
column gives inside minus outside in percentage points for area percentages
and in species for mean counts. Relative change is `100 × (ratio − 1)`.

## 2. Where does the direction change?

| Latitude band | Union ratio | Velocity ratio | Thermal ratio |
| --- | ---: | ---: | ---: |
| Northern tropics | 1.50 | 1.53 | 1.37 |
| Southern tropics | 2.94 | 2.74 | 2.87 |
| Northern temperate | 0.81 | 1.40 | 0.51 |
| Southern temperate | 1.64 | 3.07 | 0.86 |
| Northern polar | Undefined | Undefined | Undefined |
| Southern polar | Undefined | Undefined | Undefined |

The [regional comparisons](../outputs/tables/robustness/regional_front_comparisons.csv)
show the largest union ratio in the southern tropics (29.72% inside and
10.11% outside). In northern temperate waters the direction reverses
(12.17% inside and 14.99% outside). In both polar bands the percentages
are zero on both sides. The global, pooled and hemispheric rows describe
overlapping parts of the same ocean and should be read separately.

## 3. How much area is shared?

The velocity and thermal comparisons each include shared cells, and each
has a different outside zone. The [partition](../outputs/tables/robustness/front_overlap_by_latitude.csv)
counts each ocean cell once per band.

| Zone | Ocean area (million km²) | High exposure within zone | Share of high-exposure area inside the union |
| --- | ---: | ---: | ---: |
| Velocity only | 34.70 | 22.58% | 49.74% |
| Thermal only | 46.82 | 8.03% | 23.85% |
| Both | 17.01 | 24.45% | 26.40% |
| Neither | 263.05 | 10.00% | Outside union |

For ocean area and high-exposure area separately, shared area equals
velocity plus thermal minus the union. Subtract each front from the union
to obtain the other front's exclusive area. The outside of the union
supplies the remaining area. In the northern tropics the integer cell
counts give zero shared cells. The residuals from subtracting the saved
areas are below one square metre. The script sets these empty areas to
zero and leaves the within-zone percentage undefined.

These comparisons describe the spatial distribution of aggregate exposure.
They cannot establish an effect of fronts, a response for each species or
an estimate of bycatch.

## 4. Reproduce the comparisons

The [local R script](../scripts/pipeline/compare_exposure_by_latitude.R)
uses `digest` to verify the three [input tables](../outputs/tables/robustness/input_files.csv)
against the recorded checksums for `fronts-analysis-106-f0cd107`. All results
derive from those tables. Rebuilding the underlying areas cell by cell
requires the original masks on GRIT.

From the analysis repository root, choose a new directory for each run.

```sh
Rscript --vanilla scripts/pipeline/compare_exposure_by_latitude.R outputs/tables/robustness-recheck
Rscript --vanilla tests/check_latitude_comparisons.R
```

The [independent check](../tests/check_latitude_comparisons.R) pools the six
hemispheric bands from their area totals, reconstructs all 27 comparisons
and combines the four exclusive zones to recover every recorded inside
and outside area and ocean-cell count. It writes to a temporary directory.
