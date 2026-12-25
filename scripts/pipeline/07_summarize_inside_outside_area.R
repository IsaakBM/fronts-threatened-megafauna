#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Exposure inside and outside persistent fronts
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Compare ocean area and exposed-species richness globally and by latitude.
#    Use the union of both front types for the primary comparison. Repeat the
#    comparison separately for velocity and thermal fronts.
#
#  Inputs
#    Step 03 supplies front_masks.tif on the 0.05-degree grid.
#    Step 06 supplies species_exposure.tif on the same grid.
#
#  Outputs
#    area_stats_inside_outside_by_lat_band.csv
#    inside_outside_exposure_ratio_summary.csv
#    high_exposure_inside_outside_by_lat_band.csv
#    input_files.csv and settings.txt
#
#  Preview from the repository root (see docs/roadmap-analysis-on-grit.md)
#    DRY_RUN=1 bash scripts/runners/run_07_summarize_inside_outside_area.sh \
#      "$run_dir/tables" "$front_dir" "$run_dir/exposure"
# ==============================================================================

source("R/roadmap_analysis.R")
source("R/exposure_grid.R", local = TRUE)

# --- 1) Read the common analysis grid and check the mask order ----------------

args <- roadmap_args(c("OUTPUT_DIR", "FRONT_OUTPUT_DIR", "EXPOSURE_OUTPUT_DIR"))
outdir <- args[[1]]

mask_path <- file.path(args[[2]], "front_masks.tif")
exposure_path <- file.path(args[[3]], "species_exposure.tif")

if (nzchar(Sys.getenv("ROADMAP_RUN_DIR"))) {
  source("R/recorded_inputs.R", local = TRUE)
  verify_analysis_grid(exposure_path, mask_path)
}
masks <- roadmap_front_masks(mask_path)
exposure <- roadmap_raster(exposure_path)

# --- 2) Calculate ocean area and define the highest exposure class ------------

# Cell area varies with latitude. Excluding land here keeps it out of both
# the species-area sum and the ocean area used to calculate mean richness.
area <- terra::ifel(masks$ocean == 1, terra::cellSize(exposure, unit = "km"), NA)

# Figure 1 and this table use one global cutoff. Each positive ocean cell
# contributes one observation to the quantile, regardless of its area.
# Cells tied at the cutoff stay in the lower class.
ocean_exposure <- roadmap_positive_ocean_exposure(exposure, masks)
high_cutoff <- roadmap_exposure_quantiles(ocean_exposure)[[4]]

# Retain the area of qualifying cells in km². If there are no positive
# ocean cells, the high-exposure area is zero throughout the ocean.
high_area <- if (is.na(high_cutoff)) area * 0 else terra::ifel(exposure > high_cutoff, area, 0)

# Sum these layers separately so we can calculate proportions from areas
# and also report how many grid cells contributed to each zone.
metrics <- c(
  area,
  terra::ifel(exposure > 0, area, 0),
  exposure * area,
  terra::ifel(is.na(area), NA, 1),
  terra::ifel(is.na(area), NA, exposure > 0),
  high_area
)

names(metrics) <- c(
  "area_km2", "exposed_area_km2", "species_area_index",
  "ocean_cells", "exposed_cells", "high_exposure_area_km2"
)

# --- 3) Assign ocean cells to six latitude bands ------------------------------

latitude <- roadmap_latitude_bands(exposure)

# --- 4) Summarize each front definition by latitude band and zone -------------

summary <- do.call(rbind, lapply(
  c("union", "velocity", "thermal"), summarize_front,
  masks = masks, metrics = metrics, band_id = latitude$id, bands = latitude$regions
))

# --- 5) Check that each inside and outside pair accounts for the full ocean ---

global <- summary[summary$band == "global", ]
totals <- stats::aggregate(
  cbind(area_km2, exposed_area_km2, species_area_index,
        ocean_cells, exposed_cells, high_exposure_area_km2) ~ front,
  global, sum
)
expected <- terra::global(metrics, "sum", na.rm = TRUE)[[1]]

for (i in seq_len(nrow(totals))) {
  if (!isTRUE(all.equal(as.numeric(totals[i, -1]), expected, tolerance = 1e-8))) {
    stop("Global inside and outside totals do not match the ocean domain: ", totals$front[[i]])
  }
}

if (any(summary$high_exposure_area_km2 > summary$exposed_area_km2)) {
  stop("High-exposure area exceeds area with any exposure.")
}

# --- 6) Write the three tables and record the analytical settings -------------

# Calculate the upper-class shares before dropping their area column
# from the general summary. The two comparison tables use unrounded values.
high_summary <- roadmap_high_exposure_summary(summary, high_cutoff)
write.csv(high_summary, file.path(outdir, "high_exposure_inside_outside_by_lat_band.csv"),
          row.names = FALSE, na = "")

summary$high_exposure_area_km2 <- NULL
write.csv(summary, file.path(outdir, "area_stats_inside_outside_by_lat_band.csv"),
          row.names = FALSE)

ratios <- roadmap_exposure_ratios(summary)
write.csv(ratios, file.path(outdir, "inside_outside_exposure_ratio_summary.csv"),
          row.names = FALSE, na = "")

roadmap_record(outdir, c(
  "Denominator: square kilometers of ocean within each front zone and latitude band.",
  "Metrics: exposed ocean area divided by zone ocean area, and species-area sum divided by zone ocean area.",
  paste("High exposure: species count strictly above the global positive-ocean-cell Q75 of",
        high_cutoff, "(the Figure 1 upper-class threshold)."),
  "Ratios: inside divided by outside. Relative difference: 100 × (ratio − 1).",
  "Latitude thresholds: 23.5 and 60 degrees in both hemispheres."
), c(mask_path, exposure_path))
