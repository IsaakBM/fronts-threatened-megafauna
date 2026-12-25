#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check the exposure distribution and thresholds
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Run Steps 07 and 10 on a common grid. Compare each global threshold
#    with a direct sum of the qualifying cell areas and test the input checks.
#
#  Inputs
#    Six latitude bands with cells on both fronts, either front and neither.
#    Coastal cells have higher counts than every ocean cell.
#
#  Outputs
#    Write synthetic rasters, run records and tables in a temporary directory.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_exposure_thresholds.R
# ==============================================================================

# --- 1) Prepare an isolated checkout with a small grid and known counts -------

root <- getwd()
work <- tempfile("roadmap-thresholds-")
stopifnot(dir.create(work), dir.create(file.path(work, "R")))
helpers <- c("recorded_inputs.R", "roadmap_analysis.R", "exposure_grid.R", "exposure_thresholds.R")
stopifnot(all(file.copy(file.path("R", helpers), file.path(work, "R"))))
setwd(work)
source("R/roadmap_analysis.R")
source("R/exposure_grid.R")
source("R/exposure_thresholds.R")

grid <- terra::rast(ncols = 6, nrows = 6, xmin = -3, xmax = 3,
                    ymin = -90, ymax = 90, crs = "EPSG:4326")
velocity <- rep(c(1, 1, 0, 0, 0, 0), 6)
thermal <- rep(c(0, 1, 1, 0, 0, 0), 6)
ocean <- rep(c(1, 1, 1, 1, 1, 0), 6)
fronts <- cbind(velocity, thermal, union = velocity | thermal)
masks <- terra::setValues(terra::rast(grid, nlyrs = 4), cbind(fronts, ocean))
names(masks) <- c("velocity", "thermal", "union", "ocean")

# Include ties at 23, both adjacent counts and gaps in the distribution.
# The southern polar band has ocean area but no positive cells.
counts <- c(
   0, 23, 24,  1,  2, 99,
   0, 23, 25,  1,  0, 99,
  43, 23, 23,  0, 24, 99,
   0,  0,  1,  2,  0, 99,
   0, 23, 20,  1,  2, 99,
   0,  0,  0,  0,  0, 99
)
stopifnot(quantile(counts[ocean == 1 & counts > 0], 0.75) == 23)
exposure <- terra::setValues(grid, counts)
terra::writeRaster(masks, "front_masks.tif")
terra::writeRaster(exposure, "species_exposure.tif")

# --- 2) Produce the reference tables with the existing Step 07 script ---------

#' Run the original stage with the test grid and temporary file paths
#' @param script Pipeline filename.
#' @param output Empty output directory relative to the test checkout.
#' @return The stage environment.
run_stage <- function(script, output) {
  stage <- new.env()
  sys.source("R/roadmap_analysis.R", envir = stage)
  stage$commandArgs <- function(trailingOnly) c(output, ".", ".")
  stage$roadmap_grid <- function() terra::rast(grid)
  sys.source(file.path(root, "scripts/pipeline", script), envir = stage)
  stage
}

tables <- "outputs/tables/main"
records <- "outputs/provenance/fronts-analysis-106-f0cd107"
stopifnot(dir.create(tables, recursive = TRUE), dir.create(file.path(records, "tables"),
                                                        recursive = TRUE))
reference <- run_stage("07_summarize_inside_outside_area.R", tables)
paths <- c(file.path(records, "tables/input_files.csv"),
           file.path(tables, "area_stats_inside_outside_by_lat_band.csv"),
           file.path(tables, "high_exposure_inside_outside_by_lat_band.csv"))
stopifnot(file.copy(file.path(tables, "input_files.csv"), paths[1]))
hashes <- vapply(paths, digest::digest, character(1), file = TRUE,
                 algo = "sha256", serialize = FALSE)
writeLines(paste(hashes, paths, sep = "  "), file.path(records, "SHA256SUMS"))

script <- "10_exposure_thresholds.R"
stopifnot(dir.create("thresholds"))
analysis <- run_stage(script, "thresholds")
exact <- read.csv("thresholds/exposure_distribution.csv")
thresholds <- read.csv("thresholds/exposure_thresholds.csv")
stopifnot(
  nrow(exact) == 30 * 44, nrow(thresholds) == 30 * 43,
  all(thresholds$figure_1_upper_class == (thresholds$minimum_exposed_species == 24)),
  all(exact$inside_cells[exact$exposed_species == 3] == 0),
  all(exact$outside_cells[exact$exposed_species == 3] == 0)
)
message("PASS  Zero through 43 species, ties at 23, absent counts and land exclusion")

# --- 3) Check cell counts, area and percentages directly from the grid --------

km2 <- terra::values(terra::cellSize(grid, unit = "km"), mat = FALSE)
for (front in colnames(fronts)) {
  for (zone in c("inside", "outside")) {
    keep <- ocean == 1 & fronts[, front] == (zone == "inside")
    for (type in c("exact", "cumulative")) {
      x <- if (type == "exact") exact else thresholds
      x <- x[x$front_definition == front & x$latitude_band == "global", ]
      levels <- if (type == "exact") x$exposed_species else x$minimum_exposed_species
      for (i in seq_along(levels)) {
        selected <- if (type == "exact") counts == levels[i] else counts >= levels[i]
        area <- sum(km2[keep & selected])
        stopifnot(
          x[[paste0(zone, "_cells")]][i] == sum(keep & selected),
          isTRUE(all.equal(x[[paste0(zone, "_area_km2")]][i], area)),
          isTRUE(all.equal(x[[paste0(zone, "_pct")]][i], 100 * area / sum(km2[keep])))
        )
      }
    }
  }
}
global <- subset(thresholds, front_definition == "union" & latitude_band == "global")
polar <- subset(thresholds, latitude_band == "polar_south")
stopifnot(
  all(global$inside_cells[23:25] == c(8, 3, 2)),
  all(global$outside_cells[23:25] == c(1, 1, 0)),
  is.na(global$inside_to_outside_ratio[25]),
  all(polar$inside_pct == 0), all(polar$outside_pct == 0),
  all(is.na(polar$inside_to_outside_ratio))
)
message("PASS  Direct sums for every threshold, including 23, 24 and 25 species")

# --- 4) Reject an occupied destination and a different mask file --------------

occupied <- try(run_stage(script, "thresholds"), silent = TRUE)
stopifnot(inherits(occupied, "try-error"), grepl("empty output directory", occupied))
stopifnot(dir.create("mismatch"))
cat("different input", file = "front_masks.tif", append = TRUE)
wrong_mask <- try(run_stage(script, "mismatch"), silent = TRUE)
stopifnot(inherits(wrong_mask, "try-error"), grepl("Checksum differs", wrong_mask),
          length(list.files("mismatch")) == 0)
setwd(root)
message("PASS  Existing outputs and mismatched inputs rejected before writing")
