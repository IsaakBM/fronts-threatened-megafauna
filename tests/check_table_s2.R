#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check Table S2 inside and outside comparisons
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Check each exposure measure against the saved comparisons and its
#    original areas. Verify every printed row on both pages.
#
#  Inputs
#    Saved Table S2, Step 07 tables and the regional comparisons.
#
#  Outputs
#    Rebuild the table in temporary storage and report checks to the console.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_table_s2.R
# ==============================================================================

source("R/recorded_inputs.R")
source("tests/publication_inventory.R")
source("R/paper_inputs.R")
source("R/paper_figures.R")

# --- 1) Check the complete set of front and latitude comparisons -------------

paths <- paper_inputs()
saved <- "outputs/tables/supplement/table_s2"
values <- read.csv(file.path(saved, "table_s2.csv"))
area <- read.csv(paths[["area"]])
ratios <- read.csv(paths[["ratios"]])
high <- read.csv(paths[["high"]])
regions <- read.csv(paths[["regions"]])

key <- function(x) paste(x$front_definition, x$latitude_band)
stopifnot(nrow(values) == 30, !anyDuplicated(key(values)),
          identical(values$front_definition, rep(names(front_labels), each = 10)),
          identical(values$latitude_band, rep(names(band_labels), 3)))
index <- match(key(values), key(regions))
for (field in names(regions)) {
  stopifnot(identical(values[[field]], regions[[field]][index]))
}
ratios <- ratios[match(key(values), key(ratios)), ]
high <- high[match(key(values), key(high)), ]
stopifnot(identical(values$any_exposure_relative_difference_pct,
                    ratios$exposed_ocean_area_relative_difference_pct),
          identical(values$mean_exposed_species_relative_difference_pct,
                    ratios$mean_exposed_species_relative_difference_pct),
          identical(values$upper_quartile_cutoff, high$upper_quartile_cutoff),
          all(values$upper_quartile_cutoff == 21), all(values$minimum_high_exposure_species == 22))
message("PASS  All 30 regional comparisons, relative differences and exposure thresholds")

# --- 2) Check the areas behind each percentage and area-weighted mean --------

for (zone in c("inside", "outside")) {
  x <- area[area$zone == zone, ]
  x <- x[match(key(values), paste(x$front, x$band)), ]
  field <- function(name) paste0(zone, "_", name)
  denominator <- high[[field("ocean_area_km2")]]
  numerator <- high[[field("high_exposure_area_km2")]]
  stopifnot(
    identical(values[[field("ocean_area_km2")]], x$area_km2),
    identical(values[[field("any_exposure_area_km2")]], x$exposed_area_km2),
    identical(values[[field("species_area_index")]], x$species_area_index),
    identical(values[[field("high_exposure_denominator_km2")]], denominator),
    identical(values[[field("high_exposure_area_km2")]], numerator),
    all(abs(values[[field("any_exposure_pct")]] - 100 * x$exposed_area_km2 / x$area_km2) < 1e-8),
    all(abs(values[[field("mean_exposed_species")]] - x$species_area_index / x$area_km2) < 1e-8),
    all(abs(values[[field("high_exposure_pct")]] - 100 * numerator / denominator) < 1e-8)
  )
}

# The three southern polar rows have a zero on both sides. Only the ratio,
# relative difference and share of the high-exposure area are missing.
polar <- values$latitude_band == "polar_south"
stopifnot(sum(polar) == 3, sum(is.na(values)) == 9,
          all(values$inside_high_exposure_area_km2[polar] == 0),
          all(values$outside_high_exposure_area_km2[polar] == 0),
          identical(is.na(values$high_exposure_ratio), polar),
          identical(is.na(values$high_exposure_relative_difference_pct), polar),
          identical(is.na(values$share_of_high_exposure_area_inside_fronts_pct), polar),
          all(abs(values$ocean_area_ratio - values$inside_ocean_area_km2 /
                  values$outside_ocean_area_km2) < 1e-12))
message("PASS  Both zones, original area denominators, ocean-area ratios and polar zeros")

# --- 3) Regenerate the table and protect the completed files -----------------

work <- tempfile("roadmap-table-s2-")
script <- "scripts/pipeline/prepare_table_s2.R"
command <- c("--vanilla", script, shQuote(work))
rscript <- file.path(R.home("bin"), "Rscript")
stopifnot(system2(rscript, command) == 0)
files <- c("table_s2.csv", "input_files.csv", "table_s2.pdf", "settings.txt")
hashes <- vapply(file.path(work, files), digest::digest, character(1), file = TRUE,
                 algo = "sha256", serialize = FALSE, USE.NAMES = FALSE)
check_regeneration(saved, work)
# Pin the GRIT export. The sole derived column rounds one ratio differently
# on macOS and Linux by 1.11e-16. All other values must match exactly.
verify_recorded_files(file.path(saved, files[1]),
                      "1e6c66aa8de4a7f50aa16652ef15823829d5d869440e8e8f599a4d8edba012fd")
regenerated <- read.csv(file.path(work, files[1]))
copied <- names(values) != "ocean_area_ratio"
stopifnot(identical(names(values), names(regenerated)),
          identical(values[copied], regenerated[copied]),
          all(abs(values$ocean_area_ratio - regenerated$ocean_area_ratio) <= .Machine$double.eps))
inputs <- read.csv(file.path(saved, "input_files.csv"))
stopifnot(nrow(inputs) == 8, identical(inputs$path[1:4], unname(paths[c("area", "ratios", "high", "regions")])))
verify_publication(inputs$path, inputs$sha256)
stopifnot(system2(rscript, command, stdout = FALSE, stderr = FALSE) != 0)
verify_recorded_files(file.path(work, files), hashes)
message("PASS  Reproduced CSV, source checksums and overwrite protection")

# --- 4) Read back the printed comparisons from both PDF copies ---------------

if (any(Sys.which(c("pdfinfo", "pdftotext")) == "")) stop("Install the Poppler command-line tools.")
exposure <- c("inside_any_exposure_pct", "outside_any_exposure_pct", "any_exposure_ratio",
              "inside_mean_exposed_species", "outside_mean_exposed_species", "mean_exposed_species_ratio",
              "inside_high_exposure_pct", "outside_high_exposure_pct", "high_exposure_ratio")
areas <- c("inside_ocean_area_km2", "outside_ocean_area_km2", "ocean_area_ratio",
           "inside_any_exposure_area_km2", "outside_any_exposure_area_km2",
           "inside_high_exposure_area_km2", "outside_high_exposure_area_km2")
for (folder in c(saved, work)) {
  pdf <- shQuote(file.path(folder, "table_s2.pdf"))
  info <- system2("pdfinfo", pdf, stdout = TRUE)
  stopifnot(as.integer(sub("^Pages: +", "", grep("^Pages:", info, value = TRUE))) == 2)
  for (page in 1:2) {
    lines <- system2("pdftotext", c("-layout", "-f", page, "-l", page, pdf, "-"), stdout = TRUE)
    lines <- trimws(gsub("[[:space:]]+", " ", lines))
    groups <- grep("^(Combined|Velocity|Thermal) fronts$", lines, value = TRUE)
    rows <- grep("^(Global|Tropics|Temperate|Polar|Northern|Southern) ", lines, value = TRUE)
    stopifnot(identical(groups, paste(front_labels, "fronts")),
              identical(sub(" [0-9].*$", "", rows), unname(band_labels[values$latitude_band])))
    numbers <- strsplit(sub("^[^0-9]+", "", gsub(",", "", rows)), " ", fixed = TRUE)
    columns <- if (page == 1) exposure else areas
    stopifnot(all(lengths(numbers) == length(columns)))
    printed <- do.call(rbind, numbers)
    for (j in seq_along(columns)) {
      x <- values[[columns[j]]]
      digits <- if (endsWith(columns[j], "_km2")) 0 else 2
      expected <- ifelse(is.na(x), "—", sprintf("%.*f", digits, x))
      stopifnot(identical(printed[, j], expected))
    }
  }
}
message("PASS  All 480 table entries in each two-page PDF")
