#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Sensitivity to species and group membership
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Compare the full exposure map with each single-species omission,
#    taxonomic group, range source and group complement.
#
#  Inputs
#    Step 03 masks, Step 06 richness, the individual fishing-effort maps,
#    and the three sensitivity input tables prepared in data-prep.
#
#  Outputs
#    full_cohort.csv, species_leave_one_out.csv, group_sensitivity.csv,
#    input_files.csv and settings.txt in a separate empty directory.
#
#  Run from the repository root
#    Rscript --vanilla scripts/pipeline/11_species_sensitivity.R \
#      "$outdir" "$front_dir" "$exposure_dir" "$overlap_dir" "$metadata_dir"
# ==============================================================================

source("R/roadmap_analysis.R")
source("R/exposure_grid.R", local = TRUE)
source("R/species_sensitivity.R", local = TRUE)

# --- 1) Check the full-paper records and the species groups from data-prep ----

args <- roadmap_args(c("OUTPUT_DIR", "FRONT_OUTPUT_DIR", "EXPOSURE_OUTPUT_DIR",
                       "SPECIES_OVERLAP_DIR", "SENSITIVITY_INPUT_DIR"))
outdir <- args[[1]]
run <- "fronts-analysis-106-f0cd107"
records <- file.path("outputs/provenance", run)
tables <- c(
  maps = file.path(records, "exposure/input_files.csv"),
  rasters = file.path(records, "tables/input_files.csv"),
  qc = "outputs/tables/qc/species_exposure_qc.csv",
  high = "outputs/tables/main/high_exposure_inside_outside_by_lat_band.csv",
  ratios = "outputs/tables/main/inside_outside_exposure_ratio_summary.csv"
)
metadata <- file.path(args[[5]], c("input_files.csv", "sensitivity_groups.csv",
                                  "sensitivity_species.csv"))
handoff <- "config/sensitivity-inputs.sha256"
checks <- read.table(file.path(records, "SHA256SUMS"), col.names = c("sha256", "path"))
prepared <- read.table(handoff, col.names = c("sha256", "file"))

#' Verify local copies against their recorded SHA-256 values
#' @param paths Input files in the order of the expected hashes.
#' @param expected Checksums from the inventory for this batch.
#' @return Invisibly return TRUE after checking every input.
check_inputs <- function(paths, expected) {
  for (i in seq_along(paths)) {
    if (!file.exists(paths[i])) stop("Missing input: ", paths[i])
    hash <- digest::digest(paths[i], algo = "sha256", file = TRUE, serialize = FALSE)
    if (is.na(expected[i]) || hash != expected[i]) stop("Checksum differs for ", paths[i])
  }
  invisible(TRUE)
}

check_inputs(tables, checks$sha256[match(tables, checks$path)])
check_inputs(metadata, prepared$sha256[match(basename(metadata), prepared$file)])
groups <- read.csv(metadata[2])
species <- read.csv(metadata[3], colClasses = "character")
species$positive_effort <- as.logical(species$positive_effort)
qc <- read.csv(tables[["qc"]], colClasses = "character")
inventory <- read.csv(tables[["maps"]])
files <- basename(inventory$path)
stopifnot(
  nrow(species) == 106, !anyDuplicated(species$output_filename), !anyDuplicated(files),
  identical(species$scientific_name, qc$scientific_name),
  identical(species$range_source, qc$range_source),
  identical(species$gears, qc$gears), identical(species$aphia_id, qc$aphia_id),
  identical(species$output_filename, qc$output_filename),
  identical(species$positive_effort, as.numeric(qc$positive_cells) > 0),
  identical(species$map_sha256, inventory$sha256[match(species$output_filename, files)]),
  identical(species$range_source == "BirdLife", species$taxonomic_group == "Seabirds")
)
cohorts <- sensitivity_cohorts(species, groups)

# --- 2) Verify the maps and reconstruct the original counts in row blocks -----

rasters <- c(file.path(args[[2]], "front_masks.tif"),
             file.path(args[[3]], "species_exposure.tif"))
inputs <- read.csv(tables[["rasters"]])
check_inputs(rasters, inputs$sha256[match(basename(rasters), basename(inputs$path))])
paths <- file.path(args[[4]], species$output_filename)
check_inputs(paths, species$map_sha256)

masks <- roadmap_front_masks(rasters[1])
exposure <- roadmap_raster(rasters[2])
latitude <- roadmap_latitude_bands(exposure)
layers <- lapply(paths, roadmap_raster)
counts <- sensitivity_totals(layers, exposure, masks, latitude, cohorts)
stopifnot(
  all(counts$positive_cells == as.numeric(qc$positive_cells)),
  all(counts$zero_effort_range_cells == as.numeric(qc$zero_effort_range_cells)),
  all(terra::ncell(exposure) - counts$positive_cells - counts$zero_effort_range_cells ==
        as.numeric(qc$outside_range_cells))
)
message("PASS  Individual maps reproduce the Step 06 counts and species checks")

# --- 3) Recover the published comparisons before reporting any omissions ------

high <- read.csv(tables[["high"]])
ratios <- read.csv(tables[["ratios"]])
cutoff <- unique(high$upper_quartile_cutoff)
stopifnot(identical(as.numeric(cutoff), 23))
zones <- sensitivity_zones(latitude$regions)
result <- sensitivity_summary(counts$totals, cohorts$labels, zones, cutoff)
full <- result[result$comparison == "full", ]
fixed <- full[full$threshold_rule == "fixed", ]

# Match by front and latitude band. The order of additions differs from
# Step 07, so check the numerical tolerance for each value separately.
for (original in list(high, ratios)) {
  key <- paste(original$front_definition, original$latitude_band)
  rows <- match(key, paste(fixed$front_definition, fixed$latitude_band))
  stopifnot(length(rows) == 30, !anyNA(rows), !anyDuplicated(rows))
  for (field in names(original)[-c(1, 2)]) {
    expected <- original[[field]]
    observed <- fixed[[field]][rows]
    if (any(is.na(expected) != is.na(observed)) ||
        any(abs(expected - observed) > 1e-7 * pmax(1, abs(expected)), na.rm = TRUE)) {
      stop("Full cohort differs from Step 07: ", field)
    }
  }
}
message("PASS  Full-cohort coverage, mean richness and high exposure for all fronts and bands")

# --- 4) Write the full cohort, individual omissions and group comparisons -----

individual <- result[result$comparison == "leave_one_out", ]
membership <- result[result$comparison %in% c("group_only", "omit_group"), ]
# Include the source and group on the individual rows so readers can
# trace an omission without having to join on a common name.
index <- match(individual$member, species$scientific_name)
individual$taxonomic_group <- species$taxonomic_group[index]
individual$range_source <- species$range_source[index]
individual$positive_effort <- species$positive_effort[index]

write.csv(full, file.path(outdir, "full_cohort.csv"), row.names = FALSE, na = "")
write.csv(individual, file.path(outdir, "species_leave_one_out.csv"), row.names = FALSE, na = "")
write.csv(membership, file.path(outdir, "group_sensitivity.csv"), row.names = FALSE, na = "")
roadmap_record(outdir, c(
  paste("Reference run:", run),
  "Cohort: 106 completed maps, including four with zero positive effort.",
  "Fixed threshold: at least 24 species, the original Figure 1 upper class.",
  "Cohort threshold: strictly above the global Q75 among positive ocean cells.",
  "Denominator: all ocean area in each front zone and latitude band.",
  "Changes: selected cohort minus the full cohort for the same zone and rule.",
  "Undefined values are blank. BirdLife and seabirds select the same species."
), c(handoff, tables, metadata, rasters, paths))
