# Workflow overview

The full-paper analysis combines two inputs on the same 0.05° grid.
[Step 03](../scripts/pipeline/03_build_front_hotspot_polygons.R) defines
the front and ocean masks. [Step 06](../scripts/pipeline/06_count_species_exposure.R)
counts exposed species. These two steps can run independently. Steps 07
and 09 use both products.

## 1. Prepare the front and ocean masks

The reference analysis used the archived velocity and thermal polygons.
[Step 02](../scripts/pipeline/02_compute_fsle_persistence_global.R)
is an optional rebuild of FSLE persistence from the AVISO stacks.

- Velocity fronts have upper-quartile FSLE persistence above 50%.
- Thermal fronts exceed the 75th percentile of positive persistence in
  the Miller `median39` product. Retain patches of at least 20 connected
  native cells using eight neighbors.
- A cell belongs to a front when its center falls within the polygon.
  The union counts overlap between the two front types once.
- Exclude cells touched by land from the ocean area calculations.
  Use the same ocean mask for each front definition.

## 2. Count exposed species

Data-prep sums recorded fishing hours across the distinct gears assigned
to each species and masks the result to its range. New AquaX Parquet maps
require `Current > 0`. The archived full-paper results use the original
nonmissing footprint, including zero scores. Step 06 verifies the range
rule in the input manifest before counting exposure.
For seabirds, the range is the footprint of the retained BirdLife polygons.

Step 06 counts a species once in each cell with positive hours. Zero hours
within range and NoData outside range both contribute zero to the count.
The [species checks](../outputs/tables/qc/species_exposure_qc.csv) keep
the two categories separate. See the [handoff](full_paper_data_handoff.md)
for the archived cohort. Each run derives zero-effort status from the new maps.

## 3. Compare ocean area inside and outside fronts

[Step 07](../scripts/pipeline/07_summarize_inside_outside_area.R)
uses the union as the primary comparison and repeats the calculation
for velocity and thermal fronts separately. The six latitude bands use
the equator, 23.5° and 60° in each hemisphere. Pool areas before taking
ratios for the global, tropical, temperate and polar summaries.

Each positive ocean cell contributes one count to the global quartiles.
The highest class includes counts strictly above the 75th percentile.
For each zone, divide the area of those cells by the entire ocean area
in that zone. Cell area varies with latitude.

## 4. Draw Figure 1

[Step 09](../scripts/pipeline/09_plot_main_figure.R) uses the same global
breaks for both sides of the fronts. The Robinson projection, outline
simplification and optional crop apply only to the display.
The [manuscript crosswalk](manuscript_crosswalk.md) links each comparison
to its table. See the [GRIT guide](roadmap-analysis-on-grit.md) for commands
and the [Brief Report baseline](brief_report_baseline.md) for earlier results.
