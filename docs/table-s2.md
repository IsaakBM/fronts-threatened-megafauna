# Table S2. Fishing exposure inside and outside persistent fronts

[Print table](../outputs/tables/supplement/table_s2/table_s2.pdf) ·
[All comparisons](../outputs/tables/supplement/table_s2/table_s2.csv)

## Suggested caption

**Table S2. Fishing exposure inside and outside persistent ocean fronts
by latitude band and front definition.** For each of 106 threatened
marine megafauna species, exposure occurred where its mapped range
overlapped positive recorded fishing effort from its assigned gears
during 2016–2025. Page 1 reports the percentage of ocean area with
at least one exposed species, the area-weighted mean number of exposed
species per cell and the percentage of ocean area with at least 22
exposed species. Each measure includes all ocean area in the corresponding
zone, including cells with zero exposure. Page 2 gives the areas in km².

Combined fronts include cells with velocity fronts, thermal fronts or
both. Each definition has its own outside zone. Tropical, temperate and
polar bands are delimited by 23.5° and 60° in each hemisphere. The three
pooled bands and the six hemispheric bands cover the same ocean area.
Ratios divide the inside value by the outside value before rounding.
Dashes indicate undefined ratios where neither zone contained any
area with at least 22 exposed species.

## Reading the table

The global upper quartile was 21 species among ocean cells with positive
counts. Each cell contributed one count to that distribution. The highest
class in Figure 1 starts at 22 and uses the same threshold throughout
[Figure 2](figure-2.md) and Table S2. All cells in this class also
contribute to the area with at least one exposed species.

For combined fronts globally, 17.97% of ocean area inside fronts and
11.67% outside had at least 22 exposed species. The inside percentage
was 1.54 times the outside percentage. The outside zone covered more
ocean, so it contained more of this class in absolute terms
(30.71 million km² outside and 17.70 million km² inside).

The CSV uses `front_definition` and `latitude_band` to identify each
comparison. The combined definition is `union`.

- The [area totals](../outputs/tables/main/area_stats_inside_outside_by_lat_band.csv)
  supply the ocean area, area with any exposure and sum of cell area
  multiplied by exposed species count (`species_area_index`). Dividing
  this sum by ocean area gives the area-weighted mean. The only new
  ratio, `ocean_area_ratio`, divides total inside area by total outside area.
- The [Step 07 contrasts](../outputs/tables/main/inside_outside_exposure_ratio_summary.csv)
  and [regional comparisons](../outputs/tables/robustness/regional_front_comparisons.csv)
  supply the exposure measures and contrasts. Relative differences use
  the outside value as the reference. The percentage-point difference
  subtracts the outside percentage from the inside percentage.
- The [high-exposure table](../outputs/tables/main/high_exposure_inside_outside_by_lat_band.csv)
  records its own ocean-area denominators. These agree with the area
  totals to the nearest km². The CSV keeps both sets of values. The
  share of high-exposure area inside fronts uses the total high-exposure
  area across both zones as its denominator. In the three southern polar rows,
  this share, the high-exposure ratio and its relative difference are
  blank. Both zone percentages and their percentage-point difference
  are zero.

## Reproduce and verify

The [R script](../scripts/pipeline/prepare_table_s2.R) reads four saved
tables and requires R with `digest` and Cairo graphics support. The
[tests](../tests/check_table_s2.R) check the source values and use
Poppler's `pdfinfo` and `pdftotext` to read back both pages. The second
command creates an optional review copy in a new directory.

```sh
Rscript --vanilla tests/check_table_s2.R
Rscript --vanilla scripts/pipeline/prepare_table_s2.R outputs/tables/supplement/table_s2_review
```

The [input records](../outputs/tables/supplement/table_s2/input_files.csv)
identify the source tables and scripts by relative path and SHA-256.
The [settings](../outputs/tables/supplement/table_s2/settings.txt)
record the reference run, display conventions and R session.
