# ==============================================================================
#  Ocean Fronts Roadmap | Area weighting and geographic sensitivity
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Recalculate high-exposure comparisons after omitting one latitude band
#    or weighting the global upper quartile by ocean area.
#
#  Inputs
#    Step 07 area tables and the exact counts from Step 10.
#    Source R/roadmap_analysis.R for the original inside and outside comparison.
#
#  Outputs
#    Paired area estimates and changes from the corresponding Step 07 ratio.
# ==============================================================================

# --- 1) Leave out one of the six disjoint latitude bands ----------------------

#' Compare the remaining ocean at the original Figure 1 threshold
#'
#' @param high Saved Step 07 high-exposure comparisons.
#' @return One row per omitted region and front definition.
leave_one_region_out <- function(high) {
  bands <- c("tropics_north", "tropics_south", "temperate_north",
             "temperate_south", "polar_north", "polar_south")
  fields <- c("inside_ocean_area_km2", "outside_ocean_area_km2",
              "inside_high_exposure_area_km2", "outside_high_exposure_area_km2")
  cutoff <- unique(high$upper_quartile_cutoff)
  stopifnot(length(cutoff) == 1, all(high$minimum_high_exposure_species == floor(cutoff) + 1))

  do.call(rbind, lapply(c("union", "velocity", "thermal"), function(front) {
    x <- high[high$front_definition == front, ]
    global <- x[x$latitude_band == "global", ]
    parts <- x[x$latitude_band %in% bands, ]
    stopifnot(nrow(global) == 1, nrow(parts) == 6, setequal(parts$latitude_band, bands),
              isTRUE(all.equal(colSums(parts[fields]), colSums(global[fields]))))

    # Sum the five retained numerators and denominators separately.
    # The pooled tropics, temperate and polar rows would count cells twice.
    do.call(rbind, lapply(bands, function(omit) {
      km2 <- colSums(parts[parts$latitude_band != omit, fields])
      remaining <- data.frame(
        front = front, band = "remaining", zone = c("inside", "outside"),
        area_km2 = unname(km2[1:2]), high_exposure_area_km2 = unname(km2[3:4])
      )
      result <- roadmap_high_exposure_summary(remaining, cutoff)
      result$latitude_band <- NULL
      result$global_ratio <- global$high_exposure_inside_to_outside_ratio
      result$ratio_change_from_global <- result$high_exposure_inside_to_outside_ratio -
        result$global_ratio
      data.frame(omitted_region = omit, result)
    }))
  }))
}

# --- 2) Verify that the exact distribution accounts for the original areas ----

#' Match the Step 10 distribution to the Step 07 coverage and upper class
#'
#' @param exact Areas and cell frequencies by exact species count.
#' @param area Original inside and outside totals from Step 07.
#' @param high Original high-exposure comparisons.
#' @return A list of distributions ordered by count in Step 07 comparison order.
check_exposure_distribution <- function(exact, area, high) {
  keys <- paste(high$front_definition, high$latitude_band)
  index <- match(paste(exact$front_definition, exact$latitude_band), keys)
  stopifnot(length(keys) == 30, !anyDuplicated(keys), !anyNA(index),
            all(is.finite(exact$exposed_species)), all(exact$exposed_species >= 0))
  blocks <- split(exact, factor(index, levels = seq_along(keys)))
  levels <- 0:max(exact$exposed_species)
  paired <- roadmap_zone_pairs(area)

  for (i in seq_along(blocks)) {
    x <- blocks[[i]]
    x <- x[order(x$exposed_species), ]
    if (!identical(as.numeric(x$exposed_species), as.numeric(levels))) {
      stop("Incomplete or repeated count bins for ", keys[i])
    }
    positive <- x$exposed_species > 0
    upper <- x$exposed_species > high$upper_quartile_cutoff[i]
    for (zone in c("inside", "outside")) {
      ref <- paired[[zone]]
      row <- match(keys[i], paste(ref$front, ref$band))
      cells <- x[[paste0(zone, "_cells")]]
      km2 <- x[[paste0(zone, "_area_km2")]]
      observed <- c(sum(km2), sum(km2[positive]), sum(km2 * x$exposed_species), sum(km2[upper]))
      expected <- c(ref$area_km2[row], ref$exposed_area_km2[row], ref$species_area_index[row],
                    high[[paste0(zone, "_high_exposure_area_km2")]][i])
      stopifnot(
        all(is.finite(km2) & km2 >= 0), all(is.finite(cells) & cells >= 0 & cells == floor(cells)),
        all((cells == 0) == (km2 == 0)),
        sum(cells) == ref$ocean_cells[row], sum(cells[positive]) == ref$exposed_cells[row],
        all(abs(observed - expected) <= 1e-7 * pmax(1, expected))
      )
    }
    blocks[[i]] <- x
  }
  blocks
}

# --- 3) Calculate one global area-weighted upper quartile ---------------------

#' Locate the first positive count reaching 75% of exposed ocean area
#'
#' @param count Exact species counts in increasing order, including zero.
#' @param km2 Corresponding ocean areas pooled across inside and outside.
#' @return Weighted 75th percentile using the inverse cumulative distribution.
area_weighted_q75 <- function(count, km2) {
  stopifnot(length(count) == length(km2), all(is.finite(km2) & km2 >= 0),
            all(count >= 0), !is.unsorted(count, strictly = TRUE))
  use <- count > 0 & km2 > 0
  if (!any(use)) stop("No positive ocean area for the weighted percentile.")
  cumulative <- cumsum(km2[use])
  count[use][which(cumulative >= 0.75 * sum(km2[use]))[1]]
}

#' Apply a common weighted cutoff to all front definitions and bands
#'
#' @param blocks Verified exact distributions from check_exposure_distribution().
#' @param high Original comparisons in the same order.
#' @return Area-weighted estimates with the original cutoff and ratio alongside.
area_weighted_comparisons <- function(blocks, high) {
  # Use each ocean cell once. Repeating the global distribution for all
  # front definitions or adding the pooled bands would reuse the same cells.
  global <- which(high$front_definition == "union" & high$latitude_band == "global")
  stopifnot(length(global) == 1L)
  x <- blocks[[global]]
  cutoff <- area_weighted_q75(x$exposed_species, x$inside_area_km2 + x$outside_area_km2)
  totals <- do.call(rbind, lapply(seq_along(blocks), function(i) {
    z <- blocks[[i]]
    # Keep ties in the lower class. Include zero-exposure ocean area in
    # the denominator even though it was excluded from the percentile.
    upper <- z$exposed_species > cutoff
    data.frame(
      front = high$front_definition[i], band = high$latitude_band[i],
      zone = c("inside", "outside"),
      area_km2 = c(sum(z$inside_area_km2), sum(z$outside_area_km2)),
      high_exposure_area_km2 = c(sum(z$inside_area_km2[upper]), sum(z$outside_area_km2[upper]))
    )
  }))
  result <- roadmap_high_exposure_summary(totals, cutoff)
  result$original_cutoff <- high$upper_quartile_cutoff
  result$original_ratio <- high$high_exposure_inside_to_outside_ratio
  result$ratio_change_from_original <- result$high_exposure_inside_to_outside_ratio -
    result$original_ratio
  result
}
