# Figure S1. Global distribution and overlap of persistent ocean fronts

[PDF](../outputs/figures/supplement/figure_s1/figure_s1.pdf) ·
[300 dpi PNG](../outputs/figures/supplement/figure_s1/figure_s1.png) ·
[Global ocean areas](../outputs/figures/supplement/figure_s1/figure_s1_data.csv)

## Suggested caption

**Fig. S1. Global distribution and overlap of persistent ocean fronts.**
(*A*) Thermal fronts (blue). (*B*) Velocity fronts (red). Both maps
include cells that meet both persistence criteria. (*C*) Mutually
exclusive areas of thermal fronts only (blue, 46.82 million km²),
velocity fronts only (red, 34.70 million km²), both front types
(purple, 17.01 million km²) and neither type (light grey, 263.05
million km²). The first three classes form the combined front
footprint in Figs. 1 and 2. Dark grey indicates land and excluded
coastal cells. Areas were measured on the original 0.05° grid. All
maps use the Robinson projection centred on 0° longitude.

## Check the four footprints

The [plotting script](../scripts/pipeline/plot_figure_s1.R) reads the
[Figure 1 mask and land records](../outputs/provenance/fronts-analysis-106-1237b03/figure/input_files.csv).
The [grid check](../R/front_overlap.R) confirms the union, then compares
cell counts and ocean areas for four classes in each of ten latitude
summaries with the [recorded partition](../outputs/tables/robustness/front_overlap_by_latitude.csv).
It uses the same six hemispheric bands as Step 07. The caption gives the
four recorded global areas, rounded only for display.

The blue and red footprints include shared cells in A and B. In C,
the blue and red areas exclude those cells. The 10 km display grid
uses nearest-neighbour resampling for all panels. The PDF contains
raster footprints with vector coastline, graticule, frame and labels.
The [input inventory](../outputs/figures/supplement/figure_s1/input_files.csv)
and [settings](../outputs/figures/supplement/figure_s1/settings.txt)
record the source hashes and rendering environment.

## Reproduce and verify

Run the [local check](../tests/check_figure_s1.R) from the analysis
checkout with `terra` and `digest`. It tests a small grid with an excluded
coastal cell in each band, verifies the saved files and recovers the
three Step 07 inside areas. It requires no copies of the GRIT masks.

```sh
Rscript --vanilla tests/check_figure_s1.R
```

To rerender from a checkout containing the Figure S1 scripts and
reference tables on GRIT, use a new destination. The original render
used the private R environment with `sf`, `terra`, `digest`, `ggplot2` and
Cairo support. Large temporary layers use double precision on disk.

```sh
source "$HOME/roadmap-phase3c-fc15f4e/activate.sh"
run_root=/home/sandbox-sparc/fronts-threatened-megafauna-data/runs
front_dir="$run_root/fronts-analysis-pilot-acfe337/fronts"
work=$(mktemp -d "$HOME/roadmap-s1.XXXXXXXX")
Rscript --vanilla scripts/pipeline/plot_figure_s1.R "$work/figure_s1" "$front_dir"
```

Retain the source grids and land geometry on GRIT. The new directory
contains only the two exports, the four area rows and the two records.
