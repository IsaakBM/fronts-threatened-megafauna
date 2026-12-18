#!/usr/bin/env Rscript
# ==============================================================================
# Ocean Fronts Roadmap | Summarize exposure inside and outside persistent fronts
#
# Author: Isaac Brito-Morales
#
# Purpose
#   Use ocean cell areas to compare mean exposure, coverage, and high-exposure
#   area globally and by latitude band.
#   Report the combined fronts and the two individual front definitions.
# ==============================================================================

source("R/roadmap_analysis.R")

# --- 1) Read the classified grid and mask land explicitly ------------------------
args <- roadmap_args(c("OUTPUT_DIR", "FRONT_OUTPUT_DIR", "EXPOSURE_OUTPUT_DIR"))
outdir <- args[[1]]
mask_path <- file.path(args[[2]], "front_masks.tif")
exposure_path <- file.path(args[[3]], "species_exposure.tif")
masks <- roadmap_raster(mask_path, 4L)
if (!identical(names(masks), c("velocity", "thermal", "union", "ocean"))) {
  stop("Expected velocity, thermal, union, and ocean mask layers.")
}
exposure <- roadmap_raster(exposure_path)
area <- terra::ifel(masks$ocean == 1, terra::cellSize(exposure, unit = "km"), NA)
ocean_exposure <- terra::ifel(masks$ocean == 1 & exposure > 0, exposure, NA)
high_cutoff <- roadmap_exposure_quantiles(ocean_exposure)[[4]]
high_area <- if (is.na(high_cutoff)) area * 0 else terra::ifel(exposure > high_cutoff, area, 0)
metrics <- c(area, terra::ifel(exposure > 0, area, 0), exposure * area,
             terra::ifel(is.na(area), NA, 1), terra::ifel(is.na(area), NA, exposure > 0),
             high_area)
names(metrics) <- c("area_km2", "exposed_area_km2", "species_area_index",
                    "ocean_cells", "exposed_cells", "high_exposure_area_km2")

# --- 2) Assign latitude bands and summarize ocean cells -------------------------
latitude <- terra::init(exposure, "y")
band_id <- terra::ifel(latitude < -60, 1,
  terra::ifel(latitude < -23.5, 2, terra::ifel(latitude < 0, 3,
    terra::ifel(latitude <= 23.5, 4, terra::ifel(latitude <= 60, 5, 6)))))
bands <- list(global = 1:6, tropics = 3:4, tropics_north = 4, tropics_south = 3,
              temperate = c(2, 5), temperate_north = 5, temperate_south = 2,
              polar = c(1, 6), polar_north = 6, polar_south = 1)

#' Summarize one front definition by zone and latitude band
#' @param front Front mask layer name.
#' @return A table with totals and ratios calculated from unrounded values.
summarize_front <- function(front) {
  zone_id <- band_id * 2 + masks[[front]]
  zones <- terra::zonal(metrics, zone_id, "sum", na.rm = TRUE)
  names(zones)[[1]] <- "zone_id"
  do.call(rbind, lapply(names(bands), function(band) {
    do.call(rbind, lapply(c(1L, 0L), function(inside) {
      rows <- zones$zone_id %in% (bands[[band]] * 2 + inside)
      sums <- colSums(zones[rows, -1, drop = FALSE], na.rm = TRUE)
      data.frame(front = front, band = band, zone = c("outside", "inside")[inside + 1L],
                 as.list(sums),
                 proportion_ocean_area_exposed = if (sums[["area_km2"]] > 0) {
                   sums[["exposed_area_km2"]] / sums[["area_km2"]]
                 } else NA_real_,
                 area_weighted_mean_exposed_species = if (sums[["area_km2"]] > 0) {
                   sums[["species_area_index"]] / sums[["area_km2"]]
                 } else NA_real_,
                 mean_exposed_species_in_occupied_area = if (sums[["exposed_area_km2"]] > 0) {
                   sums[["species_area_index"]] / sums[["exposed_area_km2"]]
                 } else NA_real_,
                 proportion_ocean_cells_exposed = if (sums[["ocean_cells"]] > 0) {
                   sums[["exposed_cells"]] / sums[["ocean_cells"]]
                 } else NA_real_)
    }))
  }))
}

# --- 3) Check global totals and write the tables ---------------------------------
summary <- do.call(rbind, lapply(c("union", "velocity", "thermal"), summarize_front))
global <- summary[summary$band == "global", ]
totals <- stats::aggregate(cbind(area_km2, exposed_area_km2, species_area_index,
                                ocean_cells, exposed_cells, high_exposure_area_km2) ~ front, global, sum)
expected <- terra::global(metrics, "sum", na.rm = TRUE)[[1]]
for (i in seq_len(nrow(totals))) {
  if (!isTRUE(all.equal(as.numeric(totals[i, -1]), expected, tolerance = 1e-8))) {
    stop("Global inside and outside totals do not match the ocean domain: ", totals$front[[i]])
  }
}
if (any(summary$high_exposure_area_km2 > summary$exposed_area_km2)) {
  stop("High-exposure area exceeds area with any exposure.")
}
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
