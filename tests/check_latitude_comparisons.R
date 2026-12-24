#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check latitude and front comparisons
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Rebuild the global and standardized comparisons from the six disjoint
#    bands. Check each front area against the four exclusive zones.
#
#  Inputs
#    The saved area and high-exposure tables for the 106-species analysis.
#
#  Outputs
#    Run the comparison in a temporary directory and report checks to the console.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_latitude_comparisons.R
# ==============================================================================

# --- 1) Run the local comparison and read the original band totals ------------

work <- tempfile("roadmap-latitude-")
script <- "scripts/pipeline/compare_exposure_by_latitude.R"
status <- system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", script, shQuote(work)),
                  stdout = FALSE)
stopifnot(status == 0)
result <- read.csv(file.path(work, "latitude_standardization.csv"))
regional <- read.csv(file.path(work, "regional_front_comparisons.csv"))
zones <- read.csv(file.path(work, "front_overlap_by_latitude.csv"))
weights <- read.csv(file.path(work, "latitude_weights.csv"))
area <- read.csv("outputs/tables/main/area_stats_inside_outside_by_lat_band.csv")
high <- read.csv("outputs/tables/main/high_exposure_inside_outside_by_lat_band.csv")
stopifnot(
  nrow(result) == 27, nrow(regional) == 30, nrow(zones) == 40,
  all(weights$weight > 0), all(abs(tapply(weights$weight, weights$scheme, sum) - 1) < 1e-12),
  all(is.na(regional$high_exposure_ratio) == startsWith(regional$latitude_band, "polar"))
)

# --- 2) Rebuild each comparison using only the north and south band totals ----

# Sum the numerators and denominators first for the pooled bands.
# Use the area table for ocean area and the upper-class table only for
# the high-exposure numerator. No saved percentages enter this check.
for (front in c("union", "velocity", "thermal")) {
  x <- area[area$front == front & grepl("_(north|south)$", area$band), ]
  h <- high[high$front_definition == front, ]
  i <- match(x$band, h$latitude_band)
  x$high <- ifelse(x$zone == "inside", h$inside_high_exposure_area_km2[i],
                   h$outside_high_exposure_area_km2[i])
  for (scheme in c("observed", "three_bands", "six_bands")) {
    x$stratum <- switch(scheme, observed = "global", three_bands = sub("_.*", "", x$band),
                        six_bands = x$band)
    totals <- aggregate(cbind(area_km2, high, exposed_area_km2, species_area_index) ~
                          stratum + zone, data = x, FUN = sum)
    ocean <- tapply(totals$area_km2, totals$stratum, sum)
    rows <- result[result$front_definition == front & result$scheme == scheme, ]
    stopifnot(identical(rows$metric, c("high_exposure_pct", "any_exposure_pct",
                                      "mean_exposed_species")))
    for (zone in c("inside", "outside")) {
      z <- totals[totals$zone == zone, ]
      w <- ocean[z$stratum]
      expected <- c(100 * weighted.mean(z$high / z$area_km2, w),
                    100 * weighted.mean(z$exposed_area_km2 / z$area_km2, w),
                    weighted.mean(z$species_area_index / z$area_km2, w))
      stopifnot(max(abs(expected - rows[[zone]])) < 1e-8)
    }
    stopifnot(max(abs(rows$inside / rows$outside - rows$inside_to_outside_ratio)) < 1e-10)
  }
}
message("PASS  All 27 comparisons from the six disjoint latitude bands")

# --- 3) Recombine exclusive zones and check both sides of each front ----------

members <- list(union = c("velocity_only", "thermal_only", "both"),
                velocity = c("velocity_only", "both"), thermal = c("thermal_only", "both"))
for (i in seq_len(nrow(high))) {
  z <- zones[zones$latitude_band == high$latitude_band[i], ]
  inside <- z$front_zone %in% members[[high$front_definition[i]]]
  for (zone in c("inside", "outside")) {
    keep <- if (zone == "inside") inside else !inside
    # Counts are exact. Areas were summed separately for each mask, so
    # allow for rounding relative to the size of each zone.
    original <- area$front == high$front_definition[i] &
      area$band == high$latitude_band[i] & area$zone == zone
    stopifnot(sum(z$ocean_cells[keep]) == area$ocean_cells[original])
    for (field in c("ocean_area_km2", "high_exposure_area_km2")) {
      expected <- high[[paste(zone, field, sep = "_")]][i]
      stopifnot(abs(sum(z[[field]][keep]) - expected) <= 1e-11 * expected)
    }
  }
}
empty <- zones$ocean_cells == 0
stopifnot(sum(empty) == 1, zones$latitude_band[empty] == "tropics_north",
          zones$front_zone[empty] == "both", all(is.na(zones$high_exposure_pct) == empty))
message("PASS  Both zones for each front definition and latitude band")
