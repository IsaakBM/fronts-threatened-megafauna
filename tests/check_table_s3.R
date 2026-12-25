#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check Table S3 sensitivity comparisons
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Verify the original thresholds, latitude estimates and species
#    selections. Read back every comparison on both printed pages.
#
#  Inputs
#    Saved Table S3, the earlier group section and eight publication inputs.
#
#  Outputs
#    Rebuild the table in temporary storage and report checks to the console.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_table_s3.R
# ==============================================================================

source("R/recorded_inputs.R")
source("tests/publication_inventory.R")
source("R/paper_inputs.R")
source("R/paper_figures.R")

# --- 1) Match all 446 rows to the recorded comparisons -----------------------

saved <- "outputs/tables/supplement/table_s3"
values <- read.csv(file.path(saved, "table_s3.csv"))
paths <- paper_inputs()
sources <- c("thresholds", "weighted", "weights", "standardization", "regional_omissions",
             "full", "omissions", "groups")
stopifnot(nrow(values) == 446, identical(is.na(values$inside_to_outside_ratio), values$outside == 0))
for (name in setdiff(sources, "weights")) {
  x <- read.csv(paths[[name]])
  if (name == "thresholds") x <- x[x$latitude_band == "global", ]
  if (name %in% c("full", "omissions", "groups")) {
    x <- x[x$front_definition == "union" & x$latitude_band == "global", ]
  }
  # Keep the original order within each source. Check the identifying
  # fields as well as both sides and their ratio before display rounding.
  rows <- values[values$analysis == if (name == "thresholds") "threshold" else name, ]
  stopifnot(nrow(rows) == nrow(x))
  fields <- c(minimum_exposed_species = "minimum_high_exposure_species",
              inside = "inside_ocean_area_high_exposure_pct",
              outside = "outside_ocean_area_high_exposure_pct",
              inside_to_outside_ratio = "high_exposure_inside_to_outside_ratio")
  if (name == "thresholds") fields <- c(inside = "inside_pct", outside = "outside_pct")
  if (name == "standardization") fields <- c(comparison = "scheme")
  if (name == "regional_omissions") fields <- c(fields, member = "omitted_region")
  for (field in names(fields)) stopifnot(identical(rows[[field]], x[[fields[[field]]]]))
  for (field in intersect(names(x), names(rows))) stopifnot(identical(rows[[field]], x[[field]]))
}
message("PASS  All 446 rows and the original area-weighted threshold changes")

# --- 2) Compare both threshold rules to the group section of Figure S4 -------

paired <- read.csv("outputs/tables/supplement/table_s3_groups.csv")
key <- function(x) paste(x$comparison, x$member)
for (rule in c("fixed", "cohort")) {
  x <- values[values$analysis == "groups" & values$threshold_rule == rule, ]
  index <- match(key(paired), key(x))
  stopifnot(nrow(x) == 14, !anyNA(index), !anyDuplicated(index),
            identical(paired$n_species, x$n_species[index]),
            identical(paired$maximum_exposed_species, x$maximum_exposed_species[index]),
            identical(paired[[paste0(rule, "_minimum_species")]], x$minimum_exposed_species[index]),
            identical(paired[[paste0(rule, "_inside_pct")]], x$inside[index]),
            identical(paired[[paste0(rule, "_outside_pct")]], x$outside[index]),
            identical(paired[[paste0(rule, "_ratio")]], x$inside_to_outside_ratio[index]))
  for (source in c("BirdLife", "AquaX")) {
    selection <- if (source == "BirdLife") "group_only" else "omit_group"
    seabirds <- x[x$comparison == selection & x$member == "Seabirds", ]
    group <- x[x$comparison == "group_only" & x$member == source, ]
    for (field in c("n_species", "maximum_exposed_species", "minimum_exposed_species",
                    "inside", "outside", "inside_to_outside_ratio")) {
      stopifnot(identical(group[[field]], seabirds[[field]]))
    }
  }
}
single <- values[values$analysis == "omissions", ]
stopifnot(nrow(single) == 212, all(table(single$member, single$threshold_rule) == 1),
          all(single$inside_to_outside_ratio > 1),
          sum(is.na(values$inside_to_outside_ratio)) == 16)
message("PASS  Both rules for all five taxa, both sources and the 106 single omissions")

# --- 3) Regenerate the table and protect the completed files -----------------

work <- tempfile("roadmap-table-s3-")
script <- "scripts/pipeline/prepare_table_s3.R"
command <- c("--vanilla", script, shQuote(work))
rscript <- file.path(R.home("bin"), "Rscript")
stopifnot(system2(rscript, command) == 0)
files <- c("table_s3.csv", "input_files.csv", "table_s3.pdf", "settings.txt")
hashes <- vapply(file.path(work, files), digest::digest, character(1), file = TRUE,
                 algo = "sha256", serialize = FALSE, USE.NAMES = FALSE)
check_regeneration(saved, work)
verify_recorded_files(file.path(saved, files[1]), hashes[1])
inputs <- read.csv(file.path(saved, "input_files.csv"))
stopifnot(nrow(inputs) == 12, identical(inputs$path[1:8], unname(paths[sources])))
verify_publication(inputs$path, inputs$sha256)
stopifnot(system2(rscript, command, stdout = FALSE, stderr = FALSE) != 0)
verify_recorded_files(file.path(work, files), hashes)
message("PASS  Reproduced CSV, source checksums and overwrite protection")

# --- 4) Check each label and all nine entries on every printed row ------------

# Arrange the geographic estimates by front, then the membership
# estimates by threshold rule. Keep the six printed dashes distinct.
three_columns <- function(x) {
  ratio <- x$inside_to_outside_ratio
  cbind(sprintf("%.2f", x$inside), sprintf("%.2f", x$outside),
        ifelse(is.na(ratio), "—", sprintf("%.3f", ratio)))
}

bands <- names(band_labels)[5:10]
geography <- lapply(names(front_labels), function(front) {
  x <- values[values$front_definition == front, ]
  counts <- x[x$analysis == "threshold" & x$minimum_exposed_species %in% 23:25, ]
  area <- x[x$analysis == "weighted" & x$latitude_band == "global", ]
  latitude <- x[x$analysis == "standardization", ]
  regions <- x[x$analysis == "regional_omissions", ]
  three_columns(rbind(counts, area, latitude[c(1, 4, 7, 2, 5, 8, 3, 6, 9), ],
                      regions[match(bands, regions$member), ]))
})
page_one <- do.call(cbind, geography)
names_one <- c("≥23 species", "≥24 species (Figure 1)", "≥25 species", "≥24 (area-weighted cutoff)",
               rep(c("Observed", "Three pooled bands", "Six hemispheric bands"), 3), band_labels[bands])

limits <- c("Thalassarche carteri", "Dermochelys coriacea", "Carcharhinus limbatus")
members <- c("full All species", paste("leave_one_out", limits), key(paired),
             "group_only BirdLife", "group_only AquaX")
selected <- function(rule) {
  x <- values[values$threshold_rule == rule, ]
  index <- match(members, key(x))
  stopifnot(!anyNA(index))
  x[index, ]
}
fixed <- selected("fixed")
cohort <- selected("cohort")
page_two <- cbind(fixed$n_species, fixed$maximum_exposed_species, three_columns(fixed),
                  cohort$minimum_exposed_species, three_columns(cohort))
names_two <- c("All mapped species", limits,
               rep(c("Sharks and rays", "Seabirds", "Pinnipeds", "Sea turtles", "Cetaceans"), 2),
               "BirdLife International (IUCN Red List)", "AquaX")

if (any(Sys.which(c("pdfinfo", "pdftotext")) == "")) stop("Install the Poppler command-line tools.")
weights <- read.csv(paths[["weights"]])
for (folder in c(saved, work)) {
  pdf <- shQuote(file.path(folder, "table_s3.pdf"))
  info <- system2("pdfinfo", pdf, stdout = TRUE)
  stopifnot(as.integer(sub("^Pages: +", "", grep("^Pages:", info, value = TRUE))) == 2)
  for (page in 1:2) {
    lines <- system2("pdftotext", c("-layout", "-f", page, "-l", page, pdf, "-"), stdout = TRUE)
    lines <- trimws(gsub("[[:space:]]+", " ", lines))
    expected <- if (page == 1) page_one else page_two
    labels <- if (page == 1) names_one else names_two
    rows <- grep("( [0-9.]+| —){9}$", lines, value = TRUE)
    stopifnot(length(rows) == nrow(expected))
    for (i in seq_along(rows)) {
      stopifnot(identical(rows[i], paste(labels[i], paste(expected[i, ], collapse = " "))))
    }
    if (page == 1) {
      for (scheme in c("three_bands", "six_bands")) {
        shares <- sprintf("%.4f", weights$weight[weights$scheme == scheme])
        stopifnot(any(grepl(paste(shares, collapse = ", "), lines, fixed = TRUE)))
      }
    }
  }
}
message("PASS  All 315 printed entries, row labels and nine latitude weights in each PDF")
