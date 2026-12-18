#!/usr/bin/env Rscript
# ==============================================================================
# Ocean Fronts Roadmap | Count species exposed to fishing
#
# Author: Isaac Brito-Morales
#
# Purpose
#   Read the data-prep species manifest and count each species once per cell
#   when assigned-gear fishing hours are strictly positive.
# ==============================================================================

source("R/roadmap_analysis.R")

# --- 1) Resolve the manifest and the selected cohort -----------------------------
args <- roadmap_args(c("OUTPUT_DIR", "SPECIES_OVERLAP_DIR", "--pilot|--all"))
outdir <- args[[1]]
manifest_path <- file.path(args[[2]], "species_gfw_overlap_manifest.csv")
manifest <- read.csv(manifest_path, colClasses = "character", na.strings = "")
fields <- c("scientific_name", "status", "output_filename", "gears",
            "gfw_version", "gfw_start_date", "gfw_end_date")
if (!all(fields %in% names(manifest)) || !nrow(manifest) ||
    anyNA(manifest[c("scientific_name", "status")]) ||
    anyDuplicated(manifest$scientific_name)) {
  stop("Expected a species manifest with unique identities and explicit statuses.")
}
species <- manifest[manifest$status == "complete", , drop = FALSE]
mode <- match.arg(args[[3]], c("--pilot", "--all"))
if (mode == "--pilot") {
  controls <- c("Pseudobulweria macgillivrayi", "Synthliboramphus craveri",
                "Aetobatus flagellum")
  selected <- match(controls, species$scientific_name)
  if (anyNA(selected)) stop("The manifest does not contain all three completed pilot controls.")
  species <- species[selected, , drop = FALSE]
} else if (nrow(manifest) != 107L || nrow(species) != 106L ||
           !identical(manifest$scientific_name[manifest$status == "pending_range"],
                      "Neophoca cinerea") ||
           any(!manifest$status %in% c("complete", "pending_range"))) {
  stop("Expected the verified batch of 106 completed maps and Australian Sea Lion pending.")
}
files <- species$output_filename
if (!length(files) || anyNA(species[fields]) || anyDuplicated(files) ||
    any(basename(files) != files) || any(!grepl("[.]tif$", files, ignore.case = TRUE)) ||
    any(!nzchar(trimws(species$gears)))) {
  stop("Expected one dated GeoTIFF and gear assignment per selected species.")
}
period <- unique(species[c("gfw_version", "gfw_start_date", "gfw_end_date")])
if (nrow(period) != 1L || period$gfw_version != "v20261019" ||
    period$gfw_start_date != "2016-01-01" || period$gfw_end_date != "2025-12-31") {
  stop("Expected GFW v20261019 from 2016-01-01 through 2025-12-31.")
}
paths <- file.path(args[[2]], files)
layers <- lapply(paths, roadmap_raster)

# --- 2) Count positive hours and check zero versus NoData -------------------------

#' Count exposed species in fixed-size row blocks
#' @param layers One validated fishing-effort raster per species.
#' @param path Destination GeoTIFF.
#' @return Per-species positive, zero-effort, and outside-range cell counts.
count_exposure <- function(layers, path) {
  stack <- do.call(c, layers)
  output <- roadmap_grid()
  names(output) <- "exposed_species"
  positive <- zero <- numeric(length(layers))
  terra::readStart(stack)
  on.exit(terra::readStop(stack), add = TRUE)
  terra::writeStart(output, path, datatype = "INT2U")
  on.exit(terra::writeStop(output), add = TRUE)
  for (row in seq.int(1L, terra::nrow(stack), by = 32L)) {
    nrows <- min(32L, terra::nrow(stack) - row + 1L)
    hours <- terra::readValues(stack, row = row, nrows = nrows, mat = TRUE)
    if (any(is.infinite(hours) | hours < 0, na.rm = TRUE)) {
      stop("The fishing-effort rasters contain invalid hours near row ", row, ".")
    }
    exposed <- hours > 0
    positive <- positive + colSums(exposed, na.rm = TRUE)
    zero <- zero + colSums(hours == 0, na.rm = TRUE)
    terra::writeValues(output, rowSums(exposed, na.rm = TRUE), row, nrows)
  }
  data.frame(positive_cells = positive, zero_effort_range_cells = zero,
             outside_range_cells = terra::ncell(stack) - positive - zero)
}

qc <- count_exposure(layers, file.path(outdir, "species_exposure.tif"))
if (mode == "--pilot" &&
    (any(qc$positive_cells[c(1, 3)] == 0) || qc$positive_cells[[2]] != 0 ||
     any(qc$zero_effort_range_cells == 0) || any(qc$outside_range_cells == 0))) {
  stop("Pilot species failed the expected positive, zero-effort, or NoData checks.")
}

# --- 3) Write the selected cohort, checks, and input provenance ------------------
write.csv(cbind(species, qc), file.path(outdir, "species_exposure_qc.csv"), row.names = FALSE)
write.csv(manifest, file.path(outdir, "species_manifest.csv"), row.names = FALSE)
roadmap_record(outdir, c(
  paste("Cohort:", mode),
  paste("Completed maps selected:", nrow(species)),
  paste("Pending species:", paste(manifest$scientific_name[manifest$status == "pending_range"],
                                  collapse = ", ")),
  paste("Data-prep checkout revision:", roadmap_revision(args[[2]])),
  paste("GFW:", period$gfw_version, period$gfw_start_date, "through", period$gfw_end_date),
  "Exposure: summed assigned-gear fishing hours strictly greater than zero."
), c(manifest_path, paths))
