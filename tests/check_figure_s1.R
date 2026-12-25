#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check Figure S1 front classes and areas
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Test both front definitions on a small grid, then compare the
#    saved Figure S1 areas and input hashes with the original records.
#
#  Inputs
#    The local Figure S1 products, latitude comparisons and Figure 1
#    inventory. The original maps stay on GRIT.
#
#  Outputs
#    Run the grid checks in temporary storage. Leave the saved files in place.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_figure_s1.R
# ==============================================================================

source("R/recorded_inputs.R")
source("tests/publication_inventory.R")
source("R/exposure_grid.R")
source("R/front_overlap.R")

# --- 1) Put each front combination and a coastal cell in every band -----------

template <- terra::rast(nrow = 6, ncol = 5, xmin = -180, xmax = 180,
                        ymin = -90, ymax = 90, crs = "EPSG:4326")
masks <- terra::rast(template, nlyrs = 4)
names(masks) <- c("velocity", "thermal", "union", "ocean")
cells <- rbind(c(0, 0, 0, 1), c(1, 0, 1, 1), c(0, 1, 1, 1), c(1, 1, 1, 1), c(1, 1, 1, 0))
terra::values(masks) <- cells[rep(1:5, 6), ]
# Latitude centres run from 75 N to 75 S, one row per hemispheric band.
bands <- list(global = 1:6, tropics = 3:4, temperate = c(2, 5), polar = c(1, 6),
              tropics_north = 3, tropics_south = 4, temperate_north = 2, temperate_south = 5,
              polar_north = 1, polar_south = 6)
area <- as.matrix(terra::cellSize(template, unit = "km"), wide = TRUE)
reference <- do.call(rbind, lapply(names(bands), function(band) {
  rows <- bands[[band]]
  data.frame(latitude_band = band, front_zone = c("neither", "velocity_only", "thermal_only", "both"),
             ocean_cells = length(rows), ocean_area_km2 = colSums(area[rows, 1:4, drop = FALSE]))
}))
result <- front_overlap_grid(masks, reference)
stopifnot(all(terra::values(result$display)[, 1] == rep(0:4, 6)), identical(result$areas, reference))
message("PASS  Four front classes, excluded coastal cells and 40 area checks")

# --- 2) Reject a changed union, misplaced area or incorrect cell count --------

invalid <- cells
colnames(invalid) <- names(masks)
invalid[4, "union"] <- 0
stopifnot(inherits(try(front_overlap_class(invalid), silent = TRUE), "try-error"))
for (field in c("ocean_cells", "ocean_area_km2")) {
  changed <- reference
  changed[[field]][1] <- 0
  stopifnot(inherits(try(front_overlap_grid(masks, changed), silent = TRUE), "try-error"))
}
message("PASS  Inconsistent masks, areas and counts rejected")

# A changed input must fail the hash check before any figure is written.
# Use the temporary directory to check the overwrite guard separately.
script <- "scripts/pipeline/plot_figure_s1.R"
work <- tempfile("roadmap-s1-")
stopifnot(dir.create(work))
writeLines("changed", file.path(work, "front_masks.tif"))
outdir <- file.path(work, "figure")
#' Capture the diagnostic for an invalid rendering request
#' @param path Requested destination.
#' @return The console output from the local plotting command.
run <- function(path) {
  suppressWarnings(system2(file.path(R.home("bin"), "Rscript"),
                           c("--vanilla", script, shQuote(path), shQuote(work)),
                           stdout = TRUE, stderr = TRUE))
}
stopifnot(any(grepl("Checksum differs", run(outdir))), !file.exists(outdir),
          any(grepl("Choose a new output directory", run(work))))
message("PASS  Changed inputs and existing destinations rejected")

# --- 3) Match the spatial hashes and the local plotting inputs ----------------

saved <- "outputs/figures/supplement/figure_s1"
files <- read.csv(file.path(saved, "input_files.csv"))
records <- "outputs/provenance/fronts-analysis-106-1237b03"
inventory <- file.path(records, "figure/input_files.csv")
checks <- read.table(file.path(records, "SHA256SUMS"), colClasses = "character")
verify_recorded_files(inventory, checks$V1[checks$V2 == inventory])
original <- read.csv(inventory)
spatial <- match(c("front_masks.tif", "land.rds"), basename(original$path))
stopifnot(nrow(files) == 10, !anyDuplicated(files$path),
          identical(files$path[1:2], original$path[spatial]),
          identical(files$sha256[1:2], original$sha256[spatial]))
verify_publication(files$path[-(1:2)], files$sha256[-(1:2)])
message("PASS  Step 03 masks and land records, area input and plotting scripts")

# --- 4) Recover both front footprints and the combined ocean domain -----------

areas <- read.csv(file.path(saved, "figure_s1_data.csv"))
recorded <- read.csv("outputs/tables/robustness/front_overlap_by_latitude.csv")
global <- recorded[recorded$latitude_band == "global", ]
zones <- c("thermal_only", "velocity_only", "both", "neither")
stopifnot(identical(areas$front_zone, zones),
          isTRUE(all.equal(areas, global[match(zones, global$front_zone), names(areas)],
                           check.attributes = FALSE)))
reference <- read.csv("outputs/tables/main/area_stats_inside_outside_by_lat_band.csv")
inside <- reference[reference$zone == "inside" & reference$band == "global", ]
keep <- list(thermal = c(1, 3), velocity = c(2, 3), union = 1:3)
for (front in names(keep)) {
  index <- keep[[front]]
  expected <- inside[inside$front == front, ]
  stopifnot(nrow(expected) == 1, sum(areas$ocean_cells[index]) == expected$ocean_cells,
            isTRUE(all.equal(sum(areas$ocean_area_km2[index]), expected$area_km2)))
}
pdf <- file.path(saved, "figure_s1.pdf")
png <- file.path(saved, "figure_s1.png")
stopifnot(identical(readBin(pdf, "raw", 4), charToRaw("%PDF")),
          identical(readBin(png, "raw", 4), as.raw(c(137, 80, 78, 71))))
message("PASS  Four recorded areas, thermal and velocity footprints, union and both formats")
