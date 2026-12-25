#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check the recorded sensitivity analyses
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Link the four GRIT stages to the original maps and area tables. Check
#    the thresholds, omissions and paired species estimates used in the paper.
#
#  Inputs
#    Saved summaries and run records for fronts-sensitivity-1237b03 and
#    fronts-analysis-106-1237b03. The individual maps stay on GRIT.
#
#  Outputs
#    Report differences to the console. Read all files in place.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_sensitivity_results.R
# ==============================================================================

source("R/recorded_inputs.R")

# --- 1) Verify the four stages and the files shared with the original run -----

run <- "fronts-sensitivity-1237b03"
records <- file.path("outputs/provenance", run)
tables <- file.path("outputs/tables/sensitivity", run)
stages <- c("thresholds", "species-sensitivity", "species-fronts", "table-s3")
revision <- "1237b03d11ebb11a37966cbc5d31604f7da262a1"
checks <- read.table(file.path(records, "SHA256SUMS"), colClasses = "character",
                     col.names = c("sha256", "path"))
stopifnot(nrow(checks) == 17, !anyDuplicated(checks$path))
verify_recorded_files(checks$path, checks$sha256)

# Read only the files covered by the inventory. Check the regional export
# and recompute the omissions from the corrected Step 07 areas below.
paths <- file.path(records, stages)
settings <- file.path(paths, "settings.txt")
inputs <- file.path(paths, "input_files.csv")
stopifnot(all(c(inputs, settings) %in% checks$path))
for (path in settings) {
  stopifnot(readLines(path, n = 1L) == paste("Analysis revision:", revision))
}
used <- lapply(inputs, read.csv)
original <- supplement_inputs(species = TRUE)
rasters <- read.csv(original[["rasters"]])
maps <- read.csv(original[["maps"]])
maps <- maps[endsWith(maps$path, ".tif"), ]
stopifnot(nrow(maps) == 106)
for (i in 1:3) {
  expected <- rasters
  if (i > 1L) expected <- rbind(expected, maps)
  observed <- used[[i]][endsWith(used[[i]]$path, ".tif"), ]
  files <- basename(observed$path)
  stopifnot(!anyDuplicated(files), setequal(files, basename(expected$path)),
            identical(observed$sha256[match(basename(expected$path), files)], expected$sha256))
}
for (name in c("exposure_distribution.csv", "input_files.csv")) {
  # Step 13 reads the Step 10 distribution and its original input record.
  path <- file.path(if (name == "input_files.csv") records else tables, stages[1], name)
  keep <- endsWith(used[[4]]$path, file.path(reference_run, stages[1], name))
  verify_recorded_files(path, used[[4]]$sha256[keep])
}
message("PASS  Nine tables, eight run records, original masks, count raster and 106 map hashes")

# --- 2) Reconstruct every cumulative threshold from the exact counts ----------

#' Read a recorded summary and check its expected number of rows
#' @param stage Directory of the completed GRIT stage.
#' @param name CSV filename.
#' @param rows Expected number of data rows.
#' @return The recorded summary, with undefined comparisons left missing.
read_summary <- function(stage, name, rows) {
  path <- file.path(tables, stage, name)
  stopifnot(path %in% checks$path)
  x <- read.csv(path, na.strings = "")
  stopifnot(nrow(x) == rows)
  x
}

#' Compare areas or percentages while retaining undefined ratios
#' @param x Observed values.
#' @param y Reference values in the same order.
#' @return TRUE when every pair agrees within the Step 10 tolerance.
agree <- function(x, y) {
  length(x) > 0 && length(x) == length(y) && identical(is.na(x), is.na(y)) &&
    all(abs(x - y) <= 1e-7 * pmax(1, abs(y)), na.rm = TRUE)
}

high <- read.csv(supplement_inputs()[["high"]])
exact <- read_summary("thresholds", "exposure_distribution.csv", 1320)
thresholds <- read_summary("thresholds", "exposure_thresholds.csv", 1290)
key <- paste(high$front_definition, high$latitude_band)
ratio <- "high_exposure_inside_to_outside_ratio"
for (i in seq_along(key)) {
  x <- exact[paste(exact$front_definition, exact$latitude_band) == key[i], ]
  y <- thresholds[paste(thresholds$front_definition, thresholds$latitude_band) == key[i], ]
  stopifnot(identical(x$exposed_species, 0:43), identical(y$minimum_exposed_species, 1:43),
            identical(which(y$figure_1_upper_class), 22L),
            agree(y$inside_to_outside_ratio[22], high[[ratio]][i]))
  for (field in c("inside_cells", "outside_cells", "inside_area_km2", "outside_area_km2")) {
    stopifnot(agree(y[[field]], rev(cumsum(rev(x[[field]][-1])))))
  }
}
message("PASS  All 43 thresholds for each of the 30 front and latitude comparisons")

# --- 3) Match the full cohort and check omissions with zero recorded effort ---

full <- read_summary("species-sensitivity", "full_cohort.csv", 60)
single <- read_summary("species-sensitivity", "species_leave_one_out.csv", 6360)
groups <- read_summary("species-sensitivity", "group_sensitivity.csv", 840)
weighted <- read_summary("table-s3", "area_weighted_threshold.csv", 30)
regional <- read_summary("table-s3", "leave_one_region_out.csv", 18)
local <- read.csv("outputs/tables/robustness/leave_one_region_out.csv")
stopifnot(isTRUE(all.equal(regional, local)))

# Recover the area-weighted cutoff from the native distribution independently.
source("R/roadmap_analysis.R")
source("R/table_s3.R")
stopifnot(isTRUE(all.equal(regional, leave_one_region_out(high), check.attributes = FALSE)))
blocks <- check_exposure_distribution(exact, read.csv(original[["area"]]), high)
rebuilt <- area_weighted_comparisons(blocks, high)
for (field in names(weighted)[-(1:2)]) stopifnot(agree(weighted[[field]], rebuilt[[field]]))
for (x in list(full[full$threshold_rule == "fixed", ], full[full$threshold_rule == "cohort", ])) {
  rows <- match(key, paste(x$front_definition, x$latitude_band))
  stopifnot(nrow(x) == 30, !anyNA(rows))
  for (field in names(high)[-(1:2)]) stopifnot(agree(x[[field]][rows], high[[field]]))
}
qc <- read.csv(original[["qc"]])
zero <- single[!single$positive_effort, ]
stopifnot(setequal(single$member, qc$scientific_name),
          setequal(zero$member, qc$scientific_name[qc$positive_cells == 0]),
          all(table(single$member, single$threshold_rule,
                    paste(single$front_definition, single$latitude_band)) == 1),
          all(zero$inside_high_area_change_km2 == 0), all(zero$outside_high_area_change_km2 == 0))
rows <- match(paste(zero$threshold_rule, zero$front_definition, zero$latitude_band),
              paste(full$threshold_rule, full$front_definition, full$latitude_band))
stopifnot(!anyNA(rows), agree(zero[[ratio]], full[[ratio]][rows]))

# All seabirds used BirdLife polygons. Selecting them gives the same
# cohort as omitting AquaX. Compare both directions under both rules.
for (rule in c("group_only", "omit_group")) {
  x <- groups[groups$comparison == rule, ]
  y <- groups[groups$comparison != rule, ]
  for (field in c(ratio, "inside_high_exposure_area_km2", "outside_high_exposure_area_km2")) {
    birds <- x[[field]][x$member == "BirdLife"]
    stopifnot(length(birds) == 60, agree(birds, x[[field]][x$member == "Seabirds"]),
              agree(birds, y[[field]][y$member == "AquaX"]))
  }
}
message("PASS  Full cohort, zero-effort omissions, source groups and both Table S3 checks")

# --- 4) Verify the paired range percentages and Figure S5 denominators --------

pairs <- read_summary("species-fronts", "species_front_exposure.csv", 318)
summary_by_group <- read_summary("species-fronts", "species_front_groups.csv", 18)
stopifnot(setequal(pairs$scientific_name, qc$scientific_name),
          all(table(pairs$scientific_name, pairs$front_definition) == 1))
for (zone in c("inside", "outside")) {
  area <- pairs[[paste0(zone, "_range_km2")]]
  exposed <- pairs[[paste0(zone, "_exposed_km2")]]
  stopifnot(agree(pairs[[paste0(zone, "_pct")]], 100 * exposed / ifelse(area > 0, area, NA_real_)))
}
stopifnot(agree(pairs$difference_pp, pairs$inside_pct - pairs$outside_pct))
for (i in seq_len(nrow(summary_by_group))) {
  group <- summary_by_group[i, ]
  keep <- pairs$front_definition == group$front_definition &
    (group$taxonomic_group == "All species" | pairs$taxonomic_group == group$taxonomic_group)
  difference <- pairs$difference_pp[keep & !is.na(pairs$difference_pp)]
  stopifnot(sum(keep) == group$mapped, length(difference) == group$paired,
            sum(keep & pairs$coverage != "both") == group$unpaired,
            sum(difference > 1e-10) == group$higher_inside,
            sum(difference < -1e-10) == group$higher_outside,
            sum(abs(difference) <= 1e-10) == group$equal,
            agree(median(difference), group$median_difference_pp))
}
message("PASS  Range percentages for 318 comparisons and all 18 group summaries")
