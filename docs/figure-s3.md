# Figure S3. Fishing effort within six mapped species ranges

[PDF](../outputs/figures/supplement/figure_s3/figure_s3.pdf) ·
[300 dpi PNG](../outputs/figures/supplement/figure_s3/figure_s3.png) ·
[Panel data](../outputs/figures/supplement/figure_s3/figure_s3_data.csv)

## Suggested caption

**Fig. S3. Fishing effort within the mapped ranges of four seabirds
and two monk seals.** Colours show cumulative fishing hours recorded
by Global Fishing Watch during 2016–2025 for the gears assigned to
each species. Counts below give 0.05° cells with positive hours out
of all mapped cells before applying the ocean mask.

(*A*) Rough-faced shag, fixed gear (0 of 51). (*B*) Fiji petrel,
drifting and set longlines (3,859 of 5,003). (*C*) Japanese murrelet,
fixed gear and driftnets (3,148 of 38,262). (*D*) Craveri’s murrelet,
other fishing (0 of 27,916). (*E*) Hawaiian monk seal, fixed gear
(51 of 651,197). (*F*) Mediterranean monk seal, set gillnets,
trawlers, drifting longlines and set longlines (384,812 of 529,987).

Yellow to red indicates increasing hours on a common logarithmic
scale. Blue indicates zero recorded hours in the range, including
cells with no records for the assigned gears. White indicates water
outside the mapped range. Panels A–D show individual cells. Panels
E and F show the maximum cell value in each 4 × 4 block, with positive
locations enlarged in E. BirdLife International (IUCN Red List)
supplied seabird ranges. Both seal ranges use AquaX cells with
`Current > 0`.

## Reading the maps

These six examples follow the regional review in data-prep. The extent
varies by species to show the full mapped range. Panels B and E span
the date line. The Figure 1 coastline provides geographic context.
It does not mask coastal cells in the species maps.

The counts describe potential spatial exposure to the assigned gears.
They give neither the area of the range nor the number of encounters.
The two zero-effort examples remain in the 106-species analysis.
A positive AquaX suitability score in E or F does not confirm occupancy.
Figure 2 reports the separate comparison inside and outside fronts.

## Reproduce and verify

The [plotting script](../scripts/pipeline/plot_figure_s3.R) checks the
six Step 06 input maps and the Step 03 coastline against the original
inventories. The [regional map functions](../R/regional_effort.R)
read every native cell and reject any view that clips the range or
disagrees with the recorded counts. Use R with `terra`, `sf`, `digest`,
`ggplot2` and Cairo support in the GRIT environment. From the main
checkout, choose a new output directory.

```sh
base=/home/sandbox-sparc
maps="$base/fronts-threatened-megafauna-data-prep/outputs/species_gfw_overlap"
fronts="$base/fronts-threatened-megafauna-data/runs/fronts-analysis-pilot-acfe337/fronts"
Rscript --vanilla scripts/pipeline/plot_figure_s3.R \
  outputs/figures/supplement/figure_s3_review "$maps" "$fronts"
```

To verify the saved figure locally, use the [data-prep publication
inputs](publication-inputs.md) with the two checkouts side by side.
The [checks](../tests/check_figure_s3.R) compare the counts, gear lists,
labels and map identities without opening the GRIT rasters. Append the
publication input directory if it is stored elsewhere.

```sh
Rscript --vanilla tests/check_figure_s3.R
```

The [input inventory](../outputs/figures/supplement/figure_s3/input_files.csv)
records the file paths and checksums. The [settings](../outputs/figures/supplement/figure_s3/settings.txt)
record the display choices and software versions. The seal range label in
these settings was corrected after export. The original plotting script
used the positive-only maps but carried over the earlier range description.
