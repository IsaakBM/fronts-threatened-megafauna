#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Geographic and threshold checks for Table S3
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Omit each hemispheric latitude band at the original cutoff. Separately,
#    weight the global 75th percentile of positive counts by ocean area.
#
#  Inputs
#    Step 07 reference tables and the Step 10 output directory. Supply
#    --regions-only to run the geographic comparison before Step 10.
#
#  Outputs
#    leave_one_region_out.csv, area_weighted_threshold.csv in a full run,
#    input_files.csv and settings.txt in a separate empty directory.
#
#  Preview from the repository root (see docs/supplement-analyses.md)
#    DRY_RUN=1 bash scripts/runners/run_13_table_s3_sensitivity.sh \
#      "$run_dir/table-s3" "$run_dir/thresholds"
# ==============================================================================

source("R/roadmap_analysis.R")
source("R/recorded_inputs.R", local = TRUE)
source("R/table_s3.R", local = TRUE)

# --- 1) Check the original threshold and omit one region at a time ------------

args <- roadmap_args(c("OUTPUT_DIR", "STEP_10_DIR|--regions-only"))
outdir <- args[[1]]
regions_only <- args[[2]] == "--regions-only"
tables <- supplement_inputs()
high <- read.csv(tables[["high"]])
minimum <- high_minimum(high)
regional <- leave_one_region_out(high)
stopifnot(nrow(regional) == 18)
message("PASS  The six hemispheric bands recover the original global areas")

# --- 2) Verify the Step 10 inputs and calculate the area-weighted threshold ---

products <- list(leave_one_region_out = regional)
paths <- tables
settings <- c(
  paste("Reference run:", run_id),
  paste("Omit one of six hemispheric bands. Fixed minimum:", minimum),
  "Denominator: all retained ocean area in each zone. Undefined ratios are blank."
)
if (!regions_only) {
  distribution <- file.path(args[[2]], "exposure_distribution.csv")
  inventory <- file.path(args[[2]], "input_files.csv")
  if (active_run) {
    stopifnot(normalizePath(args[[2]]) == normalizePath(file.path(run_dir, "thresholds")))
    verify_stage(c(distribution, inventory))
  }
  used <- read.csv(inventory)
  original <- read.csv(tables[["rasters"]])
  # A relocated run can have different paths. Match each raster by
  # basename and checksum before reading its frequency table.
  stopifnot(!anyDuplicated(basename(used$path)),
            identical(original$sha256, used$sha256[match(basename(original$path),
                                                         basename(used$path))]))
  verify_recorded_files(tables, used$sha256[match(basename(tables), basename(used$path))])
  exact <- read.csv(distribution)
  blocks <- check_exposure_distribution(exact, read.csv(tables[["area"]]), high)
  weighted <- area_weighted_comparisons(blocks, high)
  products$area_weighted_threshold <- weighted
  paths <- c(paths, distribution, inventory)
  settings <- c(settings,
    "Area-weighted Q75: first count reaching 75% of positive ocean area globally.",
    paste("High exposure: strictly above", unique(weighted$upper_quartile_cutoff),
          "species in every front definition and band."))
  message("PASS  Exact counts recover the Step 07 coverage, species-area and high-exposure totals")
} else {
  settings <- c(settings, "Regional comparison only. No Step 10 distribution supplied.")
}

# --- 3) Save the new estimates separately from the original area tables -------

for (name in names(products)) {
  write.csv(products[[name]], file.path(outdir, paste0(name, ".csv")), row.names = FALSE, na = "")
}
roadmap_record(outdir, settings, paths)
