#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check species and group sensitivity
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Compare each omission and group selection with a fresh sum of the
#    retained maps. Use the original area script for the full cohort.
#
#  Inputs
#    A synthetic 106-species batch spanning two row blocks. The grid has
#    both front types, six latitude bands and coastal cells with high counts.
#
#  Outputs
#    Write rasters, input records and comparison tables under a temporary
#    directory. Leave the original maps and analysis tables in place.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_species_sensitivity.R
# ==============================================================================

# --- 1) Prepare 106 small maps and an independent full count raster -----------

root <- getwd()
work <- tempfile("roadmap-species-")
records <- "outputs/provenance/fronts-analysis-106-f0cd107"
tables <- "outputs/tables/main"
dirs <- c("R", "config", "metadata", "maps", "results", tables, "outputs/tables/qc",
          file.path(records, "tables"), file.path(records, "exposure"))
for (path in dirs) stopifnot(dir.create(file.path(work, path), recursive = TRUE))
helpers <- c("roadmap_analysis.R", "exposure_grid.R", "species_sensitivity.R")
stopifnot(all(file.copy(file.path("R", helpers), file.path(work, "R"))))
setwd(work)
source("R/roadmap_analysis.R")
source("R/exposure_grid.R")
source("R/species_sensitivity.R")

grid <- terra::rast(ncols = 6, nrows = 36, xmin = -3, xmax = 3,
                    ymin = -90, ymax = 90, crs = "EPSG:4326")
velocity <- rep(c(1, 1, 0, 0, 0, 0), 36)
thermal <- rep(c(0, 1, 1, 0, 0, 0), 36)
ocean <- rep(c(1, 1, 1, 1, 1, 0), 36)
fronts <- cbind(velocity, thermal, union = velocity | thermal)
masks <- terra::setValues(terra::rast(grid, nlyrs = 4), cbind(fronts, ocean))
names(masks) <- c("velocity", "thermal", "union", "ocean")
terra::writeRaster(masks, "front_masks.tif")

# Ties at 23 keep the upper quartile at 23. The last column is land.
# Rotate the positive records among 102 species and keep four zero maps.
counts <- rep(c(
   0, 23, 24,  1,  2, 99,
   0, 23, 25,  1,  0, 99,
  43, 23, 23,  0, 24, 99,
   0,  0,  1,  2,  0, 99,
   0, 23, 20,  1,  2, 99,
   0,  0,  0,  0,  0, 99
), 6)
hours <- matrix(0, nrow = length(counts), ncol = 106)
hours[seq(1, nrow(hours), by = 6), ] <- NA_real_
for (i in which(counts > 0)) {
  columns <- (i + seq_len(counts[i])) %% 102L + 1L
  hours[i, columns] <- 0.5
}
exposed <- !is.na(hours) & hours > 0
stopifnot(all(rowSums(exposed) == counts), sum(colSums(exposed) > 0) == 102,
          quantile(counts[ocean == 1 & counts > 0], 0.75) == 23)
terra::writeRaster(terra::setValues(grid, counts), "species_exposure.tif")
files <- paste0("map-", seq_len(106), ".tif")
for (i in seq_along(files)) {
  terra::writeRaster(terra::setValues(grid, hours[, i]), file.path("maps", files[i]))
}

# --- 2) Build the temporary species handoff and recorded input checksums ------

sha256 <- function(paths) {
  vapply(paths, digest::digest, character(1), file = TRUE, algo = "sha256",
         serialize = FALSE, USE.NAMES = FALSE)
}
species <- data.frame(
  scientific_name = paste("Species", seq_len(106)), aphia_id = seq_len(106),
  taxonomic_group = rep(c("Seabirds", "Fish", "Seals", "Turtles", "Whales"), c(40, 51, 7, 4, 4)),
  range_source = rep(c("BirdLife", "AquaX"), c(40, 66)), gears = "fixed_gear",
  output_filename = files, positive_effort = colSums(exposed) > 0,
  map_sha256 = sha256(file.path("maps", files))
)
groups <- data.frame(
  grouping = rep(c("taxonomic_group", "range_source"), c(5, 2)),
  group = c(unique(species$taxonomic_group), unique(species$range_source)),
  mapped = c(40, 51, 7, 4, 4, 40, 66), zero_effort = c(0, 0, 0, 0, 4, 0, 4)
)
groups$positive_effort <- groups$mapped - groups$zero_effort
groups$remaining_if_omitted <- 106 - groups$mapped
qc <- data.frame(species, positive_cells = colSums(exposed),
                 zero_effort_range_cells = colSums(hours == 0, na.rm = TRUE),
                 outside_range_cells = colSums(is.na(hours)))
qc_path <- "outputs/tables/qc/species_exposure_qc.csv"
write.csv(qc, qc_path, row.names = FALSE)
maps <- data.frame(path = files, sha256 = species$map_sha256)
map_path <- file.path(records, "exposure/input_files.csv")
write.csv(maps[106:1, ], map_path, row.names = FALSE)
write.csv(species, "metadata/sensitivity_species.csv", row.names = FALSE)
write.csv(groups, "metadata/sensitivity_groups.csv", row.names = FALSE)
write.csv(data.frame(input = "qc", sha256 = sha256(qc_path)),
          "metadata/input_files.csv", row.names = FALSE)
metadata <- list.files("metadata", full.names = TRUE)
writeLines(paste(sha256(metadata), basename(metadata)), "config/sensitivity-inputs.sha256")

# --- 3) Run Steps 07 and 11 with the test grid and original stage scripts -----

#' Supply temporary paths and a small grid to a pipeline script
#' @param script R filename under scripts/pipeline.
#' @param args Arguments in the same order as a direct R call.
#' @return The stage environment.
run_stage <- function(script, args) {
  stage <- new.env()
  sys.source("R/roadmap_analysis.R", envir = stage)
  stage$commandArgs <- function(trailingOnly) args
  stage$roadmap_grid <- function() terra::rast(grid)
  sys.source(file.path(root, "scripts/pipeline", script), envir = stage)
  stage
}
original <- run_stage("07_summarize_inside_outside_area.R", c(tables, ".", "."))
inventory <- file.path(records, "tables/input_files.csv")
stopifnot(file.copy(file.path(tables, "input_files.csv"), inventory))
paths <- c(inventory, map_path, qc_path,
           file.path(tables, "high_exposure_inside_outside_by_lat_band.csv"),
           file.path(tables, "inside_outside_exposure_ratio_summary.csv"))
writeLines(paste(sha256(paths), paths), file.path(records, "SHA256SUMS"))

script <- "11_species_sensitivity.R"
args <- c("results", ".", ".", "maps", "metadata")
stage <- run_stage(script, args)
full <- read.csv("results/full_cohort.csv")
single <- read.csv("results/species_leave_one_out.csv")
grouped <- read.csv("results/group_sensitivity.csv")
stopifnot(nrow(full) == 60, nrow(single) == 106 * 60, nrow(grouped) == 14 * 60)

# --- 4) Recalculate all 121 cohorts by adding only the retained maps ----------

# Identify the ocean cells directly from their latitudes and membership
# in the two original fronts. No binned count totals enter this check.
lat <- terra::yFromRow(grid, terra::rowFromCell(grid, seq_len(terra::ncell(grid))))
band <- ifelse(abs(lat) <= 23.5, "tropics", ifelse(abs(lat) <= 60, "temperate", "polar"))
hemisphere <- paste0(band, ifelse(lat > 0, "_north", "_south"))
km2 <- terra::values(terra::cellSize(grid, unit = "km"), mat = FALSE)
zones <- lapply(c("inside", "outside"), function(zone) {
  vapply(seq_len(nrow(full)), function(i) {
    region <- full$latitude_band[i]
    selected <- region == "global" | band == region | hemisphere == region
    inside <- fronts[, full$front_definition[i]] == 1
    km2 * (ocean == 1 & selected & inside == (zone == "inside"))
  }, numeric(length(km2)))
})
names(zones) <- c("inside", "outside")
all_rows <- rbind(full, single[names(full)], grouped)
cases <- split(all_rows, interaction(all_rows$comparison, all_rows$grouping,
                                     all_rows$member, drop = TRUE))
stopifnot(length(cases) == 121)

for (x in cases) {
  keep <- rep(TRUE, nrow(species))
  if (x$comparison[1] != "full") {
    selected <- species[[x$grouping[1]]] == x$member[1]
    keep <- if (x$comparison[1] == "group_only") selected else !selected
  }
  total <- rowSums(exposed[, keep, drop = FALSE])
  positive <- total[ocean == 1 & total > 0]
  q75 <- if (length(positive)) quantile(positive, 0.75, names = FALSE) else NA_real_
  limit <- ifelse(x$threshold_rule == "fixed", 23, q75)
  stopifnot(
    all(x$n_species == sum(keep)), all(x$maximum_exposed_species == max(0, positive)),
    identical(x$front_definition, full$front_definition),
    identical(x$latitude_band, full$latitude_band),
    isTRUE(all.equal(x$upper_quartile_cutoff, as.numeric(limit)))
  )

  shares <- list()
  for (zone in names(zones)) {
    weights <- zones[[zone]]
    high <- colSums(weights * (total > 23))
    dynamic <- x$threshold_rule == "cohort"
    high[dynamic] <- colSums(weights * (total > q75))[dynamic]
    shares[[zone]] <- high / colSums(weights)
    stopifnot(
      isTRUE(all.equal(x[[paste0(zone, "_high_exposure_area_km2")]], high)),
      isTRUE(all.equal(x[[paste0(zone, "_area_weighted_mean_exposed_species")]],
                       colSums(weights * total) / colSums(weights))),
      isTRUE(all.equal(x[[paste0(zone, "_exposed_ocean_area_pct")]],
                       100 * colSums(weights * (total > 0)) / colSums(weights)))
    )
  }
  ratio <- shares$inside / ifelse(shares$outside > 0, shares$outside, NA_real_)
  stopifnot(isTRUE(all.equal(x$high_exposure_inside_to_outside_ratio, ratio)),
            isTRUE(all.equal(x$ratio_change_from_full,
                             ratio - full$high_exposure_inside_to_outside_ratio)))
}
message("PASS  Direct sums for all 106 omissions and 14 group comparisons under both rules")

# --- 5) Check zero effort, coincident groups and refusal of changed inputs ----

zero <- single[!single$positive_effort, ]
empty <- subset(grouped, comparison == "group_only" & member == "Whales")
birds <- subset(grouped, member == "Seabirds")
source_birds <- subset(grouped, member == "BirdLife")
stopifnot(
  nrow(zero) == 4 * 60, all(zero$inside_high_area_change_km2 == 0),
  all(zero$outside_high_area_change_km2 == 0),
  all(is.na(empty$cohort_q75)), all(is.na(empty$high_exposure_inside_to_outside_ratio)),
  all(empty$inside_high_exposure_area_km2[empty$threshold_rule == "fixed"] == 0),
  identical(birds$inside_high_exposure_area_km2, source_birds$inside_high_exposure_area_km2),
  identical(birds$outside_high_exposure_area_km2, source_birds$outside_high_exposure_area_km2)
)
occupied <- try(run_stage(script, args), silent = TRUE)
stopifnot(inherits(occupied, "try-error"), grepl("empty output directory", occupied))
args[1] <- "rejected"
stopifnot(dir.create(args[1]))
cat("changed", file = file.path("maps", files[1]), append = TRUE)
changed <- try(run_stage(script, args), silent = TRUE)
stopifnot(inherits(changed, "try-error"), grepl("Checksum differs", changed),
          !length(list.files(args[1])))
setwd(root)
message("PASS  Zero effort, identical groups, occupied output and changed map")
