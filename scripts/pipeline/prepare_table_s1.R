#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Table S1. Species, range sources and fishing gears
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    List all species in the workbook and identify those included in the
#    fishing exposure analysis. Distinguish zero effort from a pending range.
#
#  Inputs
#    Verified species labels and gear assignments from data-prep, the
#    Step 06 manifest and the species checks before the ocean mask.
#
#  Outputs
#    Table S1 as a CSV and PDF with the input records. Choose a new
#    output directory for each version.
#
#  Run from the repository root
#    Rscript --vanilla scripts/pipeline/prepare_table_s1.R \
#      outputs/tables/supplement/table_s1 [PUBLICATION_INPUT_DIR]
# ==============================================================================

source("R/recorded_inputs.R")
source("R/paper_inputs.R")

# --- 1) Link the 107 workbook entries to the Step 06 manifest ----------------

args <- commandArgs(trailingOnly = TRUE)
if (!length(args) %in% 1:2) stop("Supply a new output directory and optional publication inputs.")
outdir <- sub("/+$", "", args[1])
if (!nzchar(outdir) || file.exists(outdir)) stop("Choose a new output directory: ", outdir)

paths <- if (length(args) == 2L) paper_inputs(TRUE, args[2]) else paper_inputs(TRUE)
sources <- read.csv(paths[["sources"]])
manifest_path <- "outputs/provenance/fronts-analysis-106-f0cd107/exposure/species_manifest.csv"
verify_recorded_files(manifest_path, sources$sha256[sources$input == "manifest"])
labels <- read.csv(paths[["labels"]], colClasses = "character", na.strings = "")
manifest <- read.csv(manifest_path, colClasses = "character")
qc <- read.csv(paths[["qc"]], colClasses = "character")
gears <- read.csv(paths[["gears"]])

# Keep the workbook and analysis AphiaIDs side by side. The two
# AquaX crosswalk entries retain the species names used in Step 06.
stopifnot(nrow(labels) == 107, !anyDuplicated(labels$scientific_name),
          nrow(manifest) == 107, !anyDuplicated(manifest$scientific_name))
manifest <- manifest[match(labels$scientific_name, manifest$scientific_name), ]
fields <- c("scientific_name", "common_name", "workbook_aphia_id", "aphia_id", "range_source", "gears")
for (field in fields) stopifnot(identical(labels[[field]], manifest[[field]]))
stopifnot(identical(labels$map_status, manifest$status),
          all(manifest$gfw_version == "v20261019"), all(manifest$gfw_start_date == "2016-01-01"),
          all(manifest$gfw_end_date == "2025-12-31"))

# --- 2) Check the mapped cohort and the one pending range separately ---------

mapped <- labels[labels$map_status == "complete", ]
pending <- labels[labels$map_status == "pending_range", ]
stopifnot(nrow(mapped) == 106, all(mapped$inclusion == "Included"),
          identical(pending$scientific_name, "Neophoca cinerea"),
          pending$inclusion == "Range pending", is.na(pending$effort_status),
          !pending$scientific_name %in% qc$scientific_name,
          nrow(qc) == 106, !anyDuplicated(qc$scientific_name))
qc <- qc[match(mapped$scientific_name, qc$scientific_name), ]
for (field in fields) stopifnot(identical(mapped[[field]], qc[[field]]))
positive <- as.numeric(qc$positive_cells) > 0
stopifnot(sum(positive) == 102,
          identical(mapped$effort_status == "Positive recorded effort", positive),
          identical(mapped$effort_status == "Zero recorded effort", !positive))

# Check the gear sets behind Figure S2 while retaining the original
# order in each species' list. The pending assignment is workbook only.
stopifnot(nrow(gears) == 106, !anyDuplicated(gears$scientific_name),
          setequal(gears$scientific_name, mapped$scientific_name))
assigned <- as.matrix(gears[match(mapped$scientific_name, gears$scientific_name), -1])
lists <- strsplit(mapped$gears, ";", fixed = TRUE)
stopifnot(ncol(assigned) == 16, all(assigned %in% 0:1), sum(assigned) == 383,
          all(rowSums(assigned) == lengths(lists)))
for (i in seq_along(lists)) {
  stopifnot(setequal(lists[[i]], colnames(assigned)[assigned[i, ] == 1]))
}
message("PASS  All 107 entries, 106 mapped species and 383 mapped gear assignments")

# --- 3) Use the paper labels and order species within each taxonomic group ---

taxa <- c("Sharks and rays", "Seabirds", "Pinnipeds", "Sea turtles", "Cetaceans")
stopifnot(setequal(labels$taxon_label, taxa),
          all(labels$iucn_category %in% c("CR", "EN", "VU")),
          all(labels$range_label[labels$taxon_label == "Seabirds"] ==
                "BirdLife International (IUCN Red List)"),
          all(labels$range_label[labels$taxon_label != "Seabirds"] == "AquaX"))
species <- data.frame(
  taxonomic_group = labels$taxon_label, scientific_name = labels$scientific_name,
  common_name = labels$common_name, family = labels$family, iucn_category = labels$iucn_category,
  workbook_aphia_id = labels$workbook_aphia_id, aphia_id = labels$aphia_id,
  range_source = labels$range_label, gears = labels$gears,
  inclusion = labels$inclusion, effort_status = labels$effort_status
)
index <- order(match(species$taxonomic_group, taxa), species$scientific_name, method = "radix")
species <- species[index, ]

# --- 4) Fit the original gear lists to the printed table ---------------------

# Break long lists between gears. Measure the printed labels on the
# same Cairo device as the table and keep each species on one page.
ink <- "#232323"
mark <- "#096477"
band <- "#DCE7EA"
mm <- function(x) grid::unit(x, "mm")

#' Place a label relative to the upper left of a landscape A4 page
#' @param label,x,y Text and its position in millimetres.
#' @param size,face,colour,just Type size, face, colour and justification.
#' @return Draw the label on the current page.
table_text <- function(label, x, y, size = 8, face = "plain", colour = ink, just = "left") {
  grid::grid.text(label, mm(x), mm(210 - y), just = just,
                  gp = grid::gpar(fontsize = size, fontface = face, col = colour))
}

#' Wrap one list of Global Fishing Watch categories in workbook order
#' @param codes Original gear codes for one species.
#' @return One or more lines of gear labels.
gear_lines <- function(codes) {
  words <- gsub("_", " ", strsplit(codes, ";", fixed = TRUE)[[1]], fixed = TRUE)
  substr(words[1], 1, 1) <- toupper(substr(words[1], 1, 1))
  lines <- character()
  line <- words[1]
  for (word in words[-1]) {
    next_line <- paste(line, word, sep = ", ")
    if (grid::convertWidth(grid::stringWidth(next_line), "mm", valueOnly = TRUE) > 82) {
      lines <- c(lines, paste0(line, ","))
      line <- word
    } else {
      line <- next_line
    }
  }
  c(lines, line)
}

# --- 5) Repeat the column headings, range sources and notes on each page -----

#' Print one page of species records
#' @param x Selected species in display order.
#' @param page,pages Current page number and total number of pages.
#' @return Draw the page with a separate heading for each taxonomic group.
species_page <- function(x, page, pages) {
  grid::grid.newpage()
  grid::pushViewport(grid::viewport(gp = grid::gpar(fontfamily = "sans", fontsize = 8)))
  on.exit(grid::popViewport())
  table_text("Table S1.", 10, 12, 13, "bold", mark)
  table_text("Species, range sources and fishing gear assignments", 33, 12, 13, "bold")
  table_text(sprintf("%d / %d", page, pages), 287, 12, 9, "bold", mark, "right")
  grid::grid.lines(mm(c(10, 287)), mm(c(192, 192)), gp = grid::gpar(col = mark, lwd = 1.2))
  table_text(c("Scientific name", "Common name", "Family", "Assigned fishing gears"),
             c(11, 54, 98, 157), 22.5, 8.5, "bold")
  table_text(c("IUCN", "AphiaID", "Inclusion", "Effort"), c(131, 146, 254, 278),
             22.5, 8.5, "bold", just = "centre")

  # Distribute spare space across the rows after allowing for wrapped
  # gear names and one range-source heading per group on the page.
  lines <- lapply(x$gears, gear_lines)
  groups <- unique(x$taxonomic_group)
  extra <- (lengths(lines) - 1) * 3.25
  base <- (155 - 7 * length(groups) - sum(extra)) / nrow(x)
  stopifnot(base >= 4.5)
  top <- 26
  for (group in groups) {
    rows <- which(x$taxonomic_group == group)
    source <- unique(x$range_source[rows])
    stopifnot(length(source) == 1)
    grid::grid.rect(mm(10), mm(210 - top - 3.5), mm(277), mm(7), just = "left",
                    gp = grid::gpar(fill = band, col = NA))
    table_text(group, 11, top + 3.5, 9, "bold")
    table_text(paste("Range source  ", source), 286, top + 3.5, 8.5, "bold", mark, "right")
    top <- top + 7
    for (i in rows) {
      height <- base + extra[i]
      y <- top + height / 2
      pending <- x$inclusion[i] == "Range pending"
      effort <- if (pending) "" else sub(" recorded effort$", "", x$effort_status[i])
      fill <- if (pending) "#FFF1E6" else if (i %% 2 == 0) "#F3F6F7" else "white"
      grid::grid.rect(mm(10), mm(210 - y), mm(277), mm(height), just = "left",
                      gp = grid::gpar(fill = fill, col = NA))
      table_text(x$scientific_name[i], 11, y, face = "italic")
      table_text(x$common_name[i], 54, y)
      table_text(x$family[i], 98, y)
      table_text(x$iucn_category[i], 131, y, just = "centre")
      table_text(x$aphia_id[i], 146, y, just = "centre")
      table_text(lines[[i]], 157, y - extra[i] / 2 + 3.25 * (seq_along(lines[[i]]) - 1))
      table_text(x$inclusion[i], 254, y, just = "centre")
      table_text(effort, 278, y, face = if (effort == "Zero") "bold" else "plain", just = "centre")
      top <- top + height
    }
  }
  grid::grid.lines(mm(c(10, 287)), mm(c(29, 29)), gp = grid::gpar(col = mark, lwd = 0.8))
  table_text("IUCN categories are CR (Critically Endangered), EN (Endangered) and VU (Vulnerable).", 10, 186.5)
  table_text(paste("Positive effort means Global Fishing Watch recorded fishing hours for an assigned gear",
                   "in at least one range cell from 2016 to 2025, before the ocean mask."), 10, 191)
  table_text(paste("Zero means no positive hours were recorded across the range.",
                   "A blank indicates a pending range excluded from the analysis."), 10, 195.5)
  # The map identifier is printed in the table. Retain the original
  # workbook identifier in a page note for each crosswalk entry.
  changed <- which(x$aphia_id != x$workbook_aphia_id)
  if (length(changed)) {
    note <- paste(x$common_name[changed], x$workbook_aphia_id[changed], collapse = ", ")
    table_text(paste0("The table uses the AquaX model ID. The original workbook lists ", note, "."),
               10, 200, colour = mark)
  }
}

#' Write the six pages with complete taxonomic blocks on the final page
#' @param path New PDF destination.
#' @return Close the graphics device after drawing the table.
print_table <- function(path) {
  pages <- c(rep(1:3, each = 17), rep(4:5, each = 20), rep(6, 16))
  stopifnot(all(species$taxonomic_group[pages <= 3] == taxa[1]),
            all(species$taxonomic_group[pages %in% 4:5] == taxa[2]),
            identical(unique(species$taxonomic_group[pages == 6]), taxa[3:5]))
  grDevices::cairo_pdf(path, width = 297 / 25.4, height = 210 / 25.4, onefile = TRUE)
  on.exit(grDevices::dev.off())
  for (i in unique(pages)) species_page(species[pages == i, ], i, max(pages))
}

# --- 6) Save the species inventory and the verified source identities --------

if (!capabilities("cairo")) stop("The PDF export requires Cairo.")
if (!dir.create(outdir, recursive = TRUE)) stop("Cannot create ", outdir)
print_table(file.path(outdir, "table_s1.pdf"))
write.csv(species, file.path(outdir, "table_s1.csv"), row.names = FALSE, na = "")
files <- c(paths[c("labels", "gears", "sources", "qc")], manifest_path,
           "scripts/pipeline/prepare_table_s1.R", "R/recorded_inputs.R", "R/paper_inputs.R")
hashes <- vapply(files, digest::digest, character(1), algo = "sha256", file = TRUE,
                 serialize = FALSE, USE.NAMES = FALSE)
files[1:3] <- basename(files[1:3])
write.csv(data.frame(path = unname(files), sha256 = hashes),
          file.path(outdir, "input_files.csv"), row.names = FALSE)
writeLines(c(
  "Reference run: fronts-analysis-106-f0cd107, species manifest and Step 06 checks.",
  paste("Workbook:", sources$file[sources$input == "workbook"]),
  paste("Workbook SHA-256:", sources$sha256[sources$input == "workbook"]),
  "GFW v20261019, 2016-01-01 to 2025-12-31. Effort precedes the ocean mask.",
  "Order: taxonomic group, then scientific name. Gear lists preserve workbook order.",
  "CSV: workbook and analysis AphiaIDs. PDF: analysis ID with notes for the two exceptions.",
  "Export: six landscape A4 pages, Cairo PDF.",
  "", trimws(capture.output(sessionInfo()), which = "right")
), file.path(outdir, "settings.txt"))
message("Wrote Table S1 and its input records to ", outdir)
