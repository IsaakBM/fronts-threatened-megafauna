# Table S1. Species, range sources and fishing gear assignments

[Print table](../outputs/tables/supplement/table_s1/table_s1.pdf) ·
[Species inventory](../outputs/tables/supplement/table_s1/table_s1.csv)

## Suggested caption

**Table S1. Threatened marine megafauna considered in the fishing
exposure analysis.** The inventory lists 107 species by taxonomic group
and scientific name. BirdLife International (IUCN Red List) supplied
ranges for 40 seabirds and AquaX supplied ranges for 66 other species.
The Australian sea lion (*Neophoca cinerea*) was excluded because its
range was pending. Its assigned gear is listed and its effort status
is blank. IUCN categories follow the study workbook and comprise
Critically Endangered (CR), Endangered (EN) and Vulnerable (VU).

Positive effort indicates that Global Fishing Watch recorded positive
fishing hours for at least one assigned gear within a species' mapped
range during 2016–2025, before the ocean mask was applied. Four mapped
species had zero recorded effort and remained in the analysis. Zero
recorded hours can reflect gaps in coverage. Gear assignments describe
the fishing categories used to estimate potential spatial exposure.

## Reading the table

| Taxonomic group | Listed | Included | Positive effort | Zero effort |
| --- | ---: | ---: | ---: | ---: |
| Sharks and rays | 51 | 51 | 51 | 0 |
| Seabirds | 40 | 40 | 37 | 3 |
| Pinnipeds | 8 | 7 | 6 | 1 |
| Sea turtles | 4 | 4 | 4 | 0 |
| Cetaceans | 4 | 4 | 4 | 0 |
| **Total** | **107** | **106** | **102** | **4** |

The 106 included species have 383 gear assignments across 16 categories
in [Figure S2](figure-s2.md). The CSV preserves the Global Fishing Watch
codes in workbook order. The PDF spells out each gear and gives the
range source at the start of each group. The pending pinniped has an
intended source and a workbook identifier only.

Use `scientific_name` to join Table S1 to the species comparisons in
[Figure S5](figure-s5.md). For mapped species, `aphia_id` is the Step 06
identifier and `workbook_aphia_id` is the original workbook identifier.
Two AquaX entries differ. Both IDs are retained in the CSV and the
original IDs appear in notes on the corresponding PDF pages.

| Scientific name | Workbook AphiaID | AquaX AphiaID |
| --- | ---: | ---: |
| *Aetobatus flagellum* | 399773 | 278241 |
| *Myliobatis peruvianus* | 271490 | 1841067 |

**Editorial check.** The workbook and Step 06 records use “Oliver Ridley
Turtle” for *Lepidochelys olivacea*. Table S1 preserves that spelling for
review before submission.

## Reproduce and verify

The [R script](../scripts/pipeline/prepare_table_s1.R) reads the verified
[data-prep publication inputs](publication-inputs.md) and the original
Step 06 manifest and species checks. It requires R with `digest` and
Cairo graphics support. The [tests](../tests/check_table_s1.R) use
Poppler's `pdfinfo` and `pdftotext` to verify both PDF copies.

Run the checks from the analysis checkout. The second command creates
an optional review copy in a new directory. Append the publication
input directory to either command if the checkouts are stored separately.

```sh
Rscript --vanilla tests/check_table_s1.R
Rscript --vanilla scripts/pipeline/prepare_table_s1.R outputs/tables/supplement/table_s1_review
```

The [input records](../outputs/tables/supplement/table_s1/input_files.csv)
identify the three data-prep files by basename and the analysis files by
relative path. The [settings](../outputs/tables/supplement/table_s1/settings.txt)
record the workbook hash, fishing effort release and R session.
