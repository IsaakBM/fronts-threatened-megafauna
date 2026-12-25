# Local checks for the full paper

Run these scripts from the analysis repository root. Each stops at the
first failed check. All generated files stay in R's temporary directory.
The checks require no GRIT connection or changes to the existing run.

| Command | What it checks | R packages |
| --- | --- | --- |
| `Rscript --vanilla tests/run_tests.R` | Steps 03, 06, 07 and 09 on a 30-cell grid | `terra`, `sf`, `digest`, `ggplot2` and PNG support through Cairo |
| `Rscript --vanilla tests/check_fronts.R` | Daily FSLE classes and the optional front polygon rebuilds | `terra`, `sf`, `future` and `future.apply` |
| `Rscript --vanilla tests/check_results.R` | Tracked files and comparisons for the 106-species run | `terra` and `digest` |
| `Rscript --vanilla tests/check_sensitivity_results.R` | Recorded Steps 10–13, shared inputs, thresholds, omissions and paired species | `digest` |
| `Rscript --vanilla tests/check_paper_inputs.R` | Publication sources, Figure 2 values and temporary graphics exports | `digest`, `ggplot2` and Cairo |

For the optional data-prep checks, supply the [publication input directory](../docs/publication-inputs.md)
as the only argument to `tests/check_paper_inputs.R`.

## 1. Synthetic ocean grid

The [pipeline check](run_tests.R) supplies temporary command-line paths
and a five-column grid with one row in each latitude band. The test
runs the original stage scripts in separate R environments. Two
fronts overlap in one column. Land touches the edge of a different
column without reaching its cell centers.

The three pilot names identify synthetic maps. Known cell values check
the difference between zero hours within range and missing values
outside range. The test checks the species counts before excluding
land, the areas after excluding land, and the highest Figure 1 class
before projection. It renders a temporary PNG without comparing fonts
or image bytes across platforms.

## 2. Front definitions

The [front check](check_fronts.R) uses one worker and two small stacks.
It checks the daily quartiles, missing layers, threshold ties and the
difference between 19 and 20 connected native cells. One patch joins
at a corner to check eight-neighbor connectivity.

## 3. Full-paper results

The [saved results check](check_results.R) uses the tracked files for
`fronts-analysis-106-f0cd107`. It verifies the recorded SHA-256 hashes,
compares the count raster with the species QC totals and recalculates
the paired ratios. It checks the upper-class area comparisons against
the recorded Figure 1 breaks and the zone denominators. The original
numerators come from the high-exposure table. Rebuilding them from
individual cells requires the [saved masks on GRIT](../docs/full_paper_data_handoff.md).

The workbook comparison lives in the data-prep repository. Run
`Rscript --vanilla tests/check_handoff.R` from that checkout with the
corrected workbook available. The [reproducibility notes](../docs/reproducibility_notes.md)
identify the recorded software versions and the origin of each product.
