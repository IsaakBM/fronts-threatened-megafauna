#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check Figure S5 and Table S3
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Compare Steps 12 and 13 with direct cell sums on an artificial ocean.
#    Concentrate the highest counts near the equator so that the area-weighted
#    and original quartiles differ.
#
#  Inputs
#    A six-column grid spanning two row blocks, 106 small species maps and
#    reference tables produced by the original Steps 07 and 10.
#
#  Outputs
#    Write all fixtures and stage outputs in a temporary directory.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_supplement_analyses.R
# ==============================================================================

# --- 1) Create a grid with separate front zones and unequal cell areas --------

root <- getwd()
work <- tempfile("roadmap-supplement-")
records <- "outputs/provenance/fronts-analysis-106-f0cd107"
tables <- "outputs/tables/main"
dirs <- c("R", "config", "metadata", "maps", tables, "outputs/tables/qc",
          file.path(records, "tables"), file.path(records, "exposure"))
for (path in dirs) stopifnot(dir.create(file.path(work, path), recursive = TRUE))
helpers <- c("roadmap_analysis.R", "exposure_grid.R", "exposure_thresholds.R",
             "recorded_inputs.R", "species_front_exposure.R", "table_s3.R")
stopifnot(all(file.copy(file.path("R", helpers), file.path(work, "R"))))
setwd(work)

grid <- terra::rast(ncols = 6, nrows = 36, xmin = -3, xmax = 3,
                    ymin = -90, ymax = 90, crs = "EPSG:4326")
cells <- seq_len(terra::ncell(grid))
lat <- terra::yFromRow(grid, terra::rowFromCell(grid, cells))
km2 <- terra::values(terra::cellSize(grid, unit = "km"), mat = FALSE)
column <- terra::colFromCell(grid, cells)
velocity <- column %in% 1:2
thermal <- column %in% 2:3
fronts <- cbind(velocity, thermal, union = velocity | thermal)
ocean <- column != 6
masks <- terra::setValues(terra::rast(grid, nlyrs = 4), 1L * cbind(fronts, ocean))
names(masks) <- c("velocity", "thermal", "union", "ocean")
terra::writeRaster(masks, "front_masks.tif")

counts <- rep(c(0, 23, 20, 2, 1, 97), 36)
equatorial <- abs(lat) < 35 & column %in% 3:4
counts[equatorial] <- ifelse((lat[equatorial] > 0) == (column[equatorial] == 3), 25, 24)
counts[which(counts == 25)[1]] <- 43
positive <- ocean & counts > 0
stopifnot(quantile(counts[positive], 0.75) == 23)
terra::writeRaster(terra::setValues(grid, counts), "species_exposure.tif")

# --- 2) Include mapped zeros, absent ranges and one-sided comparisons ---------

hours <- matrix(0, nrow = length(cells), ncol = 106)
for (i in which(counts > 0)) {
  selected <- (i + seq_len(counts[i])) %% 100L + 1L
  if (column[i] == 2) selected[1:2] <- 101:102
  hours[i, selected] <- 0.5
}
hours[column > 3, 101] <- NA_real_
hours[column > 3, 104] <- NA_real_
hours[column <= 3, 105] <- NA_real_
hours[ocean, 106] <- NA_real_
# Give some species a narrower range without losing any positive hours.
hours[column == 1, 1:12] <- NA_real_
exposed <- !is.na(hours) & hours > 0
stopifnot(all(rowSums(exposed) == counts), sum(colSums(exposed) > 0) == 102)
files <- paste0("map-", seq_len(106), ".tif")
for (i in seq_along(files)) {
  terra::writeRaster(terra::setValues(grid, hours[, i]), file.path("maps", files[i]))
}

#' Hash the new test files in their supplied order
#' @param paths Temporary fixture paths.
#' @return SHA-256 values for the test inventories.
sha256 <- function(paths) {
  vapply(paths, digest::digest, character(1), file = TRUE, algo = "sha256",
         serialize = FALSE, USE.NAMES = FALSE)
}
species <- data.frame(
  scientific_name = paste("Species", seq_len(106)), common_name = paste("Test", seq_len(106)),
  aphia_id = seq_len(106), gears = "fixed_gear", output_filename = files,
  taxonomic_group = rep(c("Seabirds", "Fish", "Seals", "Turtles", "Whales"), c(40, 51, 7, 4, 4)),
  range_source = rep(c("BirdLife", "AquaX"), c(40, 66)),
  map_sha256 = sha256(file.path("maps", files)), positive_effort = colSums(exposed) > 0
)
metadata <- "metadata/sensitivity_species.csv"
write.csv(species, metadata, row.names = FALSE)
writeLines(paste(sha256(metadata), basename(metadata)), "config/sensitivity-inputs.sha256")
qc <- data.frame(species, positive_cells = colSums(exposed),
                 zero_effort_range_cells = colSums(hours == 0, na.rm = TRUE),
                 outside_range_cells = colSums(is.na(hours)))
qc_path <- "outputs/tables/qc/species_exposure_qc.csv"
write.csv(qc, qc_path, row.names = FALSE)
maps <- data.frame(path = files, sha256 = species$map_sha256)
map_path <- file.path(records, "exposure/input_files.csv")
write.csv(maps[106:1, ], map_path, row.names = FALSE)

# --- 3) Run the original area and threshold stages before Steps 12 and 13 -----

#' Run a pipeline script on the small grid
#' @param script Pipeline filename.
#' @param output Existing empty directory or new temporary path.
#' @param ... Remaining arguments in the usual order.
#' @return The stage environment, invisibly.
run_stage <- function(script, output, ...) {
  if (!dir.exists(output)) stopifnot(dir.create(output))
  args <- c(output, ...)
  stage <- new.env()
  sys.source("R/roadmap_analysis.R", envir = stage)
  stage$commandArgs <- function(trailingOnly) args
  stage$roadmap_grid <- function() terra::rast(grid)
  sys.source(file.path(root, "scripts/pipeline", script), envir = stage)
  invisible(stage)
}

run_stage("07_summarize_inside_outside_area.R", tables, ".", ".")
inventory <- file.path(records, "tables/input_files.csv")
stopifnot(file.copy(file.path(tables, "input_files.csv"), inventory))
paths <- c(inventory, map_path, qc_path,
           file.path(tables, "high_exposure_inside_outside_by_lat_band.csv"),
           file.path(tables, "area_stats_inside_outside_by_lat_band.csv"))
writeLines(paste(sha256(paths), paths), file.path(records, "SHA256SUMS"))
run_stage("10_exposure_thresholds.R", "thresholds", ".", ".")
step12 <- "12_species_front_exposure.R"
step13 <- "13_table_s3_sensitivity.R"
run_stage(step12, "species", ".", ".", "maps", "metadata")
run_stage(step13, "table-s3", "thresholds")
run_stage(step13, "regions", "--regions-only")

# --- 4) Check every species against its mapped ocean cells on each side -------

pairs <- read.csv("species/species_front_exposure.csv")
groups <- read.csv("species/species_front_groups.csv")
stopifnot(nrow(pairs) == 318, nrow(groups) == 18)
for (front in colnames(fronts)) {
  x <- pairs[pairs$front_definition == front, ]
  for (side in c("inside", "outside")) {
    keep <- ocean & fronts[, front] == (side == "inside")
    area <- km2[keep]
    mapped <- !is.na(hours[keep, ])
    effort <- exposed[keep, ]
    range_km2 <- colSums(mapped * area)
    exposed_km2 <- colSums(effort * area)
    share <- 100 * exposed_km2 / ifelse(range_km2 > 0, range_km2, NA_real_)
    stopifnot(
      all(x[[paste0(side, "_range_cells")]] == colSums(mapped)),
      all(x[[paste0(side, "_exposed_cells")]] == colSums(effort)),
      isTRUE(all.equal(x[[paste0(side, "_range_km2")]], range_km2)),
      isTRUE(all.equal(x[[paste0(side, "_exposed_km2")]], exposed_km2)),
      isTRUE(all.equal(x[[paste0(side, "_pct")]], share))
    )
  }
  ratio <- x$inside_pct / ifelse(x$outside_pct > 0, x$outside_pct, NA_real_)
  stopifnot(isTRUE(all.equal(ratio, x$inside_to_outside_ratio)),
            isTRUE(all.equal(x$inside_pct - x$outside_pct, x$difference_pp)))
}
x <- pairs[pairs$front_definition == "union", ]
all_species <- subset(groups, front_definition == "union" & taxonomic_group == "All species")
stopifnot(
  x$coverage[101] == "inside_only", is.na(x$difference_pp[101]),
  x$outside_pct[102] == 0, x$difference_pp[102] > 0, is.na(x$inside_to_outside_ratio[102]),
  x$difference_pp[103] == 0, is.na(x$inside_to_outside_ratio[103]),
  x$coverage[105] == "outside_only", is.na(x$inside_pct[105]),
  x$coverage[106] == "no_ocean_range", is.na(x$positive_ocean_effort[106]),
  all_species$paired == 102, all_species$unpaired == 4,
  isTRUE(all.equal(all_species$median_difference_pp, median(x$difference_pp, na.rm = TRUE)))
)
message("PASS  Direct area shares for 318 pairs, mapped zeros and missing geographic support")

# --- 5) Recalculate both Table S3 comparisons directly from the grid ----------

source("R/table_s3.R")
weighted <- read.csv("table-s3/area_weighted_threshold.csv")
regional <- read.csv("table-s3/leave_one_region_out.csv")
ordered <- order(counts[positive])
area <- km2[positive][ordered]
q75 <- counts[positive][ordered][which(cumsum(area) / sum(area) >= 0.75)[1]]
stopifnot(
  nrow(weighted) == 30, nrow(regional) == 18,
  identical(regional, read.csv("regions/leave_one_region_out.csv")),
  !file.exists("regions/area_weighted_threshold.csv"),
  area_weighted_q75(c(0, 1, 2, 3), c(500, 1, 2, 1)) == 2,
  inherits(try(area_weighted_q75(0:2, c(1, 0, 0)), silent = TRUE), "try-error"),
  q75 == 24, all(weighted$upper_quartile_cutoff == q75),
  all(weighted$minimum_high_exposure_species == 25), all(weighted$original_cutoff == 23)
)

pooled <- ifelse(abs(lat) <= 23.5, "tropics", ifelse(abs(lat) <= 60, "temperate", "polar"))
band <- paste0(pooled, ifelse(lat > 0, "_north", "_south"))
for (type in c("weighted", "regional")) {
  x <- if (type == "weighted") weighted else regional
  for (i in seq_len(nrow(x))) {
    if (type == "weighted") {
      region <- x$latitude_band[i]
      keep <- ocean & (region == "global" | pooled == region | band == region)
      upper <- counts > q75
    } else {
      keep <- ocean & band != x$omitted_region[i]
      upper <- counts >= 24
    }
    inside <- fronts[, x$front_definition[i]]
    shares <- numeric(2)
    for (j in 1:2) {
      side <- c("inside", "outside")[j]
      cells <- keep & inside == (j == 1)
      total <- sum(km2[cells])
      high <- sum(km2[cells & upper])
      shares[j] <- high / total
      stopifnot(
        isTRUE(all.equal(x[[paste0(side, "_ocean_area_km2")]][i], total)),
        isTRUE(all.equal(x[[paste0(side, "_high_exposure_area_km2")]][i], high))
      )
    }
    ratio <- if (shares[2] > 0) shares[1] / shares[2] else NA_real_
    stopifnot(isTRUE(all.equal(x$high_exposure_inside_to_outside_ratio[i], ratio)))
  }
}
message("PASS  Area-weighted Q75, strict ties and every five-region comparison")

# --- 6) Reject changed inputs and occupied destinations before writing --------

occupied <- try(run_stage(step12, "species", ".", ".", "maps", "metadata"), silent = TRUE)
stopifnot(inherits(occupied, "try-error"), grepl("empty output directory", occupied))
cat("changed", file = file.path("maps", files[1]), append = TRUE)
changed <- try(run_stage(step12, "bad-map", ".", ".", "maps", "metadata"), silent = TRUE)
stopifnot(inherits(changed, "try-error"), grepl("Checksum differs", changed),
          !length(list.files("bad-map")))

distribution <- "thresholds/exposure_distribution.csv"
exact <- read.csv(distribution)
write.csv(exact[-1, ], distribution, row.names = FALSE)
missing <- try(run_stage(step13, "bad-counts", "thresholds"), silent = TRUE)
stopifnot(inherits(missing, "try-error"), grepl("count bins", missing),
          !length(list.files("bad-counts")))
setwd(root)
message("PASS  Existing outputs, changed species files and incomplete count bins rejected")

# --- 7) Check the recorded regional comparisons by subtracting each omission --

# The analysis sums five bands. Independently subtract each omitted
# numerator and denominator from the recorded global totals.
recorded <- file.path(work, "recorded")
stopifnot(dir.create(recorded))
status <- system2(file.path(R.home("bin"), "Rscript"),
                  c("--vanilla", file.path("scripts/pipeline", step13), shQuote(recorded),
                    "--regions-only"))
stopifnot(status == 0)
result <- read.csv(file.path(recorded, "leave_one_region_out.csv"))
high <- read.csv(file.path(tables, "high_exposure_inside_outside_by_lat_band.csv"))
fields <- c("inside_ocean_area_km2", "outside_ocean_area_km2",
            "inside_high_exposure_area_km2", "outside_high_exposure_area_km2")
for (i in seq_len(nrow(result))) {
  x <- high[high$front_definition == result$front_definition[i], ]
  global <- x[x$latitude_band == "global", ]
  omitted <- x[x$latitude_band == result$omitted_region[i], ]
  left <- as.numeric(global[fields] - omitted[fields])
  ratio <- (left[3] / left[1]) / (left[4] / left[2])
  stopifnot(isTRUE(all.equal(left, as.numeric(result[i, fields]))),
            isTRUE(all.equal(ratio, result$high_exposure_inside_to_outside_ratio[i])),
            isTRUE(all.equal(ratio - global$high_exposure_inside_to_outside_ratio,
                             result$ratio_change_from_global[i])))
}
message("PASS  All 18 omissions agree with subtraction from the recorded global totals")
