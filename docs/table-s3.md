# Table S3. Sensitivity of fishing exposure inside and outside persistent fronts

[Print table](../outputs/tables/supplement/table_s3/table_s3.pdf) ·
[All 446 comparisons](../outputs/tables/supplement/table_s3/table_s3.csv)

## Suggested caption

**Table S3. Sensitivity of fishing exposure comparisons to the species
threshold, latitude and species composition.** Ratios divide the value
inside persistent fronts by the corresponding value outside. Combined
fronts include cells with either or both front types. All ocean cells in
each zone contribute to area percentages and area-weighted means,
including cells with zero exposed species.

**A**, Global percentages at three adjacent minimum counts and at the
minimum obtained by weighting the global 75th percentile of positive
cell counts by ocean area. Both weighting rules gave a cutoff of 23
species. Counts strictly above the cutoff enter the highest class in
Figure 1. **B–D**, Observed and latitude-standardized comparisons for
area with ≥24 exposed species, area with ≥1 exposed species and the
area-weighted mean number of exposed species per cell. Standardization
assigns each band its share of global ocean area in both zones.
**E**, Each latitude band omitted in turn, retaining the minimum of
24 exposed species and using the ocean area in the five remaining bands.

**F–J**, Global comparisons for combined fronts using a fixed minimum
of 24 species and a second minimum defined separately for each retained
set of species. The latter is the first integer above the global 75th
percentile of positive counts for that set. Rows give the full cohort
(**F**), individual omissions yielding the lowest or highest ratio under
either rule (**G**), each taxonomic group omitted (**H**) or analysed
alone (**I**) and each range source analysed alone (**J**). Dashes mark
undefined ratios where neither zone reached the minimum. BirdLife
International (IUCN Red List) supplied all 40 seabird ranges and AquaX
supplied the remaining 66 ranges. Source and taxonomy coincide in this
comparison.

## Reading the results

For combined fronts, the ratio rose from 1.395 at ≥23 exposed species
to 1.599 at ≥24 and 1.894 at ≥25. These cumulative thresholds share
cells. The full series in [Figure 2](figure-2.md) and the CSV places
the three adjacent thresholds in context. At the highest counts, very
little ocean area qualifies and a small outside percentage can produce
a large ratio.

At ≥24 species, the combined-front ratio was 1.589 with three latitude
bands and 1.671 with six. It ranged from 1.420 to 1.882 across the six
regional omissions and from 1.576 to 1.904 across all 106 individual
species omissions. These ranges describe sensitivity to the omissions.
They have no confidence-level interpretation.

The two count columns on page 2 distinguish the number of species in the
analysis from the largest number exposed together in any one cell. After
omitting sharks and rays, 55 species remained and the largest count was
18. Both areas at ≥24 were zero. The minimum based on the retained
species was five, so the ratio of 2.425 describes a different class.
[Figure S4](figure-s4.md) shows the fixed minimum for group omissions
and the group-specific minimum for each group alone.

## Reading the CSV

| Section | `analysis` | Rows | Coverage |
| --- | --- | ---: | --- |
| A | `threshold` | 129 | Global minimum counts 1–43 for all three front definitions |
| A | `weighted` | 30 | Area-weighted cutoff for every front definition and latitude band |
| B–D | `standardization` | 27 | Three metrics, three latitude schemes and three front definitions |
| E | `regional_omissions` | 18 | Six omitted bands for each front definition |
| F | `full` | 2 | All 106 species under each rule |
| G | `omissions` | 212 | All 106 individual omissions under each rule |
| H–J | `groups` | 28 | Five taxa and two sources, each omitted and retained alone under both rules |

- `front_definition` uses `union` for combined fronts. For regional
  omissions, `member` identifies the omitted band and `five_bands`
  indicates the remaining ocean. For species selections, read `member`
  with `comparison`. The source codes are `BirdLife` and `AquaX`.
- `inside` and `outside` are percentages except for
  `mean_exposed_species`, which is in species per cell. Mean counts
  have no threshold. A blank ratio means the outside percentage was
  zero. Ratios use the recorded values before display rounding.
- `maximum_exposed_species` is reported only for Step 11 selections.
  The [original group section](../outputs/tables/supplement/table_s3_groups.csv)
  pairs the 20 taxonomic comparisons by group and rule.
- `original_ratio` and `ratio_change_from_original` apply only to the
  [area-weighted check](supplement-analyses.md). The CSV retains the
  small differences from accumulating areas separately. The two cutoffs
  agree and the ratios agree to the precision shown.
- The [latitude weights](../outputs/tables/robustness/latitude_weights.csv)
  give the original areas and weights. The three pooled bands combine
  the hemispheres. The six bands separate north and south.

## Reproduce and verify

The [R script](../scripts/pipeline/prepare_table_s3.R) reads eight
verified tables using R with `digest` and Cairo graphics support. The
[tests](../tests/check_table_s3.R) check the source values and original
group section, then use Poppler's `pdfinfo` and `pdftotext` to read back
the saved and regenerated PDFs. Run from the analysis checkout. The
second command creates an optional copy in a new directory.

```sh
Rscript --vanilla tests/check_table_s3.R
Rscript --vanilla scripts/pipeline/prepare_table_s3.R outputs/tables/supplement/table_s3_review
```

The [input records](../outputs/tables/supplement/table_s3/input_files.csv)
identify the tables and scripts by relative path and SHA-256. The
[settings](../outputs/tables/supplement/table_s3/settings.txt) record
the source runs, selections, display precision and R session.
