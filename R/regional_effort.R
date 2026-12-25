# ==============================================================================
#  Ocean Fronts Roadmap | Regional fishing effort for Figure S3
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Check the six original overlap maps before drawing the regional panels.
#    Retain zero recorded effort within range and missing cells outside it.
#
#  Inputs
#    One species map and its Step 06 counts before the ocean mask.
#
#  Outputs
#    A matrix of fishing hours for display and the geographic extent.
# ==============================================================================

# --- 1) Read each range in strips and keep the date line inside the map -------

#' Prepare a regional view of the complete mapped range
#'
#' Keep the largest value when several cells share a display pixel.
#' Check both counts on the original grid, before grouping any cells.
#'
#' @param map Single layer of cumulative hours on the global grid.
#' @param centre Longitude and latitude of the map centre in degrees.
#' @param span North to south extent in degrees.
#' @param block Number of original rows and columns per display pixel.
#' @param counts One row with the recorded range and positive cell counts.
#' @return Display matrix and longitude and latitude limits.
regional_effort <- function(map, centre, span, block, counts) {
  step <- terra::res(map)[1]
  stopifnot(terra::nlyr(map) == 1, terra::res(map)[2] == step,
            block >= 1, block == as.integer(block), span > 0)

  # Match the 78 x 48 mm frame at the central latitude. Snap the
  # edges to the native grid so no cell is split between pixels.
  height <- ceiling(span / (step * block))
  width <- round(height * 78 / 48 / cos(centre[2] * pi / 180))
  size <- c(width, height) * block
  lower <- round(centre / step - size / 2) * step
  upper <- lower + size * step
  display <- rep(NA_real_, width * height)
  in_range <- positive <- 0L

  terra::readStart(map)
  on.exit(terra::readStop(map))
  for (row in seq(1, terra::nrow(map), by = 60)) {
    rows <- min(60, terra::nrow(map) - row + 1)
    hours <- terra::readValues(map, row = row, nrows = rows)
    keep <- which(!is.na(hours))
    if (!length(keep)) next
    hours <- hours[keep]
    if (any(!is.finite(hours) | hours < 0)) stop("Invalid fishing hours.")
    in_range <- in_range + length(hours)
    positive <- positive + sum(hours > 0)

    xy <- terra::xyFromCell(map, keep + (row - 1) * terra::ncol(map))
    lon <- (xy[, 1] - centre[1] + 180) %% 360 + centre[1] - 180
    x <- floor((lon - lower[1]) / (step * block))
    y <- floor((upper[2] - xy[, 2]) / (step * block))
    if (any(x < 0 | x >= width | y < 0 | y >= height)) {
      stop("The regional frame excludes part of the mapped range.")
    }

    # A display row may straddle two strips. Keep the maximum from both.
    pixel <- 1L + y * width + x
    if (block > 1L) {
      index <- order(hours, decreasing = TRUE)
      index <- index[!duplicated(pixel[index])]
      hours <- hours[index]
      pixel <- pixel[index]
    }
    display[pixel] <- pmax(display[pixel], hours, na.rm = TRUE)
  }
  if (in_range != counts$range_cells || positive != counts$positive_cells) {
    stop("Native cell counts differ from Step 06.")
  }
  list(hours = matrix(display, nrow = height, byrow = TRUE),
       lon = c(lower[1], upper[1]), lat = c(lower[2], upper[2]))
}

# --- 2) Use the same scale for positive hours as the fishing effort atlas -----

#' Assign colours to the three types of cells in a regional view
#' @param hours Display matrix with zero, positive and missing values.
#' @param palette Colours for 0.01 to 10,000 hours on the log10 scale.
#' @param zero Colour for in-range cells with no recorded fishing effort.
#' @return Colour matrix with a transparent background outside the range.
effort_colours <- function(hours, palette, zero) {
  colours <- matrix("transparent", nrow(hours), ncol(hours))
  colours[which(hours == 0)] <- zero
  positive <- which(hours > 0)
  fraction <- (log10(hours[positive]) + 2) / 6
  index <- 1L + floor(pmin(1, pmax(0, fraction)) * (length(palette) - 1L))
  colours[positive] <- palette[index]
  colours
}
