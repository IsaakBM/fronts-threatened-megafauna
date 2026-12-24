# Sensitivity analyses on GRIT

Steps 10 and 11 reuse the [recorded full-paper inputs](full_paper_data_handoff.md).
They can run independently. Neither requires a rebuild of Steps 03, 06 or 07.
Run the launchers from the analysis checkout. Both default to a preview.

| Stage | Additional inputs beyond masks and counts | Initial Slurm request |
| --- | --- | --- |
| [10. Exposure thresholds](exposure_thresholds.md) | Saved area tables in this checkout | 1 CPU, 16 GB, 2 hours |
| [11. Species and groups](species_sensitivity.md) | 106 reviewed species maps and three data-prep tables | 1 CPU, 24 GB, 4 hours |

The requests follow Steps 07 and 06 respectively. Check elapsed time and
peak memory after the first full runs. Both stages use R with `terra`,
`sf` and `digest`.

## 1. Check the launchers and calculations locally

```bash
bash tests/check_sensitivity_launchers.sh
Rscript --vanilla tests/check_results.R
Rscript --vanilla tests/check_exposure_thresholds.R
Rscript --vanilla tests/check_species_sensitivity.R
```

The [launcher test](../tests/check_sensitivity_launchers.sh) compares the
preview with the worker arguments and resource requests. It uses temporary
paths and stops before running R or contacting Slurm. The R checks verify
the recorded results and run the two sensitivity analyses on synthetic grids.

## 2. Set the input and output paths

```bash
run_root=/home/sandbox-sparc/fronts-threatened-megafauna-data/runs
prep=/home/sandbox-sparc/fronts-threatened-megafauna-data-prep
front_dir="$run_root/fronts-analysis-pilot-acfe337/fronts"
exposure_dir="$run_root/fronts-analysis-106-f0cd107/exposure"
overlap_dir="$prep/outputs/species_gfw_overlap"
metadata_dir="$prep/outputs/sensitivity_inputs"
run_dir="$run_root/fronts-sensitivity-$(git rev-parse --short HEAD)"
```

The original masks came from the pilot. The exposure raster came from
the 106-species run. Keep the original `species_gfw_overlap` directory for
Step 11. The [run records](../outputs/provenance/fronts-analysis-106-f0cd107/)
identify the expected files and checksums.

Choose an unused `run_dir` suffix when repeating a revision. Leave the
two final output directories absent. The shared worker creates a temporary
directory for R and publishes it after the stage succeeds.

## 3. Verify the data-prep tables for Step 11

The data-prep checkout ignores generated outputs. Make the three verified
CSVs available together under `metadata_dir`. To regenerate them in a new
directory, use the corrected workbook and the data-prep script
`scripts/pipeline/prepare_sensitivity_species.R` with `readxl` and `digest`.
The second argument points to this analysis checkout.

```bash
analysis_dir="$PWD"
( cd "$prep" && Rscript --vanilla scripts/pipeline/prepare_sensitivity_species.R \
    "$metadata_dir" "$analysis_dir" )
```

Skip regeneration if the tables are already present. Check the three files
against the [recorded hashes](../config/sensitivity-inputs.sha256) from
the analysis checkout on GRIT.

```bash
checks="$PWD/config/sensitivity-inputs.sha256"
( cd "$metadata_dir" && sha256sum -c "$checks" )
```

The expected files are `input_files.csv`, `sensitivity_groups.csv` and
`sensitivity_species.csv`. On macOS use `shasum -a 256 -c "$checks"` in
the metadata directory. Step 10 can proceed independently of these files.

## 4. Preview each stage

```bash
DRY_RUN=1 bash scripts/runners/run_10_exposure_thresholds.sh \
  "$run_dir/thresholds" "$front_dir" "$exposure_dir"

DRY_RUN=1 bash scripts/runners/run_11_species_sensitivity.sh \
  "$run_dir/species-sensitivity" "$front_dir" "$exposure_dir" \
  "$overlap_dir" "$metadata_dir"
```

A preview prints the revision, paths, scratch fallback and Slurm command.
It works offline and does not verify that the GRIT files are present. Each
R stage verifies the required inputs before calculating the comparisons.

For an authorized submission, change `DRY_RUN=1` to `DRY_RUN=0` on the
selected launcher. The [shared runner](../scripts/runners/analysis_job.sh)
requires a clean analysis checkout and an unused destination. The
[worker](../scripts/slurm/analysis_job.sh) checks the revision again,
reserves the destination and uses `SLURM_TMPDIR` or `ROADMAP_SCRATCH_ROOT`.
See the [GRIT run guide](roadmap-analysis-on-grit.md) for node exclusions.

## 5. Check the completed runs

Look under `logs/` for each stage name and job ID. Each completed directory
also contains `input_files.csv` and `settings.txt`. Keep these records with
the results.

| Directory | Table | Expected data rows |
| --- | --- | ---: |
| `thresholds/` | `exposure_distribution.csv` | 1,320 |
| `thresholds/` | `exposure_thresholds.csv` | 1,290 |
| `species-sensitivity/` | `full_cohort.csv` | 60 |
| `species-sensitivity/` | `species_leave_one_out.csv` | 6,360 |
| `species-sensitivity/` | `group_sensitivity.csv` | 840 |

For the global union, the Step 10 row at 24 species and the Step 11 fixed
full-cohort row should both reproduce the recorded inside-to-outside ratio
of 1.598653. The Step 11 omissions of the four zero-effort species should
leave high-exposure areas unchanged. Keep the results separate from the
original run and manuscript tables.
