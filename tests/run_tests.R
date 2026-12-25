#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check exposure on a small ocean grid
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Run the front, exposure, area and figure stages with known inputs.
#    Check the species counts and class boundaries before projection.
#
#  Inputs
#    Six latitude bands, two overlapping fronts, a narrow coastal strip
#    and synthetic fishing hours for the three Step 06 pilot species.
#
#  Outputs
#    Write test rasters, tables and a test figure to R's temporary directory.
#    Check the saved full-paper results separately with tests/check_results.R.
#
#  Run from the repository root
#    Rscript --vanilla tests/run_tests.R
# ==============================================================================

source("R/roadmap_analysis.R")

work <- tempfile("roadmap-analysis-")
stopifnot(dir.create(work))
grid <- terra::rast(ncols = 5, nrows = 6, xmin = 0, xmax = 5,
                    ymin = -90, ymax = 90, crs = "EPSG:4326")

# --- 1) Run each stage with temporary paths and a small grid ------------------

#' Run a pipeline script in its own R environment
#'
#' Keep the original calculations and input checks. Supply only the
#' command-line arguments and the test grid within the stage environment.
#'
#' @param script Filename under scripts/pipeline/.
#' @param output New test directory.
#' @param ... Input paths and options in the usual command-line order.
#' @return The stage environment, including objects used before plotting.
run_stage <- function(script, output, ...) {
  stopifnot(dir.create(output))
  arguments <- c(output, ...)
  stage <- new.env()
  sys.source("R/roadmap_analysis.R", envir = stage)
  stage$commandArgs <- function(trailingOnly) arguments
  stage$roadmap_grid <- function() terra::rast(grid)
  sys.source(file.path("scripts/pipeline", script), envir = stage)
  stage
}

# --- 2) Check the quartiles against the positive counts themselves ------------

# The frequency table must give the same interpolated breaks as the
# individual cells, including ties and missing cells.
for (counts in list(c(1, 1, 1, 1, 2, 2), c(1, 3, 3, 7, 8), rep(4, 6))) {
  values <- c(counts, rep(NA_real_, terra::ncell(grid) - length(counts)))
  breaks <- roadmap_exposure_quantiles(terra::setValues(grid, values))
  stopifnot(isTRUE(all.equal(breaks, quantile(counts, names = FALSE, type = 7))))
}
empty <- terra::setValues(grid, NA_real_)
stopifnot(identical(roadmap_exposure_quantiles(empty), rep(NA_real_, 5)))
message("PASS  Interpolated quartiles, tied counts and no positive cells")

# --- 3) Check front membership and the coastal exclusion in Step 03 -----------

# Each row has a velocity cell, a shared cell, a thermal cell, an ocean
# cell outside fronts and a cell touched by land away from its center.
bounds <- list(velocity = c(0.1, 2.1), thermal = c(1.2, 3.2), land = c(4.8, 4.9))
for (name in names(bounds)) {
  x <- bounds[[name]]
  box <- sf::st_bbox(c(xmin = x[1], ymin = -89, xmax = x[2], ymax = 89),
                     crs = sf::st_crs(4326))
  saveRDS(sf::st_sf(geometry = sf::st_as_sfc(box)), file.path(work, paste0(name, ".rds")))
}

fronts <- file.path(work, "fronts")
front <- run_stage(
  "03_build_front_hotspot_polygons.R", fronts, file.path(work, "velocity.rds"),
  file.path(work, "thermal.rds"), file.path(work, "land.rds")
)
masks <- terra::values(front$masks)
stopifnot(
  all(masks[, "velocity"] == rep(c(1, 1, 0, 0, 0), 6)),
  all(masks[, "thermal"] == rep(c(0, 1, 1, 0, 0), 6)),
  all(masks[, "union"] == rep(c(1, 1, 1, 0, 0), 6)),
  all(masks[, "ocean"] == rep(c(1, 1, 1, 1, 0), 6))
)
message("PASS  Front centers, shared cells and land touched by the coast")

# --- 4) Count positive hours and keep zero and NoData separate in Step 06 -----

species <- file.path(work, "species")
stopifnot(dir.create(species))
manifest <- data.frame(
  scientific_name = c("Pseudobulweria macgillivrayi", "Synthliboramphus craveri",
                      "Aetobatus flagellum"),
  range_source = c("BirdLife", "BirdLife", "AquaX"),
  aquax_range_rule = c(NA, NA, "positive"),
  status = "complete", output_filename = c("petrel.tif", "murrelet.tif", "ray.tif"),
  gears = "fixed_gear", gfw_version = "v20261019",
  gfw_start_date = "2016-01-01", gfw_end_date = "2025-12-31"
)
manifest_path <- file.path(species, "species_gfw_overlap_manifest.csv")
write.csv(manifest, manifest_path, row.names = FALSE, na = "")
Sys.setenv(ROADMAP_AQUAX_RANGE_RULE = "positive")

# The six coastal cells have two exposed species each. They enter the
# species checks but must drop out before calculating the ocean quartiles.
land <- seq(5, 30, by = 5)
positive <- c(1L, 6L, 11L, 14L, 19L, 29L)
high <- c(11L, 29L)
hours <- matrix(NA_real_, nrow = 30, ncol = 3)
hours[2, ] <- 0
hours[c(positive, land), 1] <- 0.5
hours[c(high, land), 3] <- 10

for (i in seq_len(nrow(manifest))) {
  path <- file.path(species, manifest$output_filename[i])
  terra::writeRaster(terra::setValues(grid, hours[, i]), path)
}

exposure <- file.path(work, "exposure")
count <- run_stage("06_count_species_exposure.R", exposure, species, "--pilot")
observed <- terra::rast(file.path(exposure, "species_exposure.tif"))
expected <- numeric(30)
expected[positive] <- 1
expected[c(high, land)] <- 2
stopifnot(
  all(terra::values(observed, mat = FALSE) == expected),
  all(count$qc$positive_cells == c(12, 0, 8)),
  all(count$qc$zero_effort_range_cells == 1),
  all(count$qc$outside_range_cells == c(17, 29, 21))
)
message("PASS  Species counts and zero effort within a mapped range")

# Both rules count positive hours identically once a species map is built.
# Never allow old or unlabelled maps into the positive analysis.
stopifnot("AquaX Current range rule: positive" %in% readLines(file.path(exposure, "settings.txt")))
manifest$aquax_range_rule[3] <- "nonmissing"
write.csv(manifest, manifest_path, row.names = FALSE, na = "")
wrong <- try(run_stage("06_count_species_exposure.R", file.path(work, "wrong"),
                       species, "--pilot"), silent = TRUE)
stopifnot(inherits(wrong, "try-error"), grepl("requested AquaX range rule", wrong))
Sys.setenv(ROADMAP_AQUAX_RANGE_RULE = "nonmissing")
reference <- run_stage("06_count_species_exposure.R", file.path(work, "reference"),
                       species, "--pilot")
stopifnot(identical(reference$qc, count$qc))
write.csv(manifest[names(manifest) != "aquax_range_rule"], manifest_path, row.names = FALSE)
unknown <- try(run_stage("06_count_species_exposure.R", file.path(work, "unknown"),
                         species, "--pilot"), silent = TRUE)
stopifnot(inherits(unknown, "try-error"), grepl("Missing AquaX range rule", unknown))
Sys.setenv(ROADMAP_AQUAX_RANGE_RULE = "positive")
manifest$aquax_range_rule[3] <- "positive"
write.csv(manifest, manifest_path, row.names = FALSE, na = "")
message("PASS  Step 06 verifies and records the AquaX range rule")

# --- 5) Check the latitude bands and area denominators in Step 07 -------------

tables <- file.path(work, "tables")
area <- run_stage("07_summarize_inside_outside_area.R", tables, fronts, exposure)
summary <- read.csv(file.path(tables, "area_stats_inside_outside_by_lat_band.csv"))
upper <- read.csv(file.path(tables, "high_exposure_inside_outside_by_lat_band.csv"))
global <- subset(upper, front_definition == "union" & latitude_band == "global")

# The two high cells lie in different latitude bands. Their areas differ
# even though each contributes one observation to the quartiles.
km2 <- terra::values(terra::cellSize(grid, unit = "km"), mat = FALSE)
outside <- seq(4, 29, by = 5)
inside <- setdiff(1:30, c(land, outside))
stopifnot(
  nrow(summary) == 60, nrow(upper) == 30, nrow(global) == 1,
  all(upper$upper_quartile_cutoff == 1.75),
  all(upper$minimum_high_exposure_species == 2),
  isTRUE(all.equal(global$inside_ocean_area_km2, sum(km2[inside]))),
  isTRUE(all.equal(global$outside_ocean_area_km2, sum(km2[outside]))),
  isTRUE(all.equal(global$inside_high_exposure_area_km2, km2[11])),
  isTRUE(all.equal(global$outside_high_exposure_area_km2, km2[29]))
)

bands <- c("polar_north", "temperate_north", "tropics_north",
           "tropics_south", "temperate_south", "polar_south")
union <- subset(summary, front == "union")
for (zone in c("inside", "outside")) {
  rows <- union[union$zone == zone, ]
  selected <- rows[match(bands, rows$band), ]
  cells <- if (zone == "inside") inside else outside
  stopifnot(
    all(selected$ocean_cells == length(cells) / 6),
    isTRUE(all.equal(selected$area_km2, km2[seq(1, 30, by = 5)] * length(cells) / 6)),
    isTRUE(all.equal(sum(selected$area_km2), rows$area_km2[rows$band == "global"])),
    isTRUE(all.equal(sum(selected$species_area_index), sum(km2[cells] * expected[cells])))
  )
}
# Pool the northern and southern areas before dividing. The temperate
# rows have no high-exposure cells on either side of the fronts.
tropics <- subset(upper, front_definition == "union" & latitude_band == "tropics")
temperate <- subset(upper, front_definition == "union" & latitude_band == "temperate")
stopifnot(
  nrow(tropics) == 1, nrow(temperate) == 1,
  isTRUE(all.equal(tropics$inside_ocean_area_high_exposure_pct, 100 / 6)),
  tropics$outside_ocean_area_high_exposure_pct == 0,
  is.na(tropics$high_exposure_inside_to_outside_ratio),
  is.na(temperate$share_of_high_exposure_area_inside_fronts_pct)
)

# A missing outside row must fail before a ratio can be assigned.
unpaired <- tryCatch(roadmap_exposure_ratios(summary[-1, ]), error = conditionMessage)
stopifnot(is.character(unpaired), grepl("one inside and one outside row", unpaired))
message("PASS  Ocean denominators, latitude bands and high-exposure areas")

# --- 6) Compare the native Figure 1 classes to the Step 07 threshold ----------

# Keep any graphics device opened during plot assembly off the filesystem.
Sys.setenv(XDG_CACHE_HOME = work)
grDevices::pdf(NULL)
figure <- run_stage("09_plot_main_figure.R", file.path(work, "figure"), fronts, exposure)
invisible(grDevices::dev.off())
classes <- terra::values(figure$classes, mat = FALSE)
stopifnot(
  identical(figure$breaks, c(1, 1.75, 2)),
  figure$breaks[2] == area$high_cutoff,
  identical(which(!is.na(classes)), positive),
  identical(which(classes == figure$n_classes), high),
  file.size(file.path(work, "figure/figure_1.png")) > 0
)
message("PASS  Figure 1 and the area table use the same highest class")
