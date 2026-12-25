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

# A run directory selects one complete set of regenerated products. With
# no directory, use the archived, independently pinned publication inputs.
run_dir <- Sys.getenv("ROADMAP_RUN_DIR")
if (nzchar(run_dir) && !startsWith(run_dir, "/")) stop("ROADMAP_RUN_DIR must be absolute.")
active_run <- nzchar(run_dir)
reference_run <- "fronts-analysis-106-1237b03"
run_id <- if (active_run) basename(run_dir) else reference_run

file_hashes <- function(paths) {
  vapply(paths, digest::digest, character(1), file = TRUE, algo = "sha256",
         serialize = FALSE, USE.NAMES = FALSE)
}

# Write relative filenames so moving a completed stage preserves its inventory.
seal_stage <- function(directory) {
  if (!active_run) return(invisible(NULL))
  index <- file.path(directory, "SHA256SUMS")
  files <- list.files(directory, full.names = TRUE)
  if (!length(files) || file.exists(index) || any(dir.exists(files))) stop("Invalid stage: ", directory)
  writeLines(paste(file_hashes(files), basename(files), sep = "  "), index)
}

verify_stage <- function(paths) {
  for (directory in unique(dirname(paths))) {
    selected <- paths[dirname(paths) == directory]
    checks <- read.table(file.path(directory, "SHA256SUMS"), colClasses = "character")
    stopifnot(!anyDuplicated(checks$V2))
    verify_recorded_files(selected, checks$V1[match(basename(selected), checks$V2)])
  }
  paths
}

analysis_inputs <- function(keys, analysis = "", archived = !active_run) {
  records <- file.path("outputs/provenance", reference_run)
  files <- c(manifest = "exposure/species_manifest.csv", maps = "exposure/input_files.csv",
             qc = "exposure/species_exposure_qc.csv", figure = "figure/input_files.csv",
             rasters = "tables/input_files.csv", area = "tables/area_stats_inside_outside_by_lat_band.csv",
             high = "tables/high_exposure_inside_outside_by_lat_band.csv",
             ratios = "tables/inside_outside_exposure_ratio_summary.csv")
  stopifnot(all(keys %in% names(files)))
  if (!archived) {
    if (!active_run) stop("Supply ROADMAP_RUN_DIR for regenerated products.")
    return(verify_stage(setNames(file.path(run_dir, files[keys]), keys)))
  }
  files[c("manifest", "maps", "rasters", "figure")] <-
    file.path(records, files[c("manifest", "maps", "rasters", "figure")])
  files["qc"] <- "outputs/tables/qc/species_exposure_qc.csv"
  files[c("area", "high", "ratios")] <- file.path("outputs/tables/main", basename(files[c("area", "high", "ratios")]))
  resolve <- function(paths) if (nzchar(analysis)) file.path(analysis, paths) else paths
  checks <- read.table(resolve(file.path(records, "SHA256SUMS")), colClasses = "character")
  stopifnot(!anyDuplicated(checks$V2))
  paths <- setNames(resolve(files[keys]), keys)
  verify_recorded_files(paths, checks$V1[match(files[keys], checks$V2)])
}

supplement_inputs <- function(species = FALSE) {
  analysis_inputs(c("rasters", "area", if (species) c("maps", "qc") else "high"))
}

# Check the handoff against this run even if files were copied between machines.
verify_handoff <- function(inventory, maps = FALSE) {
  used <- read.csv(inventory)
  keys <- c("manifest", "qc", if (maps) "map_inventory")
  current <- analysis_inputs(c("manifest", "qc", if (maps) "maps"))
  stopifnot(!anyDuplicated(used$input))
  verify_recorded_files(current, used$sha256[match(keys, used$input)])
}

sensitivity_inputs <- function(directory, files) {
  paths <- file.path(directory, files)
  if (active_run) {
    stopifnot(normalizePath(directory) == normalizePath(file.path(run_dir, "sensitivity_inputs")))
    verify_stage(c(paths, file.path(directory, "input_files.csv")))
    verify_handoff(file.path(directory, "input_files.csv"), maps = TRUE)
  } else {
    checks <- read.table("config/sensitivity-inputs.sha256", colClasses = "character")
    verify_recorded_files(paths, checks$V1[match(files, checks$V2)])
  }
  paths
}

high_minimum <- function(high) {
  cutoff <- unique(high$upper_quartile_cutoff)
  stopifnot(length(cutoff) == 1L, is.finite(cutoff), cutoff >= 1,
            all(high$minimum_high_exposure_species == floor(cutoff) + 1))
  as.integer(floor(cutoff) + 1)
}

verify_analysis_grid <- function(exposure, geography) {
  if (!active_run) return(invisible(NULL))
  expected <- read.csv(analysis_inputs("figure", archived = TRUE))
  verify_recorded_files(geography, expected$sha256[match(basename(geography), basename(expected$path))])
  stopifnot(normalizePath(exposure) == normalizePath(file.path(run_dir, "exposure/species_exposure.tif")))
  verify_stage(exposure)
}
