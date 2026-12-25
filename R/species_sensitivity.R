# ==============================================================================
#  Ocean Fronts Roadmap | Species and group sensitivity
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Remove one species at a time and compare each taxonomic group and
#    range source with its complement. Read the fishing hours once per block.
#
#  Inputs
#    Step 03 masks, Step 06 counts and species maps, and the mapped species
#    and groups from data-prep. Source roadmap_analysis.R and exposure_grid.R.
#
#  Outputs
#    Ocean area and cell counts by richness, then inside and outside
#    comparisons using the original and cohort-specific upper quartiles.
# ==============================================================================

# --- 1) Select species for the individual and group comparisons ---------------

#' Define the full cohort, single omissions and both sides of each group
#'
#' @param species Mapped species in the same order as the raster layers.
#' @param groups Group labels and sizes from the data-prep handoff.
#' @return Comparison labels and the map columns to retain or subtract.
sensitivity_cohorts <- function(species, groups) {
  n <- nrow(species)
  fields <- c("taxonomic_group", "range_source")
  stopifnot(!anyDuplicated(species$scientific_name),
            !anyDuplicated(groups[c("grouping", "group")]),
            setequal(groups$grouping, fields))
  for (field in fields) {
    labels <- groups$group[groups$grouping == field]
    stopifnot(!anyNA(species[[field]]), setequal(labels, species[[field]]))
  }

  members <- lapply(seq_len(nrow(groups)), function(i) {
    rows <- which(species[[groups$grouping[i]]] == groups$group[i])
    stopifnot(length(rows) == groups$mapped[i], n - length(rows) == groups$remaining_if_omitted[i],
              sum(species$positive_effort[rows]) == groups$positive_effort[i],
              sum(!species$positive_effort[rows]) == groups$zero_effort[i])
    rows
  })

  labels <- rbind(
    data.frame(comparison = "full", grouping = "cohort", member = "All species", n_species = n),
    data.frame(comparison = "leave_one_out", grouping = "scientific_name",
               member = species$scientific_name, n_species = n - 1L),
    data.frame(comparison = "group_only", grouping = groups$grouping,
               member = groups$group, n_species = groups$mapped),
    data.frame(comparison = "omit_group", grouping = groups$grouping,
               member = groups$group, n_species = groups$remaining_if_omitted)
  )
  list(labels = labels, columns = c(list(integer()), as.list(seq_len(n)), members, members))
}

# --- 2) Read the species maps and retain area totals for each exact count -----

#' Accumulate cell frequencies and areas without writing new count rasters
#'
#' Check Step 06 cell by cell before excluding land. Within the ocean,
#' each cell belongs to one of six latitude bands and one of four mutually
#' exclusive combinations of thermal and velocity front membership.
#'
#' @param layers One fishing-effort raster per mapped species.
#' @param exposure Original Step 06 count raster.
#' @param masks Original Step 03 front and ocean masks.
#' @param latitude Band raster and regions from roadmap_latitude_bands().
#' @param cohorts Comparison definitions from sensitivity_cohorts().
#' @return An array of cell counts and areas and the original species checks.
sensitivity_totals <- function(layers, exposure, masks, latitude, cohorts) {
  n <- length(layers)
  width <- n + 1L
  totals <- array(0, dim = c(24L * width, 2L, nrow(cohorts$labels)))
  positive <- zero <- numeric(n)
  stack <- do.call(c, layers)
  grid <- c(exposure, masks, latitude$id, terra::cellSize(exposure, unit = "km"))
  names(grid) <- c("count", "velocity", "thermal", "union", "ocean", "band", "km2")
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

    # Zero recorded hours and cells outside the range both contribute
    # zero to richness. Keep them separate for the Step 06 checks.
    exposed <- hours > 0
    exposed[is.na(exposed)] <- FALSE
    positive <- positive + colSums(exposed)
    zero <- zero + colSums(hours == 0, na.rm = TRUE)
    if (!all(rowSums(exposed) == cells[, "count"])) {
      stop("The species maps do not reproduce Step 06 near row ", row)
    }

    ocean <- cells[, "ocean"] == 1
    if (!any(ocean)) next
    cells <- cells[ocean, , drop = FALSE]
    exposed <- exposed[ocean, , drop = FALSE]
    # Codes 0, 1, 2 and 3 identify neither front, velocity only, thermal
    # only and both fronts. Reserve one bin per count, starting at zero.
    front <- cells[, "velocity"] + 2L * cells[, "thermal"]
    stopifnot(all((front > 0) == cells[, "union"]))
    offset <- (4L * (cells[, "band"] - 1L) + front) * width + 1L
    metrics <- cbind(cells = 1, area_km2 = cells[, "km2"])

    for (i in seq_along(cohorts$columns)) {
      columns <- cohorts$columns[[i]]
      count <- switch(cohorts$labels$comparison[i],
        full = cells[, "count"],
        leave_one_out = cells[, "count"] - exposed[, columns],
        group_only = rowSums(exposed[, columns, drop = FALSE]),
        omit_group = cells[, "count"] - rowSums(exposed[, columns, drop = FALSE])
      )
      sums <- rowsum(metrics, offset + count, reorder = FALSE)
      bins <- as.integer(rownames(sums))
      totals[bins, , i] <- totals[bins, , i] + sums
    }
  }
  list(totals = totals, positive_cells = positive, zero_effort_range_cells = zero)
}

# --- 3) Pool the six bands and the four front combinations --------------------

#' Identify the bins inside and outside each front definition
#' @param regions Named list of latitude bands from roadmap_latitude_bands().
#' @return Zone labels and a matrix for summing the 24 disjoint areas.
sensitivity_zones <- function(regions) {
  zones <- expand.grid(zone = c("inside", "outside"), band = names(regions),
                       front = c("union", "velocity", "thermal"), stringsAsFactors = FALSE)
  band <- rep(1:6, each = 4)
  front <- rep(0:3, 6)
  pool <- vapply(seq_len(nrow(zones)), function(i) {
    inside <- switch(zones$front[i], union = front > 0, velocity = front %in% c(1, 3),
                     thermal = front %in% c(2, 3))
    band %in% regions[[zones$band[i]]] & inside == (zones$zone[i] == "inside")
  }, logical(24))
  list(labels = zones, pool = pool)
}

#' Calculate the global upper quartile of positive ocean counts
#'
#' Match the type-7 interpolation used by Step 07 without expanding
#' millions of observations. The first bin contains the zero counts.
#'
#' @param frequency Ocean cell frequencies for counts starting at zero.
#' @return The 75th percentile or NA if the cohort has no positive cells.
sensitivity_quartile <- function(frequency) {
  positive <- frequency[-1]
  if (!sum(positive)) return(NA_real_)
  rank <- 1 + 0.75 * (sum(positive) - 1)
  bounds <- findInterval(c(floor(rank), ceiling(rank)) - 1, cumsum(positive)) + 1L
  bounds[1] + (rank %% 1) * (bounds[2] - bounds[1])
}

# --- 4) Compare the fixed Figure 1 class and the upper class of each cohort ---

#' Summarize all comparisons on the original ocean domain
#'
#' @param totals Cell frequencies and areas from sensitivity_totals().
#' @param labels One row per comparison, starting with the full cohort.
#' @param zones Zone definitions from sensitivity_zones().
#' @param cutoff Original global positive-cell upper quartile from Step 07.
#' @return Paired exposure estimates and changes from the full cohort.
sensitivity_summary <- function(totals, labels, zones, cutoff, historical = FALSE) {
  width <- dim(totals)[1] / 24L
  counts <- seq_len(width) - 1L
  results <- lapply(seq_len(nrow(labels)), function(i) {
    frequency <- rowSums(matrix(totals[, 1, i], nrow = width))
    area <- matrix(totals[, 2, i], nrow = width) %*% zones$pool
    maximum <- max(counts[frequency > 0])
    quartile <- sensitivity_quartile(frequency)
    stopifnot(maximum <= labels$n_species[i])
    if (i == 1L && !isTRUE(all.equal(quartile, cutoff))) {
      stop("The full cohort does not reproduce the Step 07 upper quartile.")
    }

    # All ocean cells contribute to the denominators, including those
    # with zero exposure after removing a species or group.
    summary <- zones$labels
    summary$area_km2 <- colSums(area)
    denominator <- ifelse(summary$area_km2 > 0, summary$area_km2, NA_real_)
    summary$proportion_ocean_area_exposed <- colSums(area[-1, , drop = FALSE]) / denominator
    summary$area_weighted_mean_exposed_species <- colSums(area * counts) / denominator
    ratios <- roadmap_exposure_ratios(summary)

    # A small group may never reach the fixed threshold. Retain that result and
    # report its own upper class separately, using the same strict cutoff.
    limits <- c(fixed = cutoff, cohort = quartile)
    if (historical) limits["historical_24"] <- 23
    do.call(rbind, lapply(names(limits), function(rule) {
      limit <- limits[[rule]]
      summary$high_exposure_area_km2 <- if (is.na(limit)) {
        NA_real_
      } else {
        colSums(area[counts > limit, , drop = FALSE])
      }
      high <- roadmap_high_exposure_summary(summary, limit)
      data.frame(labels[i, ], maximum_exposed_species = maximum, cohort_q75 = quartile,
                 threshold_rule = rule, high, ratios[setdiff(names(ratios), names(high))],
                 row.names = NULL)
    }))
  })

  # The same comparison order applies to every cohort. Positive changes
  # indicate a larger value after selecting or omitting the named species.
  full <- results[[1]]
  do.call(rbind, lapply(results, function(x) {
    x$ratio_change_from_full <- x$high_exposure_inside_to_outside_ratio -
      full$high_exposure_inside_to_outside_ratio
    x$inside_high_area_change_km2 <- x$inside_high_exposure_area_km2 -
      full$inside_high_exposure_area_km2
    x$outside_high_area_change_km2 <- x$outside_high_exposure_area_km2 -
      full$outside_high_exposure_area_km2
    x
  }))
}
