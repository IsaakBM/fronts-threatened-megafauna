# ==============================================================================
#  Ocean Fronts Roadmap | Exposure distributions and thresholds
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Tabulate the ocean area at each exposed-species count. Use these
#    totals to compare all integer thresholds on the same ocean grid.
#
#  Inputs
#    Step 03 masks, Step 06 species counts and the latitude bands used in
#    Step 07. Source roadmap_analysis.R and exposure_grid.R first.
#
#  Outputs
#    Exact and cumulative area comparisons in memory.
# ==============================================================================

# --- 1) Sum ocean area by exposed-species count, latitude and front zone ------

#' Tabulate the full exposure distribution for one front definition
#'
#' Each count from zero to the global ocean maximum has a row in every
#' region, including counts absent from both zones.
#'
#' @param front Front layer name.
#' @param mask Binary front membership on the exposure grid.
#' @param exposure Step 06 exposed-species counts.
#' @param metrics Ocean area in km² and one per ocean cell, both NA on land.
#' @param latitude Band raster and pooled regions from roadmap_latitude_bands().
#' @param maximum Largest exposed-species count on the ocean grid.
#' @return Paired areas and cell frequencies by region and exact count.
roadmap_count_distribution <- function(front, mask, exposure, metrics, latitude, maximum) {
  # Give each of the twelve band and zone pairs a block of consecutive
  # IDs. The offset within the block is the exact species count.
  width <- maximum + 1L
  zone <- latitude$id * 2 + mask
  id <- terra::ifel(is.na(metrics$area_km2), NA, zone * width + exposure)
  sums <- terra::zonal(metrics, id, "sum", na.rm = TRUE)
  zone_id <- sums[[1]] %/% width
  count <- sums[[1]] %% width

  # Pool the component bands before dividing by either zone's ocean area.
  # A missing count within a zone contributes zero area and zero cells.
  pool <- function(bands, inside) {
    keep <- zone_id %in% (2 * bands + inside)
    values <- matrix(0, nrow = width, ncol = 2, dimnames = list(NULL, c("area_km2", "cells")))
    if (any(keep)) {
      totals <- rowsum(as.matrix(sums[keep, -1, drop = FALSE]), count[keep])
      values[as.integer(rownames(totals)) + 1L, ] <- totals
    }
    values
  }

  do.call(rbind, lapply(names(latitude$regions), function(band) {
    inside <- pool(latitude$regions[[band]], 1L)
    outside <- pool(latitude$regions[[band]], 0L)
    data.frame(
      front_definition = front, latitude_band = band, exposed_species = 0:maximum,
      inside_cells = inside[, "cells"], outside_cells = outside[, "cells"],
      inside_area_km2 = inside[, "area_km2"], outside_area_km2 = outside[, "area_km2"],
      inside_ocean_area_km2 = sum(inside[, "area_km2"]),
      outside_ocean_area_km2 = sum(outside[, "area_km2"])
    )
  }))
}

# --- 2) Compare the area shares at exact counts and above each threshold ------

#' Compare the prevalence of an exposure class inside and outside fronts
#'
#' @param x Paired areas at exact counts or minimum thresholds.
#' @return Input rows with percentages, differences and inside-to-outside ratios.
roadmap_area_contrasts <- function(x) {
  inside <- 100 * x$inside_area_km2 / ifelse(x$inside_ocean_area_km2 > 0,
                                             x$inside_ocean_area_km2, NA_real_)
  outside <- 100 * x$outside_area_km2 / ifelse(x$outside_ocean_area_km2 > 0,
                                               x$outside_ocean_area_km2, NA_real_)
  ratio <- inside / ifelse(outside > 0, outside, NA_real_)
  data.frame(x, inside_pct = inside, outside_pct = outside,
             difference_pp = inside - outside, inside_to_outside_ratio = ratio,
             relative_difference_pct = 100 * (ratio - 1))
}

#' Sum exact areas and cell counts from the largest count down
#'
#' @param x Exact counts for one front and latitude band.
#' @param cutoff Global 75th percentile among positive ocean cells.
#' @return One row for each inclusive threshold from one to the maximum.
roadmap_cumulative_area <- function(x, cutoff) {
  x <- x[order(x$exposed_species), ]
  stopifnot(identical(as.integer(x$exposed_species), seq_len(nrow(x)) - 1L))
  # At threshold one the numerator excludes cells with zero exposure.
  # The two denominator columns still contain those cells.
  x <- x[x$exposed_species > 0, ]
  for (field in c("inside_cells", "outside_cells", "inside_area_km2", "outside_area_km2")) {
    x[[field]] <- rev(cumsum(rev(x[[field]])))
  }
  names(x)[names(x) == "exposed_species"] <- "minimum_exposed_species"
  x$figure_1_upper_class <- x$minimum_exposed_species == floor(cutoff) + 1L
  x
}

# --- 3) Apply the same count classes to all fronts and regions ----------------

#' Calculate exact and cumulative comparisons on the Step 07 ocean domain
#'
#' @param exposure Exposed-species count raster.
#' @param masks Velocity, thermal, union and ocean layers from Step 03.
#' @return Exact frequencies, inclusive thresholds and positive-cell quartiles.
roadmap_thresholds <- function(exposure, masks) {
  positive <- roadmap_positive_ocean_exposure(exposure, masks)
  breaks <- roadmap_exposure_quantiles(positive)
  maximum <- if (is.na(breaks[5])) 0L else as.integer(breaks[5])
  latitude <- roadmap_latitude_bands(exposure)
  area <- terra::ifel(masks$ocean == 1, terra::cellSize(exposure, unit = "km"), NA)
  metrics <- c(area, terra::ifel(is.na(area), NA, 1))
  names(metrics) <- c("area_km2", "cells")

  exact <- do.call(rbind, lapply(c("union", "velocity", "thermal"), function(front) {
    roadmap_count_distribution(front, masks[[front]], exposure, metrics, latitude, maximum)
  }))
  # Assign group numbers in the same order as the exact distributions.
  key <- paste(exact$front_definition, exact$latitude_band)
  by_region <- split(exact, match(key, unique(key)))
  cumulative <- do.call(rbind, lapply(by_region, roadmap_cumulative_area, cutoff = breaks[4]))
  list(distribution = roadmap_area_contrasts(exact),
       thresholds = roadmap_area_contrasts(cumulative), breaks = breaks)
}
