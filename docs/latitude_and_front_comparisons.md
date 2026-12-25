# Exposure by latitude and front type

High exposure covers **17.97% of ocean area inside persistent fronts and
11.67% outside** when either type of front is present. Giving the two zones
the same distribution of ocean area across latitude bands changes the ratio
from 1.54 to 1.56 or 1.68, depending on the grouping.

## 1. Does the latitude distribution account for the global contrast?

| Front definition | Observed inside | Observed outside | Observed ratio | Three bands | Six bands |
| --- | ---: | ---: | ---: | ---: | ---: |
| Either front (union) | 17.97% | 11.67% | 1.54 | 1.56 | 1.68 |
| Velocity | 25.61% | 11.35% | 2.26 | 2.09 | 2.18 |
| Thermal | 14.12% | 13.23% | 1.07 | 1.23 | 1.32 |

Each ratio divides the percentage inside by the percentage outside the
same front definition. High exposure means at least 22 exposed species,
the highest Figure 1 class (22–43). The global upper quartile of positive
ocean-cell counts was 21. The threshold stays fixed in every band.
All ocean area in the zone enters the denominator, including zero-exposure cells.

For direct standardization, each band receives a [weight](../outputs/tables/robustness/latitude_weights.csv)
equal to its share of global ocean area, calculated from the combined inside
and outside areas of the union. The three bands use the Step 07 boundaries
at 23.5° and 60° in both hemispheres. The six bands separate north and south.
Within each grouping, multiply the percentage in each band by its weight
and sum separately inside and outside. Divide the two weighted percentages.
This retains the polar bands even though the southern polar ratio is undefined.

For the union, the three-band percentages are 19.22% inside and 12.33%
outside. The six-band percentages are 20.35% and 12.11%. The contrast
persists after accounting for these broad differences in latitude. The
comparison leaves geographic differences within bands, including ocean
basin and proximity to coasts, unresolved.

The [standardized table](../outputs/tables/robustness/latitude_standardization.csv)
also reports any exposure and the area-weighted mean number of exposed
species. For the union, the observed, three-band and six-band ratios are
0.84, 0.92 and 0.96 for any exposure and 0.96, 1.01 and 1.06 for the mean.
The larger difference occurs in the upper exposure class. The difference
column gives inside minus outside in percentage points for area percentages
and in species for mean counts. Relative change is `100 × (ratio − 1)`.

## 2. Where does the direction change?

| Latitude band | Union ratio | Velocity ratio | Thermal ratio |
| --- | ---: | ---: | ---: |
| Northern tropics | 1.39 | 1.48 | 1.20 |
| Southern tropics | 3.31 | 2.99 | 3.27 |
| Northern temperate | 0.83 | 1.42 | 0.52 |
| Southern temperate | 1.55 | 2.79 | 0.88 |
| Northern polar | 1.57 | 1.25 | 3.40 |
| Southern polar | Undefined | Undefined | Undefined |

The [regional comparisons](../outputs/tables/robustness/regional_front_comparisons.csv)
show the largest union ratio in the southern tropics (38.01% inside and
11.50% outside). In northern temperate waters the direction reverses
(15.15% inside and 18.33% outside). Only the southern polar band has zero
on both sides. The global, pooled and hemispheric rows describe
overlapping parts of the same ocean and should be read separately.

## 3. How much area is shared?

The velocity and thermal comparisons each include shared cells, and each
has a different outside zone. The [partition](../outputs/tables/robustness/front_overlap_by_latitude.csv)
counts each ocean cell once per band.

| Zone | Ocean area (million km²) | High exposure within zone | Share of high-exposure area inside the union |
| --- | ---: | ---: | ---: |
| Velocity only | 34.70 | 25.03% | 49.07% |
| Thermal only | 46.82 | 9.52% | 25.18% |
| Both | 17.01 | 26.79% | 25.75% |
| Neither | 263.05 | 11.67% | Outside union |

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
against the recorded checksums for `fronts-analysis-106-1237b03`. All results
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
