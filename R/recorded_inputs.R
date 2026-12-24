# ==============================================================================
#  Ocean Fronts Roadmap | Check inputs for the supplementary analyses
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Verify the recorded tables, species maps and aligned rasters used for
#    Figure S5 and Table S3 before calculating new summaries.
#
#  Inputs
#    Original file paths and the SHA-256 inventory for each source.
#
#  Outputs
#    Validated paths. Leave the source files in place.
# ==============================================================================

# --- 1) Compare the selected files with the original checksums ----------------

#' Verify a set of files against the expected SHA-256 values
#' @param paths Files in the order used for analysis.
#' @param expected Corresponding hashes from the original inventory.
#' @return The input paths, invisibly.
verify_recorded_files <- function(paths, expected) {
  if (length(paths) != length(expected) || anyNA(expected)) stop("Incomplete input inventory.")
  for (i in seq_along(paths)) {
    if (!file.exists(paths[i])) stop("Missing input: ", paths[i])
    hash <- digest::digest(paths[i], algo = "sha256", file = TRUE, serialize = FALSE)
    if (hash != expected[i]) stop("Checksum differs for ", paths[i])
  }
  invisible(paths)
}

# --- 2) Select the reference tables from the saved full-paper run -------------

#' Locate the original Step 06 and Step 07 records required for each analysis
#' @param species Include the individual map inventory and pre-mask species checks.
#' @return Named paths to the verified inputs.
supplement_inputs <- function(species = FALSE) {
  records <- "outputs/provenance/fronts-analysis-106-f0cd107"
  paths <- c(
    rasters = file.path(records, "tables/input_files.csv"),
    area = "outputs/tables/main/area_stats_inside_outside_by_lat_band.csv"
  )
  if (species) {
    paths <- c(paths, maps = file.path(records, "exposure/input_files.csv"),
               qc = "outputs/tables/qc/species_exposure_qc.csv")
  } else {
    paths <- c(paths, high = "outputs/tables/main/high_exposure_inside_outside_by_lat_band.csv")
  }
  checks <- read.table(file.path(records, "SHA256SUMS"), colClasses = "character",
                       col.names = c("sha256", "path"))
  stopifnot(!anyDuplicated(checks$path))
  verify_recorded_files(paths, checks$sha256[match(paths, checks$path)])
}
