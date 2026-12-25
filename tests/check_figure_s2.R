#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check Figure S2 species and fishing gears
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Rebuild each assignment from the Step 06 gear lists. Recount the
#    bars and match the plotted species to the five taxonomic groups.
#
#  Inputs
#    Saved Figure S2 products and the recorded QC and publication inputs.
#
#  Outputs
#    Render a temporary copy and report checks to the console.
#    Leave the saved products and source files in place.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_figure_s2.R [PUBLICATION_INPUT_DIR]
# ==============================================================================

source("R/recorded_inputs.R")
source("tests/publication_inventory.R")
source("R/paper_inputs.R")

# --- 1) Verify the saved records and both graphics formats -------------------

args <- commandArgs(trailingOnly = TRUE)
if (length(args) > 1L) stop("Supply only the optional publication input directory.")
paths <- if (length(args)) paper_inputs(TRUE, args[1]) else paper_inputs(TRUE)
saved <- "outputs/figures/supplement/figure_s2"
script <- "scripts/pipeline/plot_figure_s2.R"
inputs <- read.csv(file.path(saved, "input_files.csv"))
stopifnot(nrow(inputs) == 7, !anyDuplicated(inputs$path),
          identical(inputs$path[1:2], basename(paths[c("labels", "gears")])))
inputs$path[1:2] <- paths[c("labels", "gears")]
verify_publication(inputs$path, inputs$sha256)
pdf <- file.path(saved, "figure_s2.pdf")
png <- file.path(saved, "figure_s2.png")
stopifnot(identical(readBin(pdf, "raw", 4), charToRaw("%PDF")),
          identical(readBin(png, "raw", 4), as.raw(c(137, 80, 78, 71))))
message("PASS  Recorded inputs, plotting scripts and both Figure S2 formats")

# --- 2) Match the plotted species with the mapped cohort and its gear lists ---

species <- read.csv(file.path(saved, "figure_s2_data.csv"))
frequency <- read.csv(file.path(saved, "gear_frequency.csv"))
labels <- read.csv(paths[["labels"]])
qc <- read.csv(paths[["qc"]])
names_in_figure <- species$scientific_name
rows <- match(names_in_figure, qc$scientific_name)
label_rows <- match(names_in_figure, labels$scientific_name)
stopifnot(nrow(species) == 106, !anyDuplicated(names_in_figure),
          setequal(names_in_figure, qc$scientific_name),
          all(labels$map_status[label_rows] == "complete"),
          identical(species$taxonomic_group, labels$taxon_label[label_rows]),
          identical(sort(as.integer(table(species$taxonomic_group))), c(4L, 4L, 7L, 40L, 51L)),
          sum(qc$positive_cells[rows] == 0) == 4)
for (group in unique(species$taxonomic_group)) {
  names_in_group <- names_in_figure[species$taxonomic_group == group]
  stopifnot(identical(names_in_group, sort(names_in_group, method = "radix")))
}

# Count assignments from the original strings independently of the
# binary matrix. The same species can contribute to several bars.
lists <- strsplit(qc$gears[rows], ";", fixed = TRUE)
codes <- frequency$gear
counts <- table(unlist(lists))
stopifnot(length(codes) == 16, setequal(codes, names(counts)),
          identical(names(species)[-(1:2)], codes),
          all(frequency$mapped_species == counts[codes]),
          all(diff(frequency$mapped_species) <= 0), sum(counts) == 383)
for (gear in codes) {
  expected <- vapply(lists, function(x) gear %in% x, logical(1))
  stopifnot(all(species[[gear]] == expected))
}
message("PASS  All 1,696 cells and the 16 frequencies match the original 106 gear lists")

# --- 3) Compare a new render and reject an existing destination ---------------

work <- tempfile("roadmap-figure-s2-")
command <- c("--vanilla", script, shQuote(work), shQuote(dirname(paths[["gears"]])))
rscript <- file.path(R.home("bin"), "Rscript")
stopifnot(system2(rscript, command) == 0)
check_regeneration(saved, work)
files <- c("figure_s2_data.csv", "gear_frequency.csv")
hashes <- vapply(file.path(saved, files), digest::digest, character(1), file = TRUE,
                 algo = "sha256", serialize = FALSE, USE.NAMES = FALSE)
verify_recorded_files(file.path(work, files), hashes)
stopifnot(system2(rscript, command, stdout = FALSE, stderr = FALSE) != 0)
verify_recorded_files(file.path(work, files), hashes)
message("PASS  Regenerated data and refusal to overwrite a completed Figure S2 directory")
