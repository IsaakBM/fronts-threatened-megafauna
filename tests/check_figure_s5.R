#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check Figure S5 species exposure differences
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Match every species and group to Step 12. Check the three measured
#    ties and the three seabirds with no mapped range inside fronts.
#
#  Inputs
#    The saved Figure S5 products, Step 12 tables and data-prep labels.
#
#  Outputs
#    Render a second copy in temporary storage. Leave the saved figure
#    and original analyses in place.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_figure_s5.R [PUBLICATION_INPUT_DIR]
# ==============================================================================

source("R/recorded_inputs.R")
source("tests/publication_inventory.R")
source("R/paper_inputs.R")

# --- 1) Match every original column to the combined-front records ------------

args <- commandArgs(trailingOnly = TRUE)
if (length(args) > 1L) stop("Supply only the optional publication input directory.")
paths <- if (length(args)) paper_inputs(TRUE, args[1]) else paper_inputs(TRUE)
saved <- "outputs/figures/supplement/figure_s5"
species <- read.csv(file.path(saved, "figure_s5_data.csv"))
groups <- read.csv(file.path(saved, "group_summary.csv"))
labels <- read.csv(paths[["labels"]])

#' Check a complete set of Step 12 records in the order used for the figure
#' @param plotted Saved figure table.
#' @param path Original table with all three front definitions.
#' @param key Field identifying a species or group.
#' @return The matched row count, invisibly.
check_records <- function(plotted, path, key) {
  original <- read.csv(path)
  original <- original[original$front_definition == "union", ]
  index <- match(plotted[[key]], original[[key]])
  stopifnot(nrow(plotted) == nrow(original), !anyNA(index), !anyDuplicated(index))
  for (field in names(original)) {
    stopifnot(identical(plotted[[field]], original[[field]][index]))
  }
  invisible(length(index))
}

stopifnot(check_records(species, paths[["pairs"]], "scientific_name") == 106,
          check_records(groups, paths[["taxa"]], "taxonomic_group") == 6)
index <- match(species$scientific_name, labels$scientific_name)
stopifnot(all(labels$map_status[index] == "complete"),
          identical(species$taxon_label, labels$taxon_label[index]),
          identical(species$range_label, labels$range_label[index]))
message("PASS  All 106 species, six summaries and publication labels match their sources")

# --- 2) Check panel A counts and medians against the species in panel B ------

paired <- species[species$panel == "B", ]
stopifnot(nrow(paired) == 103, all(paired$coverage == "both"),
          all(paired$inside_range_km2 > 0), all(paired$outside_range_km2 > 0),
          isTRUE(all.equal(paired$difference_pp, paired$inside_pct - paired$outside_pct)),
          identical(unique(paired$taxon_label), groups$taxon_label[-1]))
for (i in seq_len(nrow(groups))) {
  group <- groups[i, ]
  keep <- group$taxon_label == "All species" | paired$taxon_label == group$taxon_label
  difference <- paired$difference_pp[keep]
  stopifnot(length(difference) == group$paired, sum(difference < 0) == group$higher_outside,
            sum(difference > 0) == group$higher_inside, sum(difference == 0) == group$equal,
            isTRUE(all.equal(median(difference), group$median_difference_pp)))
  if (i > 1) stopifnot(all(diff(difference) >= 0))
}
stopifnot(groups$higher_outside[1] == 73, groups$higher_inside[1] == 27, groups$equal[1] == 3,
          round(groups$median_difference_pp[1], 2) == -4.65)
message("PASS  Group order, signs, medians and the 73 outside, 27 inside and three equal pairs")

# --- 3) Keep measured zeros distinct from missing area in panel C ------------

ties <- paired[paired$difference_pp == 0, ]
unpaired <- species[species$panel == "C", ]
stopifnot(nrow(ties) == 3, all(ties$inside_pct == 0), all(ties$outside_pct == 0),
          all(is.na(ties$inside_to_outside_ratio)), sum(!species$positive_ocean_effort) == 4,
          identical(unpaired$scientific_name, c("Fregata aquila", "Leucocarbo carunculatus",
                                                "Pseudobulweria macgillivrayi")),
          all(unpaired$coverage == "outside_only"), all(unpaired$inside_range_km2 == 0),
          all(is.na(unpaired$inside_pct)), all(is.na(unpaired$difference_pp)),
          identical(round(unpaired$outside_pct, 2), c(79.13, 0, 79.80)))
message("PASS  Measured ties and three unpaired outside percentages, including a measured zero")

# --- 4) Reproduce both tables and prevent a second run from overwriting them --

script <- "scripts/pipeline/plot_figure_s5.R"
work <- tempfile("roadmap-figure-s5-")
command <- c("--vanilla", script, shQuote(work), shQuote(dirname(paths[["labels"]])))
rscript <- file.path(R.home("bin"), "Rscript")
stopifnot(system2(rscript, command) == 0)
for (folder in c(saved, work)) {
  inputs <- read.csv(file.path(folder, "input_files.csv"))
  stopifnot(nrow(inputs) == 7, !anyDuplicated(inputs$path), inputs$path[1] == "species_labels.csv")
  inputs$path[1] <- paths[["labels"]]
  verify_publication(inputs$path, inputs$sha256, archived = folder == saved)
  pdf <- file.path(folder, "figure_s5.pdf")
  png <- file.path(folder, "figure_s5.png")
  stopifnot(identical(readBin(pdf, "raw", 4), charToRaw("%PDF")),
            identical(readBin(png, "raw", 4), as.raw(c(137, 80, 78, 71))))
}
files <- c("figure_s5_data.csv", "group_summary.csv", "input_files.csv",
           "settings.txt", "figure_s5.pdf", "figure_s5.png")
hashes <- vapply(file.path(work, files), digest::digest, character(1), file = TRUE,
                 algo = "sha256", serialize = FALSE, USE.NAMES = FALSE)
check_regeneration(saved, work)
verify_recorded_files(file.path(saved, files[1:2]), hashes[1:2])
stopifnot(system2(rscript, command, stdout = FALSE, stderr = FALSE) != 0)
verify_recorded_files(file.path(work, files), hashes)
message("PASS  Both formats, regenerated tables, input hashes and overwrite protection")
