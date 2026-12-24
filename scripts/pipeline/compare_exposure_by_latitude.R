#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Compare exposure by latitude and front type
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Compare the three front definitions within latitude bands. Give the
#    inside and outside zones the same distribution of ocean area by latitude.
#
#  Inputs
#    The three saved area and exposure tables for fronts-analysis-106-f0cd107
#    and their recorded checksums. This step runs locally without rasters.
#
#  Outputs
#    Regional comparisons, ocean-area weights, standardized comparisons,
#    areas by front type and overlap, and input checksums in a new directory.
#
#  Run from the repository root
#    Rscript --vanilla scripts/pipeline/compare_exposure_by_latitude.R \
#      outputs/tables/robustness
# ==============================================================================

source("R/roadmap_analysis.R")

# --- 1) Verify the saved results and match rows by front and latitude band ----

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Supply a new output directory.")
outdir <- sub("/+$", "", args[1])
if (!nzchar(outdir) || file.exists(outdir)) stop("Choose a new output directory: ", outdir)

run <- "fronts-analysis-106-f0cd107"
checks <- read.table(file.path("outputs/provenance", run, "SHA256SUMS"),
                     col.names = c("sha256", "path"), colClasses = "character")
paths <- file.path("outputs/tables/main", c(
  "area_stats_inside_outside_by_lat_band.csv",
  "inside_outside_exposure_ratio_summary.csv",
  "high_exposure_inside_outside_by_lat_band.csv"
))
hashes <- vapply(paths, digest::digest, character(1), algo = "sha256", file = TRUE,
                 serialize = FALSE, USE.NAMES = FALSE)
if (!identical(hashes, checks$sha256[match(paths, checks$path)])) {
  stop("The input tables differ from the recorded results for ", run)
}

area <- read.csv(paths[1])
ratios <- read.csv(paths[2])
high <- read.csv(paths[3])
fronts <- c("union", "velocity", "thermal")
pooled <- c("tropics", "temperate", "polar")
hemispheric <- as.vector(rbind(paste0(pooled, "_north"), paste0(pooled, "_south")))
bands <- c("global", pooled, hemispheric)

#' Put each comparison in the same order before combining the tables
#' @param x One row per front definition and latitude band.
#' @return A data frame ordered by front, then by latitude band.
order_comparisons <- function(x) {
  expected <- paste(rep(fronts, each = length(bands)), bands)
  key <- paste(x$front_definition, x$latitude_band)
  if (anyDuplicated(key) || !setequal(key, expected)) stop("Check front and latitude keys.")
  x <- x[match(expected, key), ]
  rownames(x) <- NULL
  x
}

high <- order_comparisons(high)
ratios <- order_comparisons(ratios)
rebuilt <- order_comparisons(roadmap_exposure_ratios(area))
stopifnot(
  isTRUE(all.equal(rebuilt, ratios)),
  all(high$upper_quartile_cutoff == 23), all(high$minimum_high_exposure_species == 24),
  all(high$inside_ocean_area_km2 > 0), all(high$outside_ocean_area_km2 > 0),
  isTRUE(all.equal(high$inside_ocean_area_km2, ratios$inside_ocean_area_km2)),
  isTRUE(all.equal(high$outside_ocean_area_km2, ratios$outside_ocean_area_km2))
)

# --- 2) Compare high exposure, any exposure and mean richness within bands ----

# Keep the full ocean area in each zone as the denominator, including
# zero-exposure cells. A zero outside percentage leaves the ratio undefined.
regional <- data.frame(
  front_definition = high$front_definition, latitude_band = high$latitude_band,
  minimum_high_exposure_species = high$minimum_high_exposure_species,
  inside_high_exposure_pct = high$inside_ocean_area_high_exposure_pct,
  outside_high_exposure_pct = high$outside_ocean_area_high_exposure_pct,
  high_exposure_difference_pp = high$inside_ocean_area_high_exposure_pct -
    high$outside_ocean_area_high_exposure_pct,
  high_exposure_ratio = high$high_exposure_inside_to_outside_ratio,
  high_exposure_relative_difference_pct = high$high_exposure_relative_difference_pct,
  inside_any_exposure_pct = ratios$inside_exposed_ocean_area_pct,
  outside_any_exposure_pct = ratios$outside_exposed_ocean_area_pct,
  any_exposure_ratio = ratios$exposed_ocean_area_inside_to_outside_ratio,
  inside_mean_exposed_species = ratios$inside_area_weighted_mean_exposed_species,
  outside_mean_exposed_species = ratios$outside_area_weighted_mean_exposed_species,
  mean_exposed_species_ratio = ratios$mean_exposed_species_inside_to_outside_ratio,
  share_of_ocean_area_inside_fronts_pct = high$share_of_ocean_area_inside_fronts_pct,
  share_of_high_exposure_area_inside_fronts_pct = high$share_of_high_exposure_area_inside_fronts_pct
)

# --- 3) Calculate common ocean-area weights for two latitude groupings --------

# Use the same ocean for all three front definitions. Check that each
# pair of hemispheric bands recovers the pooled area for each zone.
totals <- high[, c("inside_ocean_area_km2", "outside_ocean_area_km2",
                   "inside_high_exposure_area_km2", "outside_high_exposure_area_km2")]
ocean <- totals$inside_ocean_area_km2 + totals$outside_ocean_area_km2
upper <- totals$inside_high_exposure_area_km2 + totals$outside_high_exposure_area_km2
reference <- high$front_definition == "union"
for (front in fronts) {
  keep <- high$front_definition == front
  stopifnot(isTRUE(all.equal(ocean[keep], ocean[reference])),
            isTRUE(all.equal(upper[keep], upper[reference])))
  for (band in c("global", pooled)) {
    parts <- if (band == "global") pooled else paste0(band, c("_north", "_south"))
    whole <- colSums(totals[keep & high$latitude_band == band, ])
    summed <- colSums(totals[keep & high$latitude_band %in% parts, ])
    stopifnot(all(abs(whole - summed) <= 1e-8 * pmax(1, whole)))
  }
}

schemes <- list(observed = "global", three_bands = pooled, six_bands = hemispheric)
weights <- do.call(rbind, lapply(names(schemes), function(scheme) {
  strata <- schemes[[scheme]]
  km2 <- ocean[reference][match(strata, bands)]
  data.frame(scheme = scheme, latitude_band = strata, ocean_area_km2 = km2,
             weight = km2 / sum(km2))
}))

# --- 4) Standardize the two zones separately before taking their ratio --------

# The observed comparison uses the two published global values. For
# standardization, retain the polar bands, including their zero shares.
# A weighted average of the band ratios would discard those bands.
metrics <- c("high_exposure_pct", "any_exposure_pct", "mean_exposed_species")
standardized <- do.call(rbind, lapply(fronts, function(front) {
  x <- regional[regional$front_definition == front, ]
  do.call(rbind, lapply(names(schemes), function(scheme) {
    w <- weights[weights$scheme == scheme, ]
    rows <- match(w$latitude_band, x$latitude_band)
    inside <- colSums(x[rows, paste0("inside_", metrics)] * w$weight)
    outside <- colSums(x[rows, paste0("outside_", metrics)] * w$weight)
    ratio <- inside / ifelse(outside > 0, outside, NA_real_)
    data.frame(
      front_definition = front, scheme = scheme, metric = metrics,
      inside = unname(inside), outside = unname(outside),
      difference = unname(inside - outside), inside_to_outside_ratio = unname(ratio),
      relative_difference_pct = unname(100 * (ratio - 1))
    )
  }))
}))

# --- 5) Separate areas shared by both front types from each exclusive area ----

# The union counts shared cells once. Subtracting each individual front
# from the union leaves the area covered only by the other front.
#' Partition ocean or high-exposure area into four mutually exclusive zones
#' @param inside Inside totals named by front definition.
#' @param outside Total outside the union.
#' @return Areas or cell counts by zone.
partition_area <- function(inside, outside) {
  combined <- inside[["union"]]
  velocity <- inside[["velocity"]]
  thermal <- inside[["thermal"]]
  c(velocity_only = combined - thermal, thermal_only = combined - velocity,
    both = velocity + thermal - combined, neither = outside)
}

overlap <- do.call(rbind, lapply(bands, function(band) {
  x <- high[high$latitude_band == band, ]
  combined <- x$front_definition == "union"
  km2 <- partition_area(setNames(x$inside_ocean_area_km2, x$front_definition),
                        x$outside_ocean_area_km2[combined])
  high_km2 <- partition_area(setNames(x$inside_high_exposure_area_km2, x$front_definition),
                             x$outside_high_exposure_area_km2[combined])

  # In the northern tropics, subtracting rounded areas leaves less than
  # one square metre. Use the exact cell counts to identify empty zones.
  inside <- area[area$band == band & area$zone == "inside", ]
  outside <- area[area$band == band & area$zone == "outside" & area$front == "union", ]
  cells <- partition_area(setNames(inside$ocean_cells, inside$front), outside$ocean_cells)
  empty <- cells == 0
  stopifnot(all(cells >= 0), all(abs(km2[empty]) < 1e-6), all(abs(high_km2[empty]) < 1e-6))
  km2[empty] <- high_km2[empty] <- 0
  stopifnot(all(km2[!empty] > 0), all(high_km2 >= 0), all(high_km2 <= km2))
  inside_high <- x$inside_high_exposure_area_km2[combined]
  data.frame(
    latitude_band = band, front_zone = names(km2), ocean_cells = unname(cells),
    ocean_area_km2 = unname(km2),
    high_exposure_area_km2 = unname(high_km2),
    high_exposure_pct = 100 * high_km2 / ifelse(km2 > 0, km2, NA_real_),
    share_of_high_exposure_inside_union_pct = ifelse(
      names(km2) != "neither" & inside_high > 0, 100 * high_km2 / inside_high, NA_real_
    )
  )
}))

# --- 6) Save the comparisons separately from the recorded analysis ------------

products <- list(
  regional_front_comparisons = regional, latitude_weights = weights,
  latitude_standardization = standardized, front_overlap_by_latitude = overlap,
  input_files = data.frame(run = run, path = paths, sha256 = hashes)
)
if (!dir.create(outdir, recursive = TRUE)) stop("Could not create ", outdir)
for (name in names(products)) {
  write.csv(products[[name]], file.path(outdir, paste0(name, ".csv")), row.names = FALSE)
}
print(standardized[standardized$metric == "high_exposure_pct", ], row.names = FALSE)
message("Wrote latitude and front comparisons to ", outdir)
