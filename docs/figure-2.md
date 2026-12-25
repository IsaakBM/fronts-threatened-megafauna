# Figure 2. Fishing exposure across the full range of species counts

[Vector PDF](../outputs/figures/main/figure_2/figure_2.pdf) ·
[300 dpi PNG](../outputs/figures/main/figure_2/figure_2.png) ·
[Plotted values](../outputs/figures/main/figure_2/figure_2_data.csv)

## Suggested caption

**Fig. 2. A smaller share of ocean area inside persistent fronts had
any exposed species, but a larger share had many exposed species.**
(*A*) For each minimum count from 1 to 43, points show the percentage of
ocean area with at least that many exposed species inside combined fronts
(filled orange circles, solid line) and outside (open circles, dashed line).
Grey segments connect the two percentages at each minimum. The inside
percentage was lower for minima of 1–17 and higher for 18–42. Only two
cells reached 43 species, both outside fronts.

The dotted line marks the start of the highest class in Fig. 1 (≥22
exposed species), used for the comparisons in B and C. (*B*) Percentage
of ocean area in this class globally and in six latitude bands bounded
by the equator, 23.5° and 60° in each hemisphere. (*C*) Global percentages
for combined, velocity and thermal fronts. Ratios divide the inside
percentage by the outside percentage. The southern polar band had zero
qualifying area in both zones, so its ratio is undefined (dash).

Combined fronts include cells with either or both front types. Each of
the 106 species counted as exposed where its mapped range overlapped
positive recorded fishing effort from its assigned gears during 2016–2025.
Percentages use all ocean area in each zone, including cells with zero
exposed species.

## Reading the source data

The [script](../scripts/pipeline/plot_figure_2.R) selects existing
percentages and ratios from the following tables.

- **A** uses the 43 global combined-front rows of the [cumulative
  thresholds](../outputs/tables/sensitivity/fronts-sensitivity-1237b03/thresholds/exposure_thresholds.csv).
  Lines join successive integer thresholds. Each cell contributes to
  every threshold up to its species count. The comparisons are therefore
  cumulative and dependent. The change in ordering between 17 and 18
  describes the observed curves and does not establish a biological
  breakpoint.
- **B and C** use the [regional comparisons](../outputs/tables/robustness/regional_front_comparisons.csv).
  The [Step 07 table](../outputs/tables/main/high_exposure_inside_outside_by_lat_band.csv)
  supplies the reference values for the upper class. The combined global
  result appears once per panel. The minimum of 22 is the first integer
  above the global 75th percentile of positive counts (21). The velocity
  and thermal comparisons share some cells and use different outside zones.
  [Table S3](table-s3.md) reports the adjacent thresholds and the
  area-weighted percentile check.
- The 53-row CSV retains the source values before display rounding.
  Panel A includes the ratios for reference. At high thresholds, even a
  small change in area can produce a large ratio when the outside
  percentage approaches zero. Interpret the two area percentages together.
  For individual species' range percentages, see the [Figure S5 analysis](supplement-analyses.md).

## Reproduce and check

From the analysis checkout, use R with `digest`, `ggplot2` (3.5 or
later) and Cairo support. The [input inventory](../outputs/figures/main/figure_2/input_files.csv)
records the table and script hashes. The [settings](../outputs/figures/main/figure_2/settings.txt)
include the graphics dimensions and R session. No GRIT job or raster
inputs are required.

```sh
Rscript --vanilla tests/check_figure_2.R
Rscript --vanilla scripts/pipeline/plot_figure_2.R outputs/figures/main/figure_2_review
```

The test rerenders the figure in temporary storage. The second command
creates an optional review copy in a new directory. Choose an unused name
for each render.
