#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Figure S2. Fishing gear assignments by species
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Show the number of mapped species assigned to each gear and the
#    complete assignment matrix for the five taxonomic groups.
#
#  Inputs
#    Verified publication inputs from data-prep and the Step 06 species
#    checks. Use the original gear lists, including the zero-effort maps.
#
#  Outputs
#    Figure S2 as a PDF and PNG, the plotted assignments, gear counts
#    and input records. Choose a new output directory for each version.
#
#  Run from the repository root
#    Rscript --vanilla scripts/pipeline/plot_figure_s2.R \
#      outputs/figures/supplement/figure_s2 [PUBLICATION_INPUT_DIR]
# ==============================================================================

source("R/recorded_inputs.R")
source("R/paper_inputs.R")
source("R/paper_figures.R")

# --- 1) Check each mapped species against the original gear list --------------

args <- commandArgs(trailingOnly = TRUE)
if (!length(args) %in% 1:2) stop("Supply a new output directory and optional publication inputs.")
outdir <- sub("/+$", "", args[1])
if (!nzchar(outdir) || file.exists(outdir)) stop("Choose a new output directory: ", outdir)

paths <- if (length(args) == 2L) paper_inputs(TRUE, args[2]) else paper_inputs(TRUE)
labels <- read.csv(paths[["labels"]])
gears <- read.csv(paths[["gears"]])
qc <- read.csv(paths[["qc"]])
mapped <- labels[labels$map_status == "complete", ]
stopifnot(identical(labels$scientific_name[labels$map_status == "pending_range"], "Neophoca cinerea"),
          nrow(mapped) == 106, !anyDuplicated(mapped$scientific_name),
          identical(mapped$scientific_name, gears$scientific_name),
          identical(mapped$scientific_name, qc$scientific_name),
          identical(mapped$gears, qc$gears),
          identical(mapped$effort_status == "Zero recorded effort", qc$positive_cells == 0))

# An assignment indicates which gears were selected for the species.
# A mapped species with zero recorded hours retains all its assignments.
assigned <- as.matrix(gears[-1])
codes <- colnames(assigned)
lists <- strsplit(qc$gears, ";", fixed = TRUE)
stopifnot(ncol(assigned) == 16, all(assigned %in% 0:1), sum(assigned) == 383)
for (i in seq_along(lists)) {
  if (!identical(sort(codes[assigned[i, ] == 1]), sort(lists[[i]]))) {
    stop("Gear assignments differ for ", mapped$scientific_name[i])
  }
}
message("PASS  All 383 assignments match the original 106 gear lists")

# --- 2) Keep the same gear order in the summary and both matrix blocks --------

# The data-prep audit orders gears by frequency. Retain its order for
# ties and keep the original GFW codes in the two CSVs.
counts <- colSums(assigned)
stopifnot(all(counts > 0), all(diff(counts) <= 0))
gear_labels <- gsub("_", " ", codes, fixed = TRUE)
substr(gear_labels, 1, 1) <- toupper(substr(gear_labels, 1, 1))
frequency <- data.frame(gear = codes, label = gear_labels, mapped_species = unname(counts))

# Keep each group together and list full scientific names alphabetically.
# Both blocks have the same number of gear columns and the same row height.
left <- c("Sharks and rays", "Sea turtles")
right <- c("Seabirds", "Pinnipeds", "Cetaceans")
groups <- c(left, right)
stopifnot(setequal(mapped$taxon_label, groups))
index <- order(match(mapped$taxon_label, groups), mapped$scientific_name, method = "radix")
species <- data.frame(taxonomic_group = mapped$taxon_label, gears)[index, ]

# --- 3) Panel A. Count each species once per assigned gear -------------------

height <- 220
ink <- "#232323"
mark <- "#096477"
pale <- "#E2EBEE"
pitch <- 2.8
row_height <- 2.55

#' Place labels in millimetres from the upper left of the printed page
#' @param label Text for the figure.
#' @param x,y Horizontal and vertical positions.
#' @param size,face,colour Type size in points, font face and text colour.
#' @param just,angle Horizontal alignment and rotation in degrees.
#' @return A text grob.
figure_text <- function(label, x, y, size = 8, face = "plain", colour = ink,
                        just = "left", angle = 0) {
  grid::textGrob(label, x = x, y = height - y, default.units = "mm",
                 hjust = switch(just, left = 0, centre = 0.5, right = 1), vjust = 0.5,
                 rot = angle, gp = grid::gpar(fontsize = size, fontface = face, col = colour))
}

#' Draw eight gear frequencies on a common scale across both columns
#' @param rows Rows of the frequency table.
#' @param x Left edge of the column in millimetres.
#' @return A group of bars with the species counts at their ends.
gear_bars <- function(rows, x) {
  y <- 7.5 + 3.2 * (seq_along(rows) - 1)
  origin <- x + 28
  ticks <- seq(0, 60, 20)
  scale <- 0.74
  length_mm <- frequency$mapped_species[rows] * scale
  grid::grobTree(
    grid::segmentsGrob(x0 = origin + ticks * scale, x1 = origin + ticks * scale,
                       y0 = height - 6, y1 = height - 31.5, default.units = "mm",
                       gp = grid::gpar(col = "#D4DDE0", lwd = 0.65)),
    figure_text(ticks, origin + ticks * scale, 33.5, size = 7.5, colour = "grey35", just = "centre"),
    figure_text(frequency$label[rows], origin - 1.5, y, just = "right"),
    grid::rectGrob(x = origin, y = height - y, width = length_mm, height = 1.9,
                   just = "left", default.units = "mm", gp = grid::gpar(fill = mark, col = NA)),
    grid::rectGrob(x = origin + length_mm + 3, y = height - y, width = 5, height = 3,
                   default.units = "mm", gp = grid::gpar(fill = "white", col = NA)),
    figure_text(frequency$mapped_species[rows], origin + length_mm + 1.1, y, size = 8)
  )
}

# --- 4) Panel B. Place each assignment beside its species name ----------------

#' Draw one taxonomic group and its assigned gears
#' @param group Display name of the group.
#' @param x Left edge of the column in millimetres.
#' @param top Position of the group heading from the top of the page.
#' @return A group heading, scientific names and a row of gear cells per species.
species_group <- function(group, x, top) {
  rows <- species[species$taxonomic_group == group, ]
  y <- top + 4.1 + (seq_len(nrow(rows)) - 1) * row_height
  columns <- x + 42 + (seq_along(codes) - 0.5) * pitch
  keep <- which(as.matrix(rows[codes]) == 1, arr.ind = TRUE)
  # Leave a wider gutter every four columns to help trace long columns
  # from the gear headings to the species at the bottom of each block.
  guides <- x + 42 + c(4, 8, 12) * pitch
  grid::grobTree(
    grid::rectGrob(x = x, y = height - top, width = 86.8, height = 5, just = "left",
                   default.units = "mm", gp = grid::gpar(fill = "#DCE7EA", col = NA)),
    figure_text(sprintf("%s (n = %d)", group, nrow(rows)), x + 1, top, size = 8.5, face = "bold"),
    grid::rectGrob(x = x, y = height - y, width = 42, height = row_height,
                   just = "left", default.units = "mm",
                   gp = grid::gpar(col = NA, fill = rep(c("white", "#F4F7F8"), length.out = nrow(rows)))),
    figure_text(rows$scientific_name, x + 0.6, y, size = 7, face = "italic"),
    grid::rectGrob(x = rep(columns, each = length(y)), y = height - rep(y, length(columns)),
                   width = pitch - 0.22, height = row_height - 0.22, default.units = "mm",
                   gp = grid::gpar(fill = pale, col = NA)),
    grid::rectGrob(x = guides, y = height - mean(y), width = 0.53,
                   height = nrow(rows) * row_height, default.units = "mm",
                   gp = grid::gpar(fill = "white", col = NA)),
    grid::circleGrob(x = columns[keep[, "col"]], y = height - y[keep[, "row"]], r = 0.85,
                     default.units = "mm", gp = grid::gpar(fill = mark, col = NA))
  )
}

#' Repeat all gear names above each block of species
#' @param taxa Group names in display order.
#' @param x Left edge of the column in millimetres.
#' @return One column of the assignment matrix.
species_block <- function(taxa, x) {
  columns <- x + 42 + (seq_along(codes) - 0.5) * pitch
  block <- grid::grobTree(
    figure_text("Scientific name", x + 0.6, 62, face = "bold"),
    figure_text(gear_labels, columns, 63, size = 7, angle = 90)
  )
  top <- 67
  # Distribute the space between groups so both blocks finish on the same row.
  n <- sum(species$taxonomic_group %in% taxa)
  spacing <- (height - top - 5 - n * row_height) / (length(taxa) - 1)
  for (group in taxa) {
    block <- grid::addGrob(block, species_group(group, x, top))
    top <- top + sum(species$taxonomic_group == group) * row_height + spacing
  }
  block
}

# --- 5) Export the two panels together at double-column width -----------------

figure <- grid::grobTree(
  figure_text("A", 1, 3, size = 11, face = "bold"),
  figure_text("Species (n)", c(53, 144), 3, size = 8.5, just = "centre"),
  gear_bars(1:8, 1), gear_bars(9:16, 92),
  figure_text("B", 1, 39, size = 11, face = "bold"),
  grid::circleGrob(x = 71, y = height - 39, r = 0.85, default.units = "mm",
                   gp = grid::gpar(fill = mark, col = NA)),
  figure_text("Assigned", 74, 39),
  grid::rectGrob(x = 93, y = height - 39, width = 2.6, height = 2.6,
                 default.units = "mm", gp = grid::gpar(fill = pale, col = NA)),
  figure_text("Unassigned", 96, 39),
  species_block(left, 1), species_block(right, 92)
)
save_paper_figure(figure, outdir, "figure_s2", height = height)

# --- 6) Save the plotted rows in display order and record the inputs ----------

write.csv(species, file.path(outdir, "figure_s2_data.csv"), row.names = FALSE)
write.csv(frequency, file.path(outdir, "gear_frequency.csv"), row.names = FALSE)
files <- c(paths[c("labels", "gears", "qc")], "scripts/pipeline/plot_figure_s2.R",
           "R/recorded_inputs.R", "R/paper_inputs.R", "R/paper_figures.R")
hashes <- vapply(files, digest::digest, character(1), algo = "sha256", file = TRUE,
                 serialize = FALSE, USE.NAMES = FALSE)
# Record the filenames of the two data-prep tables so another checkout
# can verify them against the same handoff without using local paths.
files[1:2] <- basename(files[1:2])
write.csv(data.frame(path = unname(files), sha256 = hashes),
          file.path(outdir, "input_files.csv"), row.names = FALSE)
writeLines(c(
  paste0("Reference run: ", run_id, "."),
  "Gear inventory: GFW v20261019, 2016–2025.",
  paste("Mapped species:", nrow(qc), "with zero positive effort:", sum(qc$positive_cells == 0)),
  "A: species assigned to each gear. A species can appear in several bars.",
  "B: 1 indicates an assigned gear and 0 an unassigned gear.",
  "Order: gear frequency from the audit and scientific name within each group.",
  paste("Export: 180 x", height, "mm, Cairo PDF and 300 dpi PNG."),
  "", trimws(capture.output(sessionInfo()), which = "right")
), file.path(outdir, "settings.txt"))
message("Wrote Figure S2 and its supporting tables to ", outdir)
