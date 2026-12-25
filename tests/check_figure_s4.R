#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check Figure S4 sensitivity comparisons
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Verify each plotted ratio, threshold, group size and area percentage.
#    Check both sets of ranks and the additional comparisons in Table S3.
#
#  Inputs
#    Figure S4, the Table S3 group section and the Step 11 and Step 13 tables.
#
#  Outputs
#    Render a fresh copy in a temporary directory. Leave the publication
#    files and original sensitivity tables in place.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_figure_s4.R
# ==============================================================================

source("R/recorded_inputs.R")
source("tests/publication_inventory.R")
source("R/paper_inputs.R")

# --- 1) Render both formats and check that a second run leaves them alone -----

saved <- "outputs/figures/supplement/figure_s4"
work <- tempfile("roadmap-figure-s4-")
script <- "scripts/pipeline/plot_figure_s4.R"
rscript <- file.path(R.home("bin"), "Rscript")
command <- c("--vanilla", script, shQuote(work))
stopifnot(system2(rscript, command) == 0)
files <- c("figure_s4.png", "figure_s4.pdf", "figure_s4_data.csv", "input_files.csv", "settings.txt")
hashes <- vapply(file.path(work, files), digest::digest, character(1), file = TRUE,
                 algo = "sha256", serialize = FALSE, USE.NAMES = FALSE)
stopifnot(system2(rscript, command, stdout = FALSE, stderr = FALSE) != 0)
verify_recorded_files(file.path(work, files), hashes)

# Fonts and PDF timestamps can vary. Match the underlying data and
# input inventories between runs and check each file format separately.
for (folder in c(work, saved)) {
  pdf <- file.path(folder, "figure_s4.pdf")
  png <- file.path(folder, "figure_s4.png")
  stopifnot(identical(readBin(pdf, "raw", 4), charToRaw("%PDF")),
            identical(readBin(png, "raw", 4), as.raw(c(137, 80, 78, 71))))
  inputs <- read.csv(file.path(folder, "input_files.csv"))
  stopifnot(nrow(inputs) == 8, !anyDuplicated(inputs$path))
  verify_publication(inputs$path, inputs$sha256, archived = folder == saved)
}
check_regeneration(saved, work)
verify_recorded_files(file.path(saved, files[3]), hashes[3])
message("PASS  Recorded and regenerated figure data, input hashes and overwrite protection")

# --- 2) Match the reference and panels A to C by member and threshold --------

paths <- paper_inputs()
values <- read.csv(file.path(saved, "figure_s4_data.csv"))
stopifnot(nrow(values) == 230, all(values$front_definition == "union"),
          all(values$minimum_high_exposure_species[values$threshold_rule == "fixed"] == 24))
rows <- values[values$panel != "D", ]
fields <- setdiff(names(rows), c("panel", "rank"))
original <- do.call(rbind, lapply(paths[c("full", "omissions", "groups")], function(path) {
  x <- read.csv(path)
  x[x$latitude_band == "global" & x$front_definition == "union" &
      x$grouping != "range_source", fields]
}))
key <- function(x) paste(x$comparison, x$grouping, x$member, x$threshold_rule)
index <- match(key(rows), key(original))
stopifnot(nrow(original) == 234, nrow(rows) == 224, !anyNA(index), !anyDuplicated(index))
for (field in fields) stopifnot(identical(rows[[field]], original[[field]][index]))
reference <- rows[rows$panel == "Reference", ]
stopifnot(nrow(reference) == 2, all(reference$n_species == 106),
          all(round(reference$high_exposure_inside_to_outside_ratio, 6) == 1.598653))
message("PASS  Both reference rows and all 222 plotted Step 11 sensitivity rows")

# --- 3) Check both independently ranked series and their named endpoints ------

a <- rows[rows$panel == "A", ]
for (rule in c("fixed", "cohort")) {
  x <- a[a$threshold_rule == rule, ]
  ratios <- x$high_exposure_inside_to_outside_ratio
  stopifnot(identical(x$rank, 1:106), !anyDuplicated(x$member), all(x$n_species == 105),
            all(diff(ratios) >= 0), all(ratios > 1), x$member[1] == "Thalassarche carteri")
  if (rule == "fixed") {
    stopifnot(x$member[106] == "Dermochelys coriacea",
              identical(round(range(ratios), 3), c(1.576, 1.904)))
  } else {
    stopifnot(x$member[106] == "Carcharhinus limbatus",
              identical(round(range(ratios), 3), c(1.371, 1.622)),
              sum(x$minimum_high_exposure_species == 23) == 60,
              sum(x$minimum_high_exposure_species == 24) == 46)
  }
}
message("PASS  Both omission ranges, thresholds, ranks and species labels")

# --- 4) Distinguish undefined ratios from lower exposure inside fronts -------

b <- rows[rows$panel == "B", ]
c_only <- rows[rows$panel == "C", ]
stopifnot(nrow(b) == 5, nrow(c_only) == 5, identical(b$member, c_only$member),
          all(b$comparison == "omit_group"), all(b$threshold_rule == "fixed"),
          all(c_only$comparison == "group_only"), all(c_only$threshold_rule == "cohort"),
          identical(c_only$minimum_high_exposure_species, c(20L, 5L, 2L, 3L, 2L)),
          all(b$n_species + c_only$n_species == 106))
missing <- rows[is.na(rows$high_exposure_inside_to_outside_ratio), ]
stopifnot(nrow(missing) == 1, all(missing$threshold_rule == "fixed"),
          all(missing$inside_ocean_area_high_exposure_pct == 0),
          all(missing$outside_ocean_area_high_exposure_pct == 0),
          identical(missing$member[missing$panel == "B"], "Sharks & Rays"),
          missing$maximum_exposed_species[missing$panel == "B"] == 18)
lower <- c_only$member[which(c_only$high_exposure_inside_to_outside_ratio < 1)]
stopifnot(setequal(lower, c("Pinnipeds", "Cetacean")))
message("PASS  Fixed omissions in B, group-specific thresholds in C and one undefined ratio")

# --- 5) Verify the omitted band and both retained-area percentages -----------

d <- values[values$panel == "D", ]
bands <- read.csv(paths[["regional_omissions"]])
bands <- bands[bands$front_definition == "union", ]
index <- match(d$member, bands$omitted_region)
stopifnot(nrow(d) == 6, !anyNA(index), !anyDuplicated(index),
          all(d$threshold_rule == "fixed"), all(is.na(d$maximum_exposed_species)),
          identical(round(range(d$high_exposure_inside_to_outside_ratio), 3), c(1.420, 1.882)))
for (field in intersect(names(bands), names(d))) {
  stopifnot(identical(d[[field]], bands[[field]][index]))
}
message("PASS  Six regional omissions and the saved Step 13 area percentages and ratios")

# --- 6) Recover both threshold rules and every group maximum in Table S3 ------

table_file <- "outputs/tables/supplement/table_s3_groups.csv"
copy <- file.path(work, "table_s3_groups.csv")
command <- c("--vanilla", "scripts/pipeline/prepare_table_s3_groups.R", shQuote(copy))
stopifnot(system2(rscript, command) == 0,
          system2(rscript, command, stdout = FALSE, stderr = FALSE) != 0,
          identical(readLines(copy), readLines(table_file)))
groups <- read.csv(table_file)
stopifnot(nrow(groups) == 10, sum(is.na(groups$fixed_ratio)) == 5,
          all(is.finite(groups$cohort_ratio)))
fields <- c(minimum_species = "minimum_high_exposure_species",
            inside_pct = "inside_ocean_area_high_exposure_pct",
            outside_pct = "outside_ocean_area_high_exposure_pct",
            ratio = "high_exposure_inside_to_outside_ratio")
for (rule in c("fixed", "cohort")) {
  source_rows <- original[original$grouping == "taxonomic_group" & original$threshold_rule == rule, ]
  index <- match(paste(groups$comparison, groups$member), paste(source_rows$comparison, source_rows$member))
  stopifnot(nrow(source_rows) == 10, !anyNA(index), !anyDuplicated(index),
            identical(groups$n_species, source_rows$n_species[index]),
            identical(groups$maximum_exposed_species, source_rows$maximum_exposed_species[index]))
  for (field in names(fields)) {
    column <- paste(rule, field, sep = "_")
    stopifnot(identical(groups[[column]], source_rows[[fields[[field]]]][index]))
  }
}
message("PASS  All 20 original group comparisons, maximum counts and Table S3 overwrite protection")
