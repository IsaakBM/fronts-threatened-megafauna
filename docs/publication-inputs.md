# Inputs and plotting conventions for the paper

Use the [manuscript crosswalk](manuscript_crosswalk.md) to select the
inputs for each item. The main checkout holds the GRIT outputs, including
the latitude comparisons. Data-prep holds the original workbook, atlas
and reviews. Keep finalized figures and tables in the main checkout.

## 1. Verify the recorded files

From the main checkout, run

```sh
Rscript --vanilla tests/check_results.R
Rscript --vanilla tests/check_latitude_comparisons.R
Rscript --vanilla tests/check_sensitivity_results.R
Rscript --vanilla tests/check_paper_inputs.R
```

The [GRIT records](../outputs/provenance/fronts-sensitivity-1237b03/)
identify the original jobs, hashes and session information. The
[latitude inventory](../config/latitude-inputs.sha256) covers the
latitude comparisons. These checks can run without GRIT.

To include the workbook labels and examples, run the following in
the data-prep checkout with the original workbook and reviews available.
Skip the first command if the four CSVs already exist.

```sh
Rscript --vanilla scripts/pipeline/prepare_publication_inputs.R outputs/publication_inputs
Rscript --vanilla tests/check_publication_inputs.R
```

Then check the [four handoff files](../config/publication-inputs.sha256)
against the 318 Step 12 rows from the main checkout.

```sh
Rscript --vanilla tests/check_paper_inputs.R ../fronts-threatened-megafauna-data-prep/outputs/publication_inputs
```

Use the following in new R scripts. The optional `prep` argument takes
a different publication input directory. All paths are checked before
the function returns.

```r
source("R/recorded_inputs.R")
source("R/paper_inputs.R")
source("R/paper_figures.R")

paths <- paper_inputs()
thresholds <- read.csv(paths[["thresholds"]])
regions <- read.csv(paths[["regions"]])

# Include the data-prep inputs for species labels and gear assignments.
species_paths <- paper_inputs(include_species = TRUE)
labels <- read.csv(species_paths[["labels"]], na.strings = "")
```

Use `scientific_name` for the species join. Retain `taxonomic_group`
and `range_source` as analytical keys. Use `taxon_label` and `range_label`
for display. Attribute the seabird polygons to BirdLife International
(IUCN Red List). A BirdLife comparison and a seabird comparison select
the same 40 species. Keep the 66 other mapped species under AquaX.

## 2. Select the three Figure 2 comparisons

| Panel | Rows | Quantity |
| --- | --- | --- |
| A | `thresholds`, combined fronts (`union`), `global` | Plot `inside_pct` and `outside_pct` at each minimum count from 1 to 43. Mark the Figure 1 upper class at 22. |
| B | `regions`, `union`, global plus the six hemispheric bands | Pair the percentages of ocean area with at least 22 exposed species. Show the ratio where defined. |
| C | `regions`, `global`, all three front definitions | Use the same two percentages and each front's own outside zone. |

Keep zero-exposure ocean in the denominator. For the southern polar band both
percentages are zero and the ratio is undefined. The successive thresholds
share cells. Plot area percentages so that the small area near the largest
counts remains apparent. Retain full precision until formatting labels.

For Figure S4 label omission ranges as sensitivity results. Separate
the fixed and cohort thresholds. For Figure S5 use the paired differences
in percentage points. A species with measured zeros on both sides has
a defined difference and an undefined ratio. Report unpaired ranges
separately. Keep all four zero-effort maps in the analysis.

Figure S1 requires the [recorded GRIT masks and outlines](../outputs/provenance/fronts-analysis-106-1237b03/figure/input_files.csv).
The regional review and atlas use maximum effort within projected
display pixels. Use the six native-grid examples for cell annotations.
Revising the maps may require the original spatial products on GRIT.
Review data permissions before distributing any spatial product.

## 3. Apply the figure conventions

Use the [shared R definitions](../R/paper_figures.R) for new quantitative
panels. Keep Figure 1 and its alternatives unchanged.

| Element | Working convention |
| --- | --- |
| Inside and outside | Dark orange, solid line and filled point inside. Dark grey, dashed line and open point outside. |
| Map outlines | Thermal blue `#1874CD` and velocity red `#CD2626` from Figure 1. Preserve the original class colours on exposure maps. |
| Type | Sans serif, 9 pt base, 8 pt tick labels, bold 11 pt panel letters. Use upper-case letters in reading order. |
| Dimensions | Start at 180 mm across two columns or 90 mm for a single column. Set height by panel content. These are working sizes pending journal selection. |
| Numbers | Two decimal places for percentages and ratios in tables. Use percentage points for differences of percentages. Explain undefined values in captions. |
| Exports | White background, Cairo PDF and 300 dpi PNG at the same physical size. Use a new directory for each revision. |

Apply `paper_theme()` to each panel and use the named zone scales for
colour, shape and line type. Pass the assembled figure to
`save_paper_figure()` with its output directory, basename and height in
millimetres. Use `outputs/figures/main/` or `outputs/figures/supplement/`
for the parent directory. Keep publication tables separate from the
analytical inputs under `outputs/tables/sensitivity/` and `outputs/tables/robustness/`.
