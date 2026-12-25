# Figure S4. Sensitivity of the high-exposure ratio to species and regions

[Vector PDF](../outputs/figures/supplement/figure_s4/figure_s4.pdf) ·
[300 dpi PNG](../outputs/figures/supplement/figure_s4/figure_s4.png) ·
[Plotted values](../outputs/figures/supplement/figure_s4/figure_s4_data.csv) ·
[Table S3 group comparisons](../outputs/tables/supplement/table_s3_groups.csv)

## Suggested caption

**Fig. S4. Sensitivity of the high-exposure ratio to species composition
and geographic coverage.** Ratios divide the percentage of ocean area
with high exposure inside combined persistent fronts by the percentage
outside both front types. Both denominators include cells with zero
exposed species. Dashed lines mark the ratio for all 106 species
globally (1.60). Teal indicates the fixed minimum of 24 exposed
species. Purple indicates the first integer above the global 75th
percentile of positive cell counts for the retained species.

(*A*) Ratios after omitting one species at a time, ranked separately
for each rule. The 106 ratios ranged from 1.576 to 1.904 at the fixed
minimum and from 1.371 to 1.622 at the cohort minimum of 23 or 24.
Labels identify the omitted species at each extreme. (*B*) Each
taxonomic group omitted in turn at the fixed minimum. The dash marks
an undefined ratio. Without sharks and rays, no cell reached 24
exposed species. (*C*) Each taxonomic group analysed alone at its
own minimum, shown in the threshold column. In B and C, ratio axes
are logarithmic and the solid line at one indicates equal percentages.
(*D*) Each latitude band omitted in turn at the fixed minimum. The
percentages use all ocean area in the five remaining bands on each
side of the fronts. Table S3 reports both rules for all species
selections and the maximum count for each.

## Reading the comparisons

- **Single species.** With the fixed threshold, the ratio ranged from
  1.576 after omitting *Thalassarche carteri* to 1.904 after omitting
  *Dermochelys coriacea*. The cohort minimum was 23 species for 60
  omissions and 24 for 46. The corresponding ratios ranged from 1.371
  to 1.622. These ranges describe sensitivity to membership. They have
  no confidence-level interpretation.
- **Omitting a group (B).** The four defined ratios all exceeded one.
  The ratio was lowest without seabirds (1.40) and highest without sea
  turtles (2.15).
- **Each group alone (C).** The share of ocean area above the group's
  upper quartile was higher inside fronts for seabirds, sharks and rays,
  and sea turtles. It was lower inside for pinnipeds and cetaceans.
  The qualifying count differs among groups.
- **Range sources.** BirdLife International (IUCN Red List) supplied the
  40 seabird ranges. AquaX supplied the other 66 ranges. The seabird row
  in B therefore gives the fixed-threshold AquaX-only result, and the
  seabird row in C gives the BirdLife-only result at the seabird threshold.
  The plotting script checks these matches under both rules. Taxonomy
  and source coincide in this split.
- **Latitude bands.** The fixed-threshold ratio ranged from 1.420
  without the southern temperate band to 1.882 without the northern
  temperate band. Omitting a polar band changes the denominators even
  though neither polar band contained high-exposure cells.

## Source rows and checks

The [plotting script](../scripts/pipeline/plot_figure_s4.R) reads the
[Step 11 comparisons](species_sensitivity.md) and [Step 13 regional
omissions](supplement-analyses.md) through the verified publication
inputs. The CSV contains two reference rows, 212 single omissions,
ten group comparisons and six regional omissions. Use `member` to match
species across threshold rules. Blank ratios indicate zero qualifying
area in both zones. Step 13 supplies no maximum count for panel D.

The [taxonomic group section of Table S3](../outputs/tables/supplement/table_s3_groups.csv)
pairs the fixed and cohort results for each group omitted (`omit_group`)
or analysed alone (`group_only`). Each row gives the number of species
retained, the highest exposed-species count in a cell and both sets of
minimum counts, area percentages and ratios. The [table script](../scripts/pipeline/prepare_table_s3_groups.R)
copies these values directly from the verified Step 11 records.

The [input inventory](../outputs/figures/supplement/figure_s4/input_files.csv)
records the four tables and script hashes. The [settings](../outputs/figures/supplement/figure_s4/settings.txt)
include the threshold rules, dimensions and R session. Use R with
`digest`, `ggplot2` and Cairo support from the main checkout. The
[checks](../tests/check_figure_s4.R) reproduce both products in temporary
storage, verify the source rows and test overwrite protection. The final
two commands create optional review copies at new destinations.

```sh
Rscript --vanilla tests/check_figure_s4.R
Rscript --vanilla scripts/pipeline/plot_figure_s4.R outputs/figures/supplement/figure_s4_review
Rscript --vanilla scripts/pipeline/prepare_table_s3_groups.R outputs/tables/supplement/table_s3_groups_review.csv
```
