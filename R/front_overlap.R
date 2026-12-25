# ==============================================================================
#  Ocean Fronts Roadmap | Check persistent front overlap for Figure S1
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Assign each ocean cell to one of four front combinations. Compare
#    the native cell counts and areas with the saved latitude summaries.
#
#  Inputs
#    The four Step 03 masks and front_overlap_by_latitude.csv.
#    Source exposure_grid.R for the Step 07 latitude bands.
#
#  Outputs
#    A temporary display layer and the verified ocean area rows.
# ==============================================================================

# --- 1) Separate front combinations before projecting the grid ---------------

#' Identify exclusive front classes and retain the original land exclusion
#' @param cells Matrix of mask values for one block of rows.
#' @return Class 0 for neither, 1 for velocity, 2 for thermal, 3 for both
#'   and 4 for cells excluded from the ocean denominator.
front_overlap_class <- function(cells) {
  velocity <- cells[, "velocity"]
  thermal <- cells[, "thermal"]
  ocean <- cells[, "ocean"]
  stopifnot(all(velocity %in% 0:1), all(thermal %in% 0:1), all(ocean %in% 0:1))
  zone <- velocity + 2L * thermal
  if (!all((zone > 0) == cells[, "union"])) stop("Front membership differs from the union.")
  zone[ocean == 0] <- 4L
  zone
}

# --- 2) Compare each ocean class with the saved counts and areas --------------

#' Verify all four classes in the six hemispheric bands and their pooled regions
#' @param masks Velocity, thermal, combined and ocean layers from Step 03.
#' @param reference Recorded partition of the inside and outside areas.
#' @return A display raster and the original area rows for all ten regions.
front_overlap_grid <- function(masks, reference) {
  zones <- c("neither", "velocity_only", "thermal_only", "both")
  latitude <- roadmap_latitude_bands(masks[[1]])
  area <- terra::cellSize(masks[[1]], unit = "km")
  grid <- c(masks, latitude$id, area)
  names(grid) <- c(names(masks), "band", "km2")
  totals <- matrix(0, nrow = 24, ncol = 2)
  display <- terra::rast(masks[[1]])
  terra::readStart(grid)
  on.exit(terra::readStop(grid), add = TRUE)
  terra::writeStart(display, tempfile(fileext = ".tif"), datatype = "INT1U")
  for (row in seq.int(1L, terra::nrow(grid), by = 32L)) {
    n <- min(32L, terra::nrow(grid) - row + 1L)
    cells <- terra::readValues(grid, row = row, nrows = n, mat = TRUE)
    zone <- front_overlap_class(cells)
    terra::writeValues(display, zone, row, n)

    # Reserve four consecutive bins per band. Land and partial coastal
    # cells appear in the display only and never enter the area check.
    keep <- zone != 4L
    if (!any(keep)) next
    bin <- 4L * (cells[keep, "band"] - 1L) + zone[keep] + 1L
    sums <- rowsum(cbind(cells = 1, area = cells[keep, "km2"]), bin, reorder = FALSE)
    index <- as.integer(rownames(sums))
    totals[index, ] <- totals[index, ] + sums
  }
  display <- terra::writeStop(display)

  # The reference partition uses differences of saved areas. Allow the
  # same small summation differences as in the threshold comparisons.
  fields <- c("latitude_band", "front_zone", "ocean_cells", "ocean_area_km2")
  recorded <- reference[fields]
  stopifnot(nrow(recorded) == 40, !anyDuplicated(recorded[1:2]))
  for (band in names(latitude$regions)) {
    rows <- recorded[recorded$latitude_band == band, ]
    stopifnot(setequal(rows$front_zone, zones))
    for (i in seq_along(zones)) {
      bins <- 4L * (latitude$regions[[band]] - 1L) + i
      observed <- colSums(totals[bins, , drop = FALSE])
      expected <- rows[rows$front_zone == zones[i], ]
      if (observed[1] != expected$ocean_cells ||
          abs(observed[2] - expected$ocean_area_km2) > 1e-7 * max(1, expected$ocean_area_km2)) {
        stop("Front totals differ for ", band, " / ", zones[i])
      }
    }
  }
  list(display = display, areas = recorded)
}
