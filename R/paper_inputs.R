# ==============================================================================
#  Ocean Fronts Roadmap | Locate the recorded publication inputs
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Check the selected tables against the hashes for their original run.
#    Keep the species workbook and review files in the data-prep checkout.
#
#  Inputs
#    Source recorded_inputs.R before using these functions.
#
#  Outputs
#    Named paths for the new figures, tables and supplementary datasets.
# ==============================================================================

# --- 1) Select tables from the two GRIT runs and the latitude comparisons -----

#' Verify local tables for the paper without opening the source maps
#' @param include_species Include the publication inputs from data preparation.
#' @param prep Directory containing the four species and gear CSVs.
#' @return Named paths grouped by source in the order listed below.
paper_inputs <- function(include_species = FALSE,
                         prep = "../fronts-threatened-megafauna-data-prep/outputs/publication_inputs") {
  run <- "fronts-sensitivity-ac74ae7"
  reference <- "outputs/provenance/fronts-analysis-106-f0cd107/SHA256SUMS"
  sensitivity <- file.path("outputs/provenance", run, "SHA256SUMS")
  checks <- do.call(rbind, lapply(c(reference, sensitivity, "config/latitude-inputs.sha256"),
                                  read.table, colClasses = "character",
                                  col.names = c("sha256", "path")))
  main <- "outputs/tables/main"
  root <- file.path("outputs/tables/sensitivity", run)
  latitude <- "outputs/tables/robustness"
  paths <- c(
    area = file.path(main, "area_stats_inside_outside_by_lat_band.csv"),
    ratios = file.path(main, "inside_outside_exposure_ratio_summary.csv"),
    high = file.path(main, "high_exposure_inside_outside_by_lat_band.csv"),
    qc = "outputs/tables/qc/species_exposure_qc.csv",
    regions = file.path(latitude, "regional_front_comparisons.csv"),
    overlap = file.path(latitude, "front_overlap_by_latitude.csv"),
    standardization = file.path(latitude, "latitude_standardization.csv"),
    weights = file.path(latitude, "latitude_weights.csv"),
    exact = file.path(root, "thresholds/exposure_distribution.csv"),
    thresholds = file.path(root, "thresholds/exposure_thresholds.csv"),
    full = file.path(root, "species-sensitivity/full_cohort.csv"),
    omissions = file.path(root, "species-sensitivity/species_leave_one_out.csv"),
    groups = file.path(root, "species-sensitivity/group_sensitivity.csv"),
    pairs = file.path(root, "species-fronts/species_front_exposure.csv"),
    taxa = file.path(root, "species-fronts/species_front_groups.csv"),
    weighted = file.path(root, "table-s3/area_weighted_threshold.csv"),
    regional_omissions = file.path(root, "table-s3/leave_one_region_out.csv")
  )
  stopifnot(!anyDuplicated(checks$path))
  verify_recorded_files(paths, checks$sha256[match(paths, checks$path)])

  # Figure 2 and the robustness summaries can be prepared from this
  # checkout alone. Include the four data-prep files only when needed.
  if (!include_species) return(paths)
  files <- c(labels = "species_labels.csv", gears = "gear_matrix.csv",
             examples = "regional_examples.csv", sources = "input_files.csv")
  inputs <- read.table("config/publication-inputs.sha256", colClasses = "character",
                       col.names = c("sha256", "file"))
  stopifnot(nrow(inputs) == length(files), setequal(inputs$file, files))
  paths[names(files)] <- file.path(prep, files)
  verify_recorded_files(paths[names(files)], inputs$sha256[match(files, inputs$file)])
  paths
}
