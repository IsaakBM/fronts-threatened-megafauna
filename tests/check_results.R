#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Verify the saved full-paper results
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Check the recorded species counts, Figure 1 breaks and area comparisons
#    against the files retained from the 106-species analysis.
#
#  Inputs
#    The tracked products and provenance for fronts-analysis-106-1237b03.
#
#  Outputs
#    Report differences to the console. Read all products in place.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_results.R
# ==============================================================================

source("R/roadmap_analysis.R")

# --- 1) Verify the recorded files and the shared inputs to Steps 07 and 09 ----

run_dir <- "outputs/provenance/fronts-analysis-106-1237b03"
checks <- read.table(file.path(run_dir, "SHA256SUMS"), colClasses = "character",
                     col.names = c("sha256", "path"))
stopifnot(nrow(checks) == 28, !anyDuplicated(checks$path))
for (i in seq_len(nrow(checks))) {
  path <- checks$path[i]
  if (!file.exists(path)) stop("Missing recorded file: ", path)
  hash <- digest::digest(path, algo = "sha256", file = TRUE, serialize = FALSE)
  if (hash != checks$sha256[i]) stop("Checksum differs for ", path)
}

tables <- read.csv(file.path(run_dir, "tables/input_files.csv"))
figure <- read.csv(file.path(run_dir, "figure/input_files.csv"))
shared <- c("front_masks.tif", "species_exposure.tif")
table_hash <- tables$sha256[match(shared, basename(tables$path))]
figure_hash <- figure$sha256[match(shared, basename(figure$path))]
raster_path <- "outputs/exposure/species_exposure.tif"
stopifnot(
  !anyNA(table_hash), identical(table_hash, figure_hash),
  identical(table_hash[2], checks$sha256[checks$path == raster_path])
)
message("PASS  Recorded files and common mask and exposure inputs")

# --- 2) Reconcile the species checks with the full count raster ---------------

manifest <- read.csv(file.path(run_dir, "exposure/species_manifest.csv"),
                     colClasses = "character")
qc <- read.csv("outputs/tables/qc/species_exposure_qc.csv")
complete <- manifest$status == "complete"
zero <- c("Synthliboramphus craveri", "Leucocarbo carunculatus",
          "Spheniscus mendiculus", "Arctocephalus galapagoensis")

stopifnot(
  nrow(manifest) == 107, nrow(qc) == 106, !anyDuplicated(manifest$scientific_name),
  identical(manifest$scientific_name[!complete], "Neophoca cinerea"),
  manifest$status[!complete] == "pending_range",
  identical(manifest$scientific_name[complete], qc$scientific_name),
  identical(qc$aquax_range_rule, manifest$aquax_range_rule[complete]),
  all(qc$aquax_range_rule[qc$range_source == "AquaX"] == "positive"),
  all(is.na(qc$aquax_range_rule[qc$range_source == "BirdLife"])),
  sum(qc$range_source == "AquaX") == 66, sum(qc$range_source == "BirdLife") == 40,
  sum(qc$positive_cells > 0) == 102,
  setequal(qc$scientific_name[qc$positive_cells == 0], zero)
)

# Step 06 counts every grid cell before the land exclusion. Summing the
# raster across cells must give the same total as summing across species.
counts <- roadmap_raster(raster_path)
stopifnot(
  all(qc$positive_cells + qc$zero_effort_range_cells +
        qc$outside_range_cells == terra::ncell(counts)),
  terra::global(counts, "sum")[[1]] == sum(qc$positive_cells)
)
message("PASS  106 maps, 102 species with positive effort and four with zero effort")

# --- 3) Reproduce the paired comparisons from the saved area totals -----------

area <- read.csv("outputs/tables/main/area_stats_inside_outside_by_lat_band.csv")
ratios <- read.csv("outputs/tables/main/inside_outside_exposure_ratio_summary.csv")
high <- read.csv("outputs/tables/main/high_exposure_inside_outside_by_lat_band.csv")

# Match zones by front and band, even if the outside rows change order.
inside <- area[area$zone == "inside", ]
outside <- area[area$zone == "outside", ]
reordered <- rbind(inside, outside[rev(seq_len(nrow(outside))), ])
rebuilt <- roadmap_exposure_ratios(reordered)
stopifnot(
  nrow(area) == 60, nrow(ratios) == 30, nrow(high) == 30,
  isTRUE(all.equal(rebuilt, ratios, tolerance = 1e-10))
)
message("PASS  Paired area and mean richness comparisons for all fronts and bands")

# --- 4) Match the high-exposure areas to Figure 1 and the zone totals ---------

settings <- readLines(file.path(run_dir, "figure/settings.txt"))
label <- "Shared quartile breaks from positive ocean cells: "
line <- settings[startsWith(settings, label)]
stopifnot(length(line) == 1L)
breaks <- as.numeric(strsplit(substring(line, nchar(label) + 1L), ", ")[[1]])
stopifnot(
  identical(breaks, c(1, 14, 17, 21, 43)),
  all(high$upper_quartile_cutoff == breaks[4]),
  all(high$minimum_high_exposure_species == 22)
)

# The original area CSV omits the upper-class areas. Recover only those
# numerators from the high-exposure CSV and use the original denominators.
keys <- paste(high$front_definition, high$latitude_band)
rows <- match(paste(area$front, area$band), keys)
stopifnot(!anyDuplicated(keys), !anyNA(rows))
area$high_exposure_area_km2 <- ifelse(
  area$zone == "inside",
  high$inside_high_exposure_area_km2[rows],
  high$outside_high_exposure_area_km2[rows]
)
stopifnot(
  all(area$high_exposure_area_km2 >= 0),
  all(area$high_exposure_area_km2 <= area$exposed_area_km2)
)

# The two tables were computed separately. Allow for rounding in the
# saved areas and check every percentage, including undefined polar ratios.
comparison <- roadmap_high_exposure_summary(area, breaks[4])
stopifnot(isTRUE(all.equal(comparison, high, tolerance = 1e-8)))
global <- subset(comparison, front_definition == "union" & latitude_band == "global")
stopifnot(
  nrow(global) == 1,
  round(global$inside_ocean_area_high_exposure_pct, 2) == 17.97,
  round(global$outside_ocean_area_high_exposure_pct, 2) == 11.67,
  round(global$high_exposure_inside_to_outside_ratio, 6) == 1.539009,
  round(global$high_exposure_relative_difference_pct, 2) == 53.90,
  round(global$share_of_ocean_area_inside_fronts_pct, 2) == 27.25,
  round(global$share_of_high_exposure_area_inside_fronts_pct, 2) == 36.57
)
message("PASS  Figure 1 upper class and global high-exposure ratio of 1.539009")
