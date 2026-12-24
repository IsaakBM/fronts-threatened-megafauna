# Species comparisons for Figure S5 and sensitivity estimates for Table S3

[Step 12](../scripts/pipeline/12_species_front_exposure.R) reads the original
species maps independently of Steps 10 and 11. [Step 13](../scripts/pipeline/13_table_s3_sensitivity.R)
uses the saved Step 07 tables for the regional omissions. The area-weighted
comparison also needs the completed Step 10 distribution.

## 1. Compare exposure within each species range

For each of the 106 mapped species and each front definition, Step 12
divides the area with positive recorded effort by the species' mapped
ocean range in that zone. The numerator includes cells with positive
cumulative hours for the assigned gears during 2016–2025. A mapped zero
contributes to the denominator. NoData falls outside the range. The
Step 03 ocean mask excludes land and the same coastal cells as Step 07.

The [calculation](../R/species_front_exposure.R) reads 32 rows at a time.
The four mutually exclusive front combinations allow each cell to count
once per comparison. The original Step 06 counts must match before land
exclusion. After masking, the exposed areas summed over species must match
the Step 07 species-area index on both sides of each front definition.

| Output | Unit | Rows |
| --- | --- | ---: |
| `species_front_exposure.csv` | One species and one front definition | 318 |
| `species_front_groups.csv` | Five taxonomic groups and the full cohort for each definition | 18 |

For Figure S5, select `front_definition == "union"`. Read the thermal and
velocity estimates as separate comparisons. Each definition has its own
outside zone. The four maps with no positive recorded effort remain in
the analysis. The Australian sea lion has no completed map.

- `coverage` distinguishes mapped ocean range on both sides, inside only,
  outside only or neither. Area and cell-count columns show how much range
  supports each estimate. There is no additional minimum area threshold.
- `positive_effort_before_mask` records Step 06 status. `positive_ocean_effort`
  describes the retained ocean cells and is blank without mapped ocean range.
- `inside_pct` and `outside_pct` use the range area on the corresponding
  side. `range_inside_pct` measures the share of the entire mapped ocean
  range that lies inside the front.
- `difference_pp` is inside minus outside in percentage points. It requires
  mapped ocean area on both sides. The ratio additionally requires a
  positive outside percentage. Two measured zeros give a zero difference
  and an undefined ratio.
- The group summaries count paired species with higher, lower or equal
  inside percentages and report the median paired difference. Each paired
  species has equal weight. Ties allow rounding within 1e-10 percentage
  points. Unpaired species remain visible in the denominators.

These estimates describe potential spatial exposure within each range.
[Step 11](species_sensitivity.md) addresses a separate question about how
omitting a species changes the aggregate richness pattern.

## 2. Omit one geographic region at a time

The [Table S3 calculations](../R/table_s3.R) use the six disjoint
hemispheric latitude bands from Step 07, with boundaries at 0°, 23.5°
and 60° in each hemisphere. For each omission, sum high-exposure area and
total ocean area in the five retained bands separately for each zone.
Calculate the two percentages and divide the inside percentage by the
outside percentage. The original cutoff stays fixed at 24 or more
exposed species. This isolates changes in geographic composition.

The [18 recorded comparisons](../outputs/tables/robustness/leave_one_region_out.csv)
use the [saved high-exposure areas](../outputs/tables/main/high_exposure_inside_outside_by_lat_band.csv).
The union ratio is 1.599 with all regions included. The range below
describes sensitivity to individual omissions and has no confidence-level
interpretation.

| Omitted band | Union ratio | Velocity ratio | Thermal ratio |
| --- | ---: | ---: | ---: |
| Northern tropics | 1.696 | 2.629 | 1.089 |
| Southern tropics | 1.548 | 2.432 | 1.015 |
| Northern temperate | 1.882 | 2.745 | 1.290 |
| Southern temperate | 1.420 | 1.710 | 1.047 |
| Northern polar | 1.534 | 2.342 | 1.026 |
| Southern polar | 1.497 | 2.291 | 1.006 |

Omitting the southern temperate band gives the lowest union ratio.
Omitting the northern temperate band gives the highest. Each polar band
has zero qualifying area, but omitting it still changes the ocean-area
denominators. These comparisons assess broad geographic influence and
leave spatial dependence within bands unresolved.

## 3. Weight the global upper quartile by ocean area

Use `exposure_distribution.csv` and `input_files.csv` from the same
[Step 10 run](exposure_thresholds.md). Step 13 verifies the recorded inputs
and checks exact count bins against Step 07 cell totals, areas with any
exposure, species-area sums and original high-exposure areas.

Pool inside and outside areas once for the global union. Exclude zero
counts when defining the percentile. Starting at one exposed species,
sum ocean area in ascending count order. The weighted 75th percentile
is the smallest count at which the cumulative area reaches at least 75%
of all ocean area with positive exposure. This uses the inverse of the
area-weighted empirical distribution. The original analysis uses the
type-7 percentile over positive cells with equal weight per cell.

Counts tied at the cutoff stay in the lower class. Apply the same weighted
cutoff to all 30 front and latitude comparisons. Include zero counts in
the ocean-area denominators. In `area_weighted_threshold.csv`, each row
reports the weighted cutoff and ratio alongside the original cell-based
cutoff and ratio. Changes are the new ratio minus its reference. A blank
ratio indicates an undefined comparison.

## 4. Test and reproduce the regional table locally

From the analysis repository with `terra`, `sf` and `digest` available, run

```bash
bash tests/check_supplement_launchers.sh
Rscript --vanilla tests/check_supplement_analyses.R
outdir=$(mktemp -d)
Rscript --vanilla scripts/pipeline/13_table_s3_sensitivity.R "$outdir" --regions-only
cmp "$outdir/leave_one_region_out.csv" outputs/tables/robustness/leave_one_region_out.csv
```

The [R checks](../tests/check_supplement_analyses.R) use synthetic maps
with unequal cell areas, ties, missing range coverage and land. They
also verify each recorded omission by subtracting the omitted areas
from the global totals. The [launcher checks](../tests/check_supplement_launchers.sh)
use temporary paths and a stand-in worker.

## 5. Preview on GRIT

Run from the synced analysis checkout. Use the private GRIT environment
verified for Steps 10 and 11 while the native spatial packages still
require the older GDAL library. The activation affects the current shell
and its jobs. The environment directory is named for the revision at
which it was prepared.

```bash
source "$HOME/roadmap-phase3c-fc15f4e/activate.sh"
run_root=/home/sandbox-sparc/fronts-threatened-megafauna-data/runs
prep=/home/sandbox-sparc/fronts-threatened-megafauna-data-prep
front_dir="$run_root/fronts-analysis-pilot-acfe337/fronts"
exposure_dir="$run_root/fronts-analysis-106-f0cd107/exposure"
overlap_dir="$prep/outputs/species_gfw_overlap"
metadata_dir="$prep/outputs/sensitivity_inputs"
run_dir="$run_root/fronts-sensitivity-$(git rev-parse --short HEAD)"

DRY_RUN=1 bash scripts/runners/run_12_species_front_exposure.sh \
  "$run_dir/species-fronts" "$front_dir" "$exposure_dir" \
  "$overlap_dir" "$metadata_dir"

DRY_RUN=1 bash scripts/runners/run_13_table_s3_sensitivity.sh \
  "$run_dir/table-s3" "$run_dir/thresholds"
```

Use the actual Step 10 output directory if it belongs to another run.
Wait for Step 10 to complete before submitting the full Step 13 analysis.
The [Step 12 worker](../scripts/slurm/12_species_front_exposure.slurm.sh)
requests one CPU, 24 GB and four hours. The [Step 13 worker](../scripts/slurm/13_table_s3_sensitivity.slurm.sh)
requests one CPU, 2 GB and 15 minutes. These are initial requests.

Follow the [GRIT run guide](sensitivity-on-grit.md) for input checks and
authorized submissions. Each worker requires an unused destination and
records `input_files.csv` and `settings.txt` with its results. A direct R
call takes an existing empty directory. Use a different destination for
the regional-only run and the full Table S3 run.
