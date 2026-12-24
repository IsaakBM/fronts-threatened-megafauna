#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Exposure inside and outside fronts for each species
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Compare the share of each species' mapped ocean range overlapping
#    positive recorded effort from its assigned gears for Figure S5.
#
#  Inputs
#    Original masks, count raster and 106 species maps, plus the verified
#    species metadata prepared in data-prep. Use the same paths as Step 11.
#
#  Outputs
#    species_front_exposure.csv, species_front_groups.csv, input_files.csv
#    and settings.txt in a separate empty directory.
#
#  Preview from the repository root (see docs/supplement-analyses.md)
#    DRY_RUN=1 bash scripts/runners/run_12_species_front_exposure.sh \
#      "$run_dir/species-fronts" "$front_dir" "$exposure_dir" \
#      "$overlap_dir" "$metadata_dir"
# ==============================================================================

source("R/roadmap_analysis.R")
source("R/exposure_grid.R", local = TRUE)
source("R/recorded_inputs.R", local = TRUE)
source("R/species_front_exposure.R", local = TRUE)

# --- 1) Match each species to the map used in the full-paper analysis ---------

args <- roadmap_args(c("OUTPUT_DIR", "FRONT_OUTPUT_DIR", "EXPOSURE_OUTPUT_DIR",
                       "SPECIES_OVERLAP_DIR", "SENSITIVITY_INPUT_DIR"))
outdir <- args[[1]]
tables <- supplement_inputs(species = TRUE)
handoff <- "config/sensitivity-inputs.sha256"
prepared <- read.table(handoff, col.names = c("sha256", "file"), colClasses = "character")
metadata <- file.path(args[[5]], "sensitivity_species.csv")
verify_recorded_files(metadata, prepared$sha256[prepared$file == basename(metadata)])

species <- read.csv(metadata, colClasses = "character")
qc <- read.csv(tables[["qc"]], colClasses = "character")
inventory <- read.csv(tables[["maps"]], colClasses = "character")
files <- species$output_filename
stopifnot(
  nrow(species) == 106, !anyDuplicated(species$scientific_name),
  !anyDuplicated(files), all(basename(files) == files), identical(files, qc$output_filename),
  identical(species$scientific_name, qc$scientific_name), identical(species$aphia_id, qc$aphia_id),
  identical(species$range_source, qc$range_source), identical(species$gears, qc$gears),
  identical(as.logical(species$positive_effort), as.numeric(qc$positive_cells) > 0),
  !anyDuplicated(basename(inventory$path)),
  identical(species$map_sha256, inventory$sha256[match(files, basename(inventory$path))])
)

# --- 2) Reconstruct the Step 06 totals before applying the ocean mask ---------

rasters <- c(file.path(args[[2]], "front_masks.tif"),
             file.path(args[[3]], "species_exposure.tif"))
inputs <- read.csv(tables[["rasters"]])
verify_recorded_files(rasters, inputs$sha256[match(basename(rasters), basename(inputs$path))])
paths <- file.path(args[[4]], files)
verify_recorded_files(paths, species$map_sha256)

masks <- roadmap_front_masks(rasters[1])
exposure <- roadmap_raster(rasters[2])
totals <- species_front_totals(lapply(paths, roadmap_raster), exposure, masks)
stopifnot(
  all(totals$positive_cells == as.numeric(qc$positive_cells)),
  all(totals$zero_effort_range_cells == as.numeric(qc$zero_effort_range_cells)),
  all(terra::ncell(exposure) - totals$positive_cells - totals$zero_effort_range_cells ==
        as.numeric(qc$outside_range_cells))
)
message("PASS  Full count raster and pre-mask checks for all 106 species")

# --- 3) Compare each range and check the species-area sums against Step 07 ----

labels <- species[c("scientific_name", "common_name", "aphia_id", "taxonomic_group", "range_source")]
labels$positive_effort_before_mask <- as.logical(species$positive_effort)
pairs <- species_front_comparisons(totals, labels)
groups <- species_front_groups(pairs)
stopifnot(
  nrow(pairs) == 318, !anyDuplicated(pairs[c("front_definition", "scientific_name")]),
  all(pairs$inside_exposed_cells <= pairs$inside_range_cells),
  all(pairs$outside_exposed_cells <= pairs$outside_range_cells),
  all(groups$paired == groups$higher_inside + groups$higher_outside + groups$equal),
  all(groups$mapped == groups$paired + groups$unpaired)
)

# Summing the exposed area once per species gives the species-area index.
# The union, velocity and thermal comparisons must each recover both sides.
area <- read.csv(tables[["area"]])
for (front in unique(pairs$front_definition)) {
  rows <- pairs$front_definition == front
  for (zone in c("inside", "outside")) {
    keep <- area$front == front & area$band == "global" & area$zone == zone
    observed <- sum(pairs[[paste0(zone, "_exposed_km2")]][rows])
    if (sum(keep) != 1L || !isTRUE(all.equal(observed, area$species_area_index[keep],
                                             tolerance = 1e-7))) {
      stop("Species-area sum differs from Step 07 for ", front, " ", zone)
    }
  }
}
message("PASS  Both species-area totals for each front definition")

# --- 4) Save the paired estimates and the comparison denominators -------------

write.csv(pairs, file.path(outdir, "species_front_exposure.csv"), row.names = FALSE, na = "")
write.csv(groups, file.path(outdir, "species_front_groups.csv"), row.names = FALSE, na = "")
roadmap_record(outdir, c(
  "Reference run: fronts-analysis-106-f0cd107",
  "Denominator: mapped ocean range of each species within each front zone.",
  "Numerator: range area with positive cumulative recorded hours from assigned gears.",
  "Differences: inside minus outside in percentage points. Ratios: inside divided by outside.",
  "Group summaries give each paired species equal weight. Ties allow 1e-10 percentage points.",
  "Missing percentages, differences and undefined ratios are blank."
), c(handoff, metadata, tables, rasters, paths))
