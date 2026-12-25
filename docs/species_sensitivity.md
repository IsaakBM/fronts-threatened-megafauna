# Sensitivity to species and group membership

[Step 11](../scripts/pipeline/11_species_sensitivity.R) asks how the area
of high exposure changes when one species or a whole group is omitted.
It also calculates exposure using each group alone. The primary comparison
uses the union of persistent fronts across the global ocean.

## 1. Define the comparisons

All comparisons begin with the 106 mapped species in
`fronts-analysis-106-1237b03`. The four maps with zero positive effort
remain in the cohort. Omitting any of them should leave the areas unchanged.
The Australian sea lion has a pending range and no map to omit.

| Comparison | Maps used | Number of comparisons |
| --- | --- | ---: |
| `full` | The original 106 maps | 1 |
| `leave_one_out` | All 105 remaining maps after removing the named species | 106 |
| `group_only` | Members of one taxonomic group or range source | 7 |
| `omit_group` | All maps outside that group or source | 7 |

The five taxonomic groups contain 51 sharks and rays, 40 seabirds, seven
pinnipeds, four sea turtles and four cetaceans. BirdLife International
supplied IUCN Red List polygons for all 40 seabirds. AquaX supplied the
remaining 66 maps. BirdLife alone, seabirds alone and omission of AquaX
therefore select the same maps. The complementary selections also coincide.
These comparisons cannot separate range source from taxonomy.

## 2. Interpret the two thresholds

- **Fixed** uses at least 22 exposed species throughout. This answers how
  much of the original Figure 1 upper class remains. For a single omission,
  only cells originally containing exactly 22 exposed species can leave
  that class. A group with fewer than 22 species has zero qualifying area.
- **Cohort** recalculates the 75th percentile of positive ocean-cell counts
  globally for the selected maps. Each positive cell counts once. The
  threshold is the first integer strictly above that percentile. Ties stay
  in the lower class. This comparison allows the definition of high
  exposure to change as group size and richness change.

Both rules use all ocean area in each front zone and latitude band as
the denominator. Without positive ocean cells, the cohort quartile and its
upper-class estimates are undefined. When the upper quartile equals the
maximum, the strict cutoff leaves zero qualifying area. A zero outside
percentage leaves the ratio undefined. Undefined values are blank in the
CSVs. Coverage by any exposure and mean exposed-species richness are
included under both rules and are independent of the threshold.

For the main sensitivity result, read the fixed-threshold ratio alongside
the changes in area on each side. Removing a species can reduce qualifying
area both inside and outside while increasing their ratio. Each change
equals the selected value minus the full-cohort value for the same region,
front definition and rule. Leave-one-out changes describe influence on an
aggregate pattern. They cannot establish that every individual species
shows higher exposure inside fronts.

## 3. Check locally

From the analysis checkout with `terra`, `sf` and `digest` available, run

```sh
Rscript --vanilla tests/check_species_sensitivity.R
```

The [test](../tests/check_species_sensitivity.R) builds 106 synthetic maps
in a temporary directory. It runs Steps 07 and 11, then independently adds
the retained maps and sums qualifying cell areas for all 121 comparisons.
It checks both thresholds, all front definitions and latitude bands,
including coastal exclusions, tied counts, zero effort and a group
without positive exposure. It also checks that a changed map or an occupied
output directory stops the stage.

## 4. Run with the original maps and masks

The [handoff](full_paper_data_handoff.md) identifies the original maps,
count raster and masks. The data-prep script
`scripts/pipeline/prepare_sensitivity_species.R` produces the three files
in `outputs/sensitivity_inputs/`. That directory is ignored by Git. Use
the verified copies or regenerate them with the same workbook and recorded
inputs. [Expected checksums](../config/sensitivity-inputs.sha256) identify
the tables used to define the groups.

For a direct R run with access to the original files, create a separate
empty output directory. The example below uses the reviewed batch.

```sh
run_root=/home/sandbox-sparc/fronts-threatened-megafauna-data/runs
prep=/home/sandbox-sparc/fronts-threatened-megafauna-data-prep
front_dir="$run_root/fronts-analysis-pilot-acfe337/fronts"
exposure_dir="$run_root/fronts-analysis-106-1237b03/exposure"
overlap_dir="$prep/outputs/species_gfw_overlap"
metadata_dir="$prep/outputs/sensitivity_inputs"
outdir=$(mktemp -d "$run_root/species-sensitivity.XXXXXX")
Rscript --vanilla scripts/pipeline/11_species_sensitivity.R \
  "$outdir" "$front_dir" "$exposure_dir" "$overlap_dir" "$metadata_dir"
```

The [calculation](../R/species_sensitivity.R) reads fishing hours in blocks
of 32 rows. It checks the full count in every cell before applying the
ocean mask. Each species contributes at most one count per cell when its
recorded hours exceed zero. Within each block the script subtracts the
omitted contributions or sums the retained group. It accumulates cell
frequencies and areas by exact richness across six bands and four front
combinations. This allows pooling without saving additional count rasters.

Before writing any comparisons, the script checks map hashes, the Step 06
species counts and the Step 07 area percentages, mean richness and upper
class for all 30 front and region pairs. The recorded full-cohort global
union ratio is 1.539009. The original maps and masks are needed to
estimate the effect of each omission.

## 5. Read the results

| File | Contents | Rows |
| --- | --- | ---: |
| `full_cohort.csv` | Reference for both threshold rules | 60 |
| `species_leave_one_out.csv` | One omission identified by scientific name, with taxonomic group, source and effort flag | 6,360 |
| `group_sensitivity.csv` | Group-only and group-omission results by classification and label | 840 |

The stage also writes `input_files.csv` and `settings.txt` with checksums,
analysis settings and software versions. The following selects the primary
comparison from a completed run, with `outdir` set to its output directory.

```r
species <- read.csv(file.path(outdir, "species_leave_one_out.csv"))
global <- subset(species, front_definition == "union" & latitude_band == "global" &
                   threshold_rule == "fixed")
global[order(-abs(global$ratio_change_from_full)),
       c("member", "high_exposure_inside_to_outside_ratio", "ratio_change_from_full",
         "inside_high_area_change_km2", "outside_high_area_change_km2")]
```
