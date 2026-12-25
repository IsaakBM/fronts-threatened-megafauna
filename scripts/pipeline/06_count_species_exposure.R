#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Count species exposed to fishing
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Count each species once per cell wherever the cumulative recorded
#    effort from its assigned gears exceeds zero hours.
#
#  Inputs
#    The data-preparation directory contains species_gfw_overlap_manifest.csv
#    and one 0.05-degree GeoTIFF per mapped species. The full batch covers
#    2016–2025 and uses GFW v20261019, AquaX and BirdLife International.
#
#  Outputs
#    species_exposure.tif       Exposed-species count per grid cell
#    species_exposure_qc.csv    Cell counts for the selected species
#    species_manifest.csv       All input records, including pending ranges
#    input_files.csv and settings.txt
#
#  Selection
#    --all uses the full cohort. Expect positive Current unless
#    ROADMAP_AQUAX_RANGE_RULE=nonmissing selects the original analysis.
#
#  Preview from the repository root (see docs/roadmap-analysis-on-grit.md)
#    overlap_dir="$ROADMAP_RUN_DIR/overlap"
#    DRY_RUN=1 bash scripts/runners/run_06_count_species_exposure.sh \
#      "$run_dir/exposure" "$overlap_dir" --all
# ==============================================================================

source("R/roadmap_analysis.R")
source("R/exposure_grid.R", local = TRUE)

# --- 1) Read the species manifest and check the identifiers -------------------

args <- roadmap_args(c("OUTPUT_DIR", "SPECIES_OVERLAP_DIR", "--pilot|--all"))
outdir <- args[[1]]

manifest_path <- file.path(args[[2]], "species_gfw_overlap_manifest.csv")
manifest <- read.csv(manifest_path, colClasses = "character", na.strings = "")

fields <- c("scientific_name", "range_source", "status", "output_filename", "gears",
            "gfw_version", "gfw_start_date", "gfw_end_date")
if (!all(fields %in% names(manifest)) || !nrow(manifest) ||
    anyNA(manifest[c("scientific_name", "status")]) ||
    anyDuplicated(manifest$scientific_name)) {
  stop("Expected a species manifest with unique identities and explicit statuses.")
}

# --- 2) Select the pilot controls or the full mapped cohort -------------------

# The suitability rule is applied upstream. Step 06 only counts positive hours.
rule <- Sys.getenv("ROADMAP_AQUAX_RANGE_RULE", unset = "positive")
if (!rule %in% c("positive", "nonmissing") ||
    !all(manifest$range_source %in% c("AquaX", "BirdLife"))) {
  stop("Invalid AquaX range rule or range source.")
}
aquax <- manifest$range_source == "AquaX"
if (!"aquax_range_rule" %in% names(manifest)) {
  # The original input manifest predates range-rule metadata. Only its
  # verified source hash can identify it as a nonmissing run.
  original <- "2222b59065a3cf5a7c92f2b3f0b580bfc9f9825ed1353f6e384e95ad22af9417"
  if (rule != "nonmissing" || digest::digest(file = manifest_path, algo = "sha256") != original) {
    stop("Missing AquaX range rule. Use an explicitly identified batch.")
  }
} else if (!identical(unique(manifest$aquax_range_rule[aquax]), rule) ||
           any(!is.na(manifest$aquax_range_rule[!aquax]))) {
  stop("Species manifest does not match the requested AquaX range rule: ", rule)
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
           sum(species$range_source == "AquaX") != 66L ||
           !identical(manifest$scientific_name[manifest$status == "pending_range"],
                      "Neophoca cinerea") ||
           any(!manifest$status %in% c("complete", "pending_range"))) {
  stop("Expected the verified batch of 106 completed maps and Australian Sea Lion pending.")
}

# --- 3) Verify one map per species and a common fishing-effort period ---------

if (nzchar(Sys.getenv("ROADMAP_RUN_DIR"))) {
  source("R/recorded_inputs.R", local = TRUE)
  previous <- read.csv(analysis_inputs("manifest", archived = TRUE), colClasses = "character")
  stable <- c(fields, "workbook_aphia_id", "aphia_id", "birdlife_sisid")
  stopifnot(mode == "--all", rule == "positive", identical(previous[stable], manifest[stable]),
            normalizePath(args[[2]]) == normalizePath(file.path(run_dir, "overlap")))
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

# --- 4) Write the count raster and check the pilot controls -------------------

qc <- count_exposure(layers, file.path(outdir, "species_exposure.tif"))

# In the order selected above, Fiji Petrel and Longhead Eagle Ray have
# positive overlap. Craveri's Murrelet has none for its assigned gear.
# Only the original three-map pilot has known effort classes for the ray.
controls_to_check <- if (rule == "positive") 1:2 else 1:3
if (mode == "--pilot" &&
    (qc$positive_cells[1] == 0 || qc$positive_cells[2] != 0 ||
     (rule == "nonmissing" && qc$positive_cells[3] == 0) ||
     any(qc$zero_effort_range_cells[controls_to_check] == 0) ||
     any(qc$outside_range_cells == 0))) {
  stop("Pilot species failed the expected positive, zero-effort, or NoData checks.")
}

# --- 5) Save the selected species checks, complete manifest and run records ---

write.csv(cbind(species, qc), file.path(outdir, "species_exposure_qc.csv"), row.names = FALSE)
write.csv(manifest, file.path(outdir, "species_manifest.csv"), row.names = FALSE)

roadmap_record(outdir, c(
  paste("Cohort:", mode),
  paste("AquaX Current range rule:", rule),
  paste("Completed maps selected:", nrow(species)),
  paste("Pending species:", paste(manifest$scientific_name[manifest$status == "pending_range"],
                                  collapse = ", ")),
  paste("Data-prep checkout revision:", if ("prep_revision" %in% names(manifest))
    unique(manifest$prep_revision) else roadmap_revision(args[[2]])),
  paste("GFW:", period$gfw_version, period$gfw_start_date, "through", period$gfw_end_date),
  "Exposure: summed assigned-gear fishing hours strictly greater than zero."
), c(manifest_path, paths))
