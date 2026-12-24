#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check the front definitions
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Check the optional velocity and thermal rebuilds with known daily
#    values, threshold ties and patches on the native grid.
#
#  Inputs
#    Two synthetic FSLE stacks and a persistence raster built below.
#
#  Outputs
#    Write the stacks, percentages and polygons to R's temporary directory.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_fronts.R
# ==============================================================================

source("R/fsle_quartiles_global_hpc.R")
source("R/front_hotspot_polygons.R")

work <- tempfile("roadmap-fronts-")
stopifnot(dir.create(work))

# --- 1) Check daily FSLE quartiles and the common layer denominator -----------

# Both stacks have one valid day and one entirely missing day. Changing
# the magnitude and order between days tests the daily absolute values.
grid <- terra::rast(nrows = 2, ncols = 3, xmin = 0, xmax = 3, ymin = 0, ymax = 2,
                    crs = "EPSG:4326")
days <- list(c(-5, 4, 3, 2, 1, NA), c(10, 20, 30, 40, -50, NA))
paths <- file.path(work, c("first.tif", "second.tif"))
for (i in seq_along(days)) {
  stack <- c(terra::setValues(grid, days[[i]]), terra::setValues(grid, NA_real_))
  terra::writeRaster(stack, paths[i])
}

result <- suppressMessages(compute_fsle_quartile_persistence(
  fsle_dir = work, fsle_files = paths, outdir = file.path(work, "fsle"), n_cores = 1
))

# The fifth cell moves from the lower to the upper class. A cell tied
# at the daily 75th percentile stays in the middle class.
expected <- cbind(
  lower = c(25, 25, 0, 25, 25, NA),
  middle = c(0, 25, 50, 25, 0, NA),
  upper = c(25, 0, 0, 0, 25, NA)
)
observed <- terra::values(c(result$q1_pct, result$q2_pct, result$q3_pct))
stopifnot(result$total_days == 4, isTRUE(all.equal(unname(observed), unname(expected))))
message("PASS  Daily absolute FSLE quartiles, missing cells and four-layer denominator")

# --- 2) Check the strict velocity cutoff on the native grid -------------------

# The first two runs of ten cells touch at one corner. A separate row
# has 19 cells. Another 16 values lie exactly on the 50% cutoff.
native <- terra::rast(nrows = 12, ncols = 20, xmin = 0, xmax = 20,
                      ymin = 0, ymax = 12, crs = "EPSG:4326")
connected <- c(1:10, 31:40)
small <- 61:79
persistence <- c(rep(1, 200), rep(0, 40))
persistence[81:96] <- 50
persistence[c(connected, small)] <- 60
path <- file.path(work, "persistence.tif")
terra::writeRaster(terra::setValues(native, persistence), path)

velocity <- make_front_polygon(
  path, cutoff = 50, cutoff_type = "absolute", outdir = work, verbose = FALSE
)
mask <- terra::rasterize(velocity$terra, native, field = 1)
stopifnot(identical(which(!is.na(terra::values(mask, mat = FALSE))), c(connected, small)))
message("PASS  Velocity persistence strictly above 50%")

# --- 3) Check the positive-only thermal cutoff and patch size -----------------

# Q75 is 50 among positive cells and 1 when zeros are included.
# Eight-neighbor connectivity joins the two runs into exactly 20 cells.
thermal <- make_front_polygon(
  path, cutoff = 0.75, cutoff_type = "quantile", outdir = work,
  remove_small_patches = TRUE, min_patch_cells = 20, verbose = FALSE
)
mask <- terra::rasterize(thermal$terra, native, field = 1)
stopifnot(
  thermal$cutoff_effective == 50,
  identical(which(!is.na(terra::values(mask, mat = FALSE))), connected)
)
message("PASS  Thermal Q75, diagonal connectivity and minimum patch size")
