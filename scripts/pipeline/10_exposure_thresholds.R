#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Exposure across species-count thresholds
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Compare the area at each exposed-species count and at or above
#    each positive integer threshold inside and outside persistent fronts.
#
#  Inputs
#    Step 03 front and ocean masks, Step 06 exposure counts and the saved
#    area tables and input records for fronts-analysis-106-f0cd107.
#
#  Outputs
#    exposure_distribution.csv, exposure_thresholds.csv, input_files.csv
#    and settings.txt in a separate, empty output directory.
#
#  Run from the repository root
#    Rscript --vanilla scripts/pipeline/10_exposure_thresholds.R \
#      "$outdir" "$front_dir" "$exposure_dir"
# ==============================================================================

source("R/roadmap_analysis.R")
source("R/exposure_grid.R", local = TRUE)
source("R/exposure_thresholds.R", local = TRUE)

# --- 1) Verify the saved tables and the original two raster inputs ------------

args <- roadmap_args(c("OUTPUT_DIR", "FRONT_OUTPUT_DIR", "EXPOSURE_OUTPUT_DIR"))
outdir <- args[[1]]
rasters <- c(file.path(args[[2]], "front_masks.tif"),
             file.path(args[[3]], "species_exposure.tif"))

source("R/recorded_inputs.R", local = TRUE)
run <- run_id
tables <- analysis_inputs(c("rasters", "area", "high"))
inventory <- read.csv(tables[1])
verify_recorded_files(rasters, inventory$sha256[match(basename(rasters), basename(inventory$path))])

# --- 2) Count cells and sum their area at every exposure level ----------------

masks <- roadmap_front_masks(rasters[1])
exposure <- roadmap_raster(rasters[2])
result <- roadmap_thresholds(exposure, masks)
exact <- result$distribution
thresholds <- result$thresholds
cutoff <- result$breaks[4]

# --- 3) Reconcile the complete distribution with the Step 07 totals -----------

# The area of all cells with one or more exposed species must reproduce
# the original coverage. Weighting each exact area by its species count
# must recover the original species-area index.
area <- read.csv(tables[2])
high <- read.csv(tables[3])
any_exposure <- thresholds[thresholds$minimum_exposed_species == 1, ]
upper <- thresholds[thresholds$figure_1_upper_class, ]
key <- paste(any_exposure$front_definition, any_exposure$latitude_band)
exact_key <- paste(exact$front_definition, exact$latitude_band)
stopifnot(
  length(key) == 30, !anyDuplicated(key), nrow(upper) == length(key),
  identical(key, paste(upper$front_definition, upper$latitude_band)),
  all(high$upper_quartile_cutoff == cutoff),
  all(high$minimum_high_exposure_species == floor(cutoff) + 1)
)
high <- high[match(key, paste(high$front_definition, high$latitude_band)), ]

# Area sums can differ slightly when accumulated in a different order.
# Check each pair separately so large regions cannot hide a local error.
#' Compare area summaries while preserving undefined ratios
#' @param x Reconstructed values.
#' @param y Recorded Step 07 values in matching order.
#' @return TRUE if missing values agree and each difference is within tolerance.
agree <- function(x, y) {
  length(x) == length(y) && all(is.na(x) == is.na(y)) &&
    all(abs(x - y) <= 1e-7 * pmax(1, abs(y)), na.rm = TRUE)
}

for (zone in c("inside", "outside")) {
  original <- area[area$zone == zone, ]
  original <- original[match(key, paste(original$front, original$band)), ]
  km2 <- exact[[paste0(zone, "_area_km2")]]
  cells <- exact[[paste0(zone, "_cells")]]
  total <- rowsum(cbind(cells, index = km2 * exact$exposed_species), exact_key)[key, ]
  stopifnot(
    all(total[, "cells"] == original$ocean_cells),
    all(any_exposure[[paste0(zone, "_cells")]] == original$exposed_cells),
    agree(total[, "index"], original$species_area_index),
    agree(any_exposure[[paste0(zone, "_ocean_area_km2")]], original$area_km2),
    agree(any_exposure[[paste0(zone, "_area_km2")]], original$exposed_area_km2),
    agree(upper[[paste0(zone, "_area_km2")]], high[[paste0(zone, "_high_exposure_area_km2")]]),
    agree(upper[[paste0(zone, "_pct")]], high[[paste0(zone, "_ocean_area_high_exposure_pct")]])
  )
}
stopifnot(agree(upper$inside_to_outside_ratio, high$high_exposure_inside_to_outside_ratio))
message("PASS  Step 07 coverage, species-area totals and Figure 1 upper class")

# --- 4) Write the full distribution and the inclusive threshold comparisons ---

write.csv(exact, file.path(outdir, "exposure_distribution.csv"), row.names = FALSE, na = "")
write.csv(thresholds, file.path(outdir, "exposure_thresholds.csv"), row.names = FALSE, na = "")
roadmap_record(outdir, c(
  paste("Reference run:", run),
  "Denominator: all ocean area within each zone and latitude band, including zero exposure.",
  "Distribution: exactly k exposed species. Threshold: at least k exposed species.",
  paste("Global positive ocean-cell quartile breaks:", paste(result$breaks, collapse = ", ")),
  paste("Figure 1 upper class: at least", floor(cutoff) + 1, "exposed species."),
  "Ratios: inside divided by outside. An undefined ratio is blank."
), c(rasters, tables))
