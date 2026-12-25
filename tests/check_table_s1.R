#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check Table S1 species and gear records
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Verify every species, identifier, gear list and effort flag. Check
#    the two AquaX crosswalk entries and the pending range separately.
#
#  Inputs
#    Saved Table S1, data-prep publication inputs and Step 06 checks.
#
#  Outputs
#    Rebuild the table in temporary storage. Leave the manuscript copies
#    and both sets of source files in place.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_table_s1.R [PUBLICATION_INPUT_DIR]
# ==============================================================================

source("R/recorded_inputs.R")
source("tests/publication_inventory.R")
source("R/paper_inputs.R")

# --- 1) Compare every field to its source by scientific name -----------------

args <- commandArgs(trailingOnly = TRUE)
if (length(args) > 1L) stop("Supply only the optional publication input directory.")
paths <- if (length(args)) paper_inputs(TRUE, args[1]) else paper_inputs(TRUE)
saved <- "outputs/tables/supplement/table_s1"
species <- read.csv(file.path(saved, "table_s1.csv"), colClasses = "character", na.strings = "")
labels <- read.csv(paths[["labels"]], colClasses = "character", na.strings = "")
qc <- read.csv(paths[["qc"]])
index <- match(species$scientific_name, labels$scientific_name)
stopifnot(nrow(species) == 107, !anyNA(index), !anyDuplicated(index),
          identical(species$taxonomic_group, labels$taxon_label[index]),
          identical(species$range_source, labels$range_label[index]))
for (field in setdiff(names(species), c("taxonomic_group", "range_source"))) {
  stopifnot(identical(species[[field]], labels[[field]][index]))
}
taxa <- c("Sharks and rays", "Seabirds", "Pinnipeds", "Sea turtles", "Cetaceans")
stopifnot(identical(unique(species$taxonomic_group), taxa))
for (group in taxa) {
  names_in_group <- species$scientific_name[species$taxonomic_group == group]
  stopifnot(identical(names_in_group, sort(names_in_group, method = "radix")))
}
changed <- species[species$workbook_aphia_id != species$aphia_id, ]
stopifnot(identical(changed$scientific_name, c("Aetobatus flagellum", "Myliobatis peruvianus")),
          identical(changed$workbook_aphia_id, c("399773", "271490")),
          identical(changed$aphia_id, c("278241", "1841067")))
message("PASS  All species fields, taxonomic order and both AquaX crosswalk entries")

# --- 2) Verify inclusion, assigned gears and effort before the ocean mask -----

mapped <- species[species$inclusion == "Included", ]
pending <- species[species$inclusion == "Range pending", ]
index <- match(mapped$scientific_name, qc$scientific_name)
birds <- mapped$range_source == "BirdLife International (IUCN Red List)"
stopifnot(nrow(mapped) == 106, !anyNA(index), !anyDuplicated(index),
          sum(birds) == 40, identical(birds, mapped$taxonomic_group == "Seabirds"),
          sum(mapped$range_source == "AquaX") == 66,
          identical(as.integer(table(mapped$iucn_category)), c(18L, 37L, 51L)),
          identical(mapped$gears, qc$gears[index]),
          sum(lengths(strsplit(mapped$gears, ";", fixed = TRUE))) == 383,
          identical(mapped$effort_status == "Positive recorded effort", qc$positive_cells[index] > 0),
          sum(mapped$effort_status == "Zero recorded effort") == 4,
          identical(pending$scientific_name, "Neophoca cinerea"),
          pending$gears == "fixed_gear", is.na(pending$effort_status))
message("PASS  All 383 mapped assignments, four measured zeros and one pending range")

# --- 3) Regenerate the table and protect the completed files -----------------

work <- tempfile("roadmap-table-s1-")
script <- "scripts/pipeline/prepare_table_s1.R"
command <- c("--vanilla", script, shQuote(work), shQuote(dirname(paths[["labels"]])))
rscript <- file.path(R.home("bin"), "Rscript")
stopifnot(system2(rscript, command) == 0)
files <- c("table_s1.csv", "input_files.csv", "table_s1.pdf", "settings.txt")
hashes <- vapply(file.path(work, files), digest::digest, character(1), file = TRUE,
                 algo = "sha256", serialize = FALSE, USE.NAMES = FALSE)
check_regeneration(saved, work)
verify_recorded_files(file.path(saved, files[1]), hashes[1])
inputs <- read.csv(file.path(saved, "input_files.csv"))
prep <- paths[c("labels", "gears", "sources")]
stopifnot(nrow(inputs) == 8, identical(inputs$path[1:3], basename(prep)))
inputs$path[1:3] <- prep
verify_publication(inputs$path, inputs$sha256)
stopifnot(system2(rscript, command, stdout = FALSE, stderr = FALSE) != 0)
verify_recorded_files(file.path(work, files), hashes)
message("PASS  Reproduced CSV, source checksums and overwrite protection")

# --- 4) Check each scientific name once in both six-page copies --------------

if (any(Sys.which(c("pdfinfo", "pdftotext")) == "")) stop("Install the Poppler command-line tools.")
for (folder in c(saved, work)) {
  pdf <- shQuote(file.path(folder, "table_s1.pdf"))
  info <- system2("pdfinfo", pdf, stdout = TRUE)
  lines <- system2("pdftotext", c("-layout", pdf, "-"), stdout = TRUE)
  stopifnot(as.integer(sub("^Pages: +", "", grep("^Pages:", info, value = TRUE))) == 6)
  text <- paste(lines, collapse = " ")
  for (name in species$scientific_name) {
    stopifnot(sum(gregexpr(name, text, fixed = TRUE)[[1]] > 0) == 1)
  }
}
message("PASS  All 107 species appear once in each PDF")
