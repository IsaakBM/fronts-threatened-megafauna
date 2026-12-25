# Figure S5. Fishing exposure within species ranges

[Vector PDF](../outputs/figures/supplement/figure_s5/figure_s5.pdf) ·
[300 dpi PNG](../outputs/figures/supplement/figure_s5/figure_s5.png) ·
[Species data](../outputs/figures/supplement/figure_s5/figure_s5_data.csv) ·
[Group summaries](../outputs/figures/supplement/figure_s5/group_summary.csv)

## Suggested caption

**Fig. S5. Fishing exposure within the mapped ranges of threatened
marine megafauna inside and outside persistent ocean fronts.** For
each species, exposure is the percentage of its mapped ocean range
in each zone where Global Fishing Watch recorded positive fishing
hours from its assigned gears during 2016–2025. The inside zone
includes persistent thermal fronts, velocity fronts and their overlap.
The outside zone comprises ocean cells outside both front types.

(*A*) Counts and shares of species with higher exposure outside
fronts (grey), equal exposure (light blue) or higher exposure inside
fronts (orange). Each bar includes only species with mapped ocean
range on both sides. The median is the median of the individual
inside minus outside differences in percentage points (pp), with
equal weight per species. (*B*) Differences for the 103 paired
species, ordered within each taxonomic group. Open circles indicate
higher exposure outside fronts and filled circles indicate higher
exposure inside. Squares indicate three species with zero recorded
effort on both sides. (*C*) Percentages exposed outside fronts for
three seabirds whose mapped ocean ranges lay entirely outside the
combined fronts. An inside percentage and a paired difference could
not be estimated for these species.

## Reading the comparisons

Of the 103 paired species, 73 had a greater share of their range
exposed outside fronts, 27 had a greater share exposed inside and
three had equal shares. The median difference was −4.65 percentage
points. For example, the exposed share for *Puffinus huttoni* was
53.78% inside and 19.47% outside, a difference of +34.31 percentage
points. For *Mobula munkiana* the shares were 24.76% and 49.41%,
respectively, a difference of −24.65 percentage points.

[Figure 2](figure-2.md) compares the share of all ocean area in each
zone where at least 22 species were exposed. Figure S5 uses each
species' own mapped ocean area in each zone. It applies no minimum
species count. A concentration of multispecies exposure inside fronts
can therefore coexist with higher exposure outside fronts for most
individual species.

The four zero-effort maps remain in the figure. Three contribute
measured ties in B. The Rough-faced Shag (*Leucocarbo carunculatus*)
has a measured outside percentage of zero in C. The comparison
describes spatial overlap with recorded fishing activity. It does
not estimate encounters or bycatch.

## Reproduce and verify

The [plotting script](../scripts/pipeline/plot_figure_s5.R) reads the
verified [Step 12 tables](supplement-analyses.md) for combined fronts
and the [data-prep labels](publication-inputs.md). It uses the saved
differences for sorting and rounds only the printed values. The species
CSV retains the original range and exposed areas in each zone. Blank
values distinguish undefined comparisons from measured zeros. The
group CSV retains the mapped, paired and unpaired counts.

From the main checkout, use R with `digest`, `ggplot2` and Cairo
support. The [checks](../tests/check_figure_s5.R) compare every
source column, verify the panel assignments and render a temporary
copy. The optional second command creates a review copy in a new
directory. Append the publication input directory to either command
if the two checkouts are in different locations.

```sh
Rscript --vanilla tests/check_figure_s5.R
Rscript --vanilla scripts/pipeline/plot_figure_s5.R outputs/figures/supplement/figure_s5_review
```

The [input inventory](../outputs/figures/supplement/figure_s5/input_files.csv)
records the three input tables and script hashes. The [settings](../outputs/figures/supplement/figure_s5/settings.txt)
record the comparison, display order, export size and software versions.
