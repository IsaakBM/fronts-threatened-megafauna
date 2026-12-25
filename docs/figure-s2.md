# Figure S2. Fishing gear assignments for threatened marine megafauna

[Vector PDF](../outputs/figures/supplement/figure_s2/figure_s2.pdf) ·
[300 dpi PNG](../outputs/figures/supplement/figure_s2/figure_s2.png) ·
[Gear counts](../outputs/figures/supplement/figure_s2/gear_frequency.csv) ·
[Assignment matrix](../outputs/figures/supplement/figure_s2/figure_s2_data.csv)

## Suggested caption

**Fig. S2. Fishing gear assignments for the 106 mapped species of
threatened marine megafauna.** (*A*) Number of species assigned to
each of the 16 Global Fishing Watch gear categories used in the exposure
analysis. Each species could be assigned to multiple gears, giving
383 assignments. (*B*) Gear assignments by species, grouped by taxon
and ordered alphabetically within groups. A filled circle indicates
that the gear was included when summing recorded fishing hours within
the species' mapped range during 2016–2025. Empty cells indicate
unassigned gears. The matrix describes gear selection. It includes
four species with no positive recorded effort from their assigned gears.

## Reading the matrix

Both blocks use the same column order, from the most to the least
frequently assigned gear. The order of tied gears follows the data-prep
audit. Panel A uses the same scale in both columns. Its counts refer
to all 106 mapped species. The two unused categories in the 18-category
inventory were `fishing` and `squid_jigger`.

The [matrix](../outputs/figures/supplement/figure_s2/figure_s2_data.csv)
uses the original gear codes, with 1 for assigned and 0 for unassigned.
The [frequency table](../outputs/figures/supplement/figure_s2/gear_frequency.csv)
links each code to its display label. Join the matrix to the species
list by `scientific_name`. The Australian sea lion (*Neophoca cinerea*)
has a pending range and is listed separately in the Table S1 inputs.
Gear assignments alone cannot establish that a species encountered a
gear or that any gear contributed a particular share of exposure.

## Reproduce and verify

Use the [data-prep handoff](publication-inputs.md) with the two
checkouts side by side. The [R script](../scripts/pipeline/plot_figure_s2.R)
reads the verified labels, binary matrix and Step 06 species records.
It requires `digest`, `ggplot2` and Cairo graphics support. The original
workbook, fishing rasters and GRIT access are unnecessary once the
four data-prep files are available.

From the main checkout, run the [checks](../tests/check_figure_s2.R).
The optional second command creates a review copy in a new directory.

```sh
Rscript --vanilla tests/check_figure_s2.R
Rscript --vanilla scripts/pipeline/plot_figure_s2.R outputs/figures/supplement/figure_s2_review
```

For a different location, append the publication input directory to
either command. The [inventory](../outputs/figures/supplement/figure_s2/input_files.csv)
records the inputs and script hashes. The [settings](../outputs/figures/supplement/figure_s2/settings.txt)
record the display order, page size and R session.
