# ==============================================================================
#  Ocean Fronts Roadmap | Fishing exposure within each species range
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Measure the fraction of each mapped ocean range with positive fishing
#    effort inside and outside persistent fronts for Figure S5.
#
#  Inputs
#    Step 03 masks, Step 06 counts and one fishing-effort map per species.
#    Source roadmap_analysis.R and exposure_grid.R first.
#
#  Outputs
#    Range and exposure totals, paired species estimates and summaries by
#    taxonomic group. The pipeline script writes the tables.
# ==============================================================================

# --- 1) Sum mapped and exposed ocean area for each species --------------------

#' Accumulate cell counts and areas in four mutually exclusive front zones
#'
#' A finite zero belongs to the mapped range. NoData lies outside it.
#' Verify the full Step 06 grid before applying the common ocean mask.
#'
#' @param layers Fishing-effort rasters in the order of the species table.
#' @param exposure Step 06 count raster.
#' @param masks Step 03 velocity, thermal, union and ocean layers.
#' @return Four matrices with species in columns, and the Step 06 cell checks.
species_front_totals <- function(layers, exposure, masks) {
  stack <- do.call(c, layers)
  grid <- c(exposure, masks, terra::cellSize(exposure, unit = "km"))
  names(grid) <- c("count", "velocity", "thermal", "union", "ocean", "km2")
  n <- length(layers)
  positive <- zero <- numeric(n)
  range_cells <- exposed_cells <- range_km2 <- exposed_km2 <- matrix(0, 4, n)

  terra::readStart(stack)
  on.exit(terra::readStop(stack), add = TRUE)
  terra::readStart(grid)
  on.exit(terra::readStop(grid), add = TRUE)

  for (row in seq.int(1L, terra::nrow(grid), by = 32L)) {
    nrows <- min(32L, terra::nrow(grid) - row + 1L)
    hours <- terra::readValues(stack, row = row, nrows = nrows, mat = TRUE)
    cells <- terra::readValues(grid, row = row, nrows = nrows, mat = TRUE)
    if (any(is.infinite(hours) | hours < 0, na.rm = TRUE)) {
      stop("Invalid fishing hours near row ", row)
    }
    mapped <- !is.na(hours)
    exposed <- mapped & hours > 0
    if (!all(rowSums(exposed) == cells[, "count"])) {
      stop("Species maps differ from Step 06 near row ", row)
    }
    positive <- positive + colSums(exposed)
    zero <- zero + colSums(hours == 0, na.rm = TRUE)

    ocean <- cells[, "ocean"] == 1
    if (!any(ocean)) next
    mapped <- mapped[ocean, , drop = FALSE]
    exposed <- exposed[ocean, , drop = FALSE]
    km2 <- cells[ocean, "km2"]

    # Rows 1 to 4 represent neither front, velocity only, thermal only
    # and both. Some row blocks contain only a subset of these zones.
    zone <- 1L + cells[ocean, "velocity"] + 2L * cells[ocean, "thermal"]
    stopifnot(all((zone > 1L) == cells[ocean, "union"]), all(is.finite(km2) & km2 > 0))
    rows <- sort(unique(zone))
    range_cells[rows, ] <- range_cells[rows, ] + rowsum(mapped * 1L, zone)
    exposed_cells[rows, ] <- exposed_cells[rows, ] + rowsum(exposed * 1L, zone)
    range_km2[rows, ] <- range_km2[rows, ] + rowsum(mapped * km2, zone)
    exposed_km2[rows, ] <- exposed_km2[rows, ] + rowsum(exposed * km2, zone)
  }

  list(range_cells = range_cells, exposed_cells = exposed_cells,
       range_km2 = range_km2, exposed_km2 = exposed_km2,
       positive_cells = positive, zero_effort_range_cells = zero)
}

# --- 2) Compare the exposed share of each range on both sides of the front ----

#' Pair range and exposure estimates under the three front definitions
#'
#' @param totals Output from species_front_totals().
#' @param species Mapped species in raster order with taxonomy and range source.
#' @return One row for each species and front definition.
species_front_comparisons <- function(totals, species) {
  zones <- list(union = 2:4, velocity = c(2, 4), thermal = c(3, 4))
  do.call(rbind, lapply(names(zones), function(front) {
    inside <- zones[[front]]
    outside <- setdiff(1:4, inside)
    x <- data.frame(
      front_definition = front, species,
      inside_range_cells = colSums(totals$range_cells[inside, , drop = FALSE]),
      outside_range_cells = colSums(totals$range_cells[outside, , drop = FALSE]),
      inside_exposed_cells = colSums(totals$exposed_cells[inside, , drop = FALSE]),
      outside_exposed_cells = colSums(totals$exposed_cells[outside, , drop = FALSE]),
      inside_range_km2 = colSums(totals$range_km2[inside, , drop = FALSE]),
      outside_range_km2 = colSums(totals$range_km2[outside, , drop = FALSE]),
      inside_exposed_km2 = colSums(totals$exposed_km2[inside, , drop = FALSE]),
      outside_exposed_km2 = colSums(totals$exposed_km2[outside, , drop = FALSE])
    )
    # No mapped ocean area on one side leaves that percentage undefined.
    # Retain the other estimate. A zero outside percentage still allows
    # a difference in percentage points when both sides have range area.
    a <- x$inside_range_km2
    b <- x$outside_range_km2
    x$coverage <- ifelse(a > 0 & b > 0, "both", ifelse(a > 0, "inside_only",
                         ifelse(b > 0, "outside_only", "no_ocean_range")))
    x$positive_ocean_effort <- ifelse(a + b > 0, x$inside_exposed_cells +
                                      x$outside_exposed_cells > 0, NA)
    x$range_inside_pct <- 100 * a / ifelse(a + b > 0, a + b, NA_real_)
    x$inside_pct <- 100 * x$inside_exposed_km2 / ifelse(a > 0, a, NA_real_)
    x$outside_pct <- 100 * x$outside_exposed_km2 / ifelse(b > 0, b, NA_real_)
    x$difference_pp <- x$inside_pct - x$outside_pct
    x$inside_to_outside_ratio <- x$inside_pct / ifelse(x$outside_pct > 0, x$outside_pct, NA_real_)
    x
  }))
}

# --- 3) Summarize paired differences by taxonomic group -----------------------

#' Count directions of the differences and retain the comparison denominators
#' @param x Species comparisons for all front definitions.
#' @return Each taxonomic group and the full cohort, with equal weight per species.
species_front_groups <- function(x) {
  do.call(rbind, lapply(unique(x$front_definition), function(front) {
    rows <- x[x$front_definition == front, ]
    do.call(rbind, lapply(c("All species", unique(rows$taxonomic_group)), function(group) {
      z <- rows[group == "All species" | rows$taxonomic_group == group, ]
      difference <- z$difference_pp[z$coverage == "both"]
      # Treat round-off at equal percentages as a tie.
      tolerance <- 1e-10
      data.frame(
        front_definition = front, taxonomic_group = group, mapped = nrow(z),
        paired = length(difference), unpaired = sum(z$coverage != "both"),
        zero_effort_in_ocean = sum(!z$positive_ocean_effort, na.rm = TRUE),
        higher_inside = sum(difference > tolerance), higher_outside = sum(difference < -tolerance),
        equal = sum(abs(difference) <= tolerance), median_difference_pp = median(difference),
        defined_ratios = sum(!is.na(z$inside_to_outside_ratio))
      )
    }))
  }))
}
