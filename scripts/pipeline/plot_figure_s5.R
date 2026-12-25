#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Figure S5. Fishing exposure within species ranges
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Compare the share of each species' mapped ocean range with recorded
#    fishing effort inside and outside combined fronts. Retain zero effort
#    and report species with range on only one side separately.
#
#  Inputs
#    Verified Step 12 species and group comparisons and the publication
#    labels from data-prep. Read the saved differences in percentage points.
#
#  Outputs
#    Figure S5 as a PDF and PNG, the species and group rows and input records.
#    Choose a new output directory for each version.
#
#  Run from the repository root
#    Rscript --vanilla scripts/pipeline/plot_figure_s5.R \
#      outputs/figures/supplement/figure_s5 [PUBLICATION_INPUT_DIR]
# ==============================================================================

source("R/recorded_inputs.R")
source("R/paper_inputs.R")
source("R/paper_figures.R")

# --- 1) Match the Step 12 combined-front comparisons to the mapped species ----

args <- commandArgs(trailingOnly = TRUE)
if (!length(args) %in% 1:2) stop("Supply a new output directory and optional publication inputs.")
outdir <- sub("/+$", "", args[1])
if (!nzchar(outdir) || file.exists(outdir)) stop("Choose a new output directory: ", outdir)

paths <- if (length(args) == 2L) paper_inputs(TRUE, args[2]) else paper_inputs(TRUE)
labels <- read.csv(paths[["labels"]])
species <- read.csv(paths[["pairs"]])
groups <- read.csv(paths[["taxa"]])
species <- species[species$front_definition == "union", ]
groups <- groups[groups$front_definition == "union", ]
mapped <- labels[labels$map_status == "complete", ]
stopifnot(nrow(mapped) == 106, nrow(species) == 106, !anyDuplicated(mapped$scientific_name),
          !anyDuplicated(species$scientific_name), setequal(mapped$scientific_name, species$scientific_name))
mapped <- mapped[match(species$scientific_name, mapped$scientific_name), ]
stopifnot(identical(mapped$taxonomic_group, species$taxonomic_group),
          identical(mapped$range_source, species$range_source),
          identical(mapped$common_name, species$common_name))
species$taxon_label <- mapped$taxon_label
species$range_label <- mapped$range_label

# --- 2) Distinguish a measured zero on both sides from an unpaired range -----

paired <- species$coverage == "both"
has_inside <- species$inside_range_km2 > 0
has_outside <- species$outside_range_km2 > 0
stopifnot(identical(paired, has_inside & has_outside),
          identical(is.na(species$difference_pp), !paired),
          identical(is.na(species$inside_pct), !has_inside),
          identical(is.na(species$outside_pct), !has_outside),
          isTRUE(all.equal(species$difference_pp, species$inside_pct - species$outside_pct)))
ties <- paired & !species$positive_ocean_effort
stopifnot(all(species$difference_pp[ties] == 0), all(is.na(species$inside_to_outside_ratio[ties])))

# Use the saved summaries for the figure. Check their denominators and
# directions before sorting the paired rows within each taxonomic group.
taxa <- c("Sharks and rays", "Seabirds", "Pinnipeds", "Sea turtles", "Cetaceans")
lookup <- unique(species[c("taxonomic_group", "taxon_label")])
stopifnot(nrow(lookup) == 5, setequal(lookup$taxon_label, taxa), nrow(groups) == 6,
          setequal(groups$taxonomic_group, c("All species", lookup$taxonomic_group)))
groups$taxon_label <- lookup$taxon_label[match(groups$taxonomic_group, lookup$taxonomic_group)]
groups$taxon_label[groups$taxonomic_group == "All species"] <- "All species"
groups <- groups[match(c("All species", taxa), groups$taxon_label), ]
for (i in seq_len(nrow(groups))) {
  group <- groups[i, ]
  keep <- group$taxonomic_group == "All species" | species$taxonomic_group == group$taxonomic_group
  difference <- species$difference_pp[keep & paired]
  stopifnot(sum(keep) == group$mapped, length(difference) == group$paired,
            sum(keep & !paired) == group$unpaired, sum(difference < -1e-10) == group$higher_outside,
            sum(abs(difference) <= 1e-10) == group$equal, sum(difference > 1e-10) == group$higher_inside,
            isTRUE(all.equal(median(difference), group$median_difference_pp)))
}
message("PASS  All 106 species, paired differences and six recorded summaries")

species$panel <- ifelse(paired, "B", "C")
index <- order(species$panel, match(species$taxon_label, taxa), species$difference_pp,
               species$scientific_name, method = "radix")
species <- species[index, ]
unpaired <- species[species$panel == "C", ]

# --- 3) Panel A. Compare the direction of the difference across taxa ---------

height <- 220 + 4.5 * max(0, nrow(unpaired) - 3)
span <- 10 * ceiling(max(30, abs(species$difference_pp), na.rm = TRUE) / 10)
ink <- "#232323"
inside <- zone_colours[["inside"]]
outside <- zone_colours[["outside"]]
equal <- "#B7CED7"
band <- "#DCE7EA"
pitch <- 2.7
mm <- function(x) grid::unit(x, "mm")

#' Place text relative to the upper left of the page
#' @param label,x,y Text and its position in millimetres.
#' @param size,face,colour,just Type size, face, colour and justification.
#' @return A text grob.
figure_text <- function(label, x, y, size = 8, face = "plain", colour = ink, just = "left") {
  grid::textGrob(label, mm(x), mm(height - y), just = just,
                 gp = grid::gpar(fontsize = size, fontface = face, col = colour))
}

#' Format the signed differences only after ordering the original values
#' @param x Differences in percentage points.
#' @return Signed labels with two decimal places and an unsigned zero.
difference_label <- function(x) {
  sign <- ifelse(x < 0, "−", ifelse(x > 0, "+", ""))
  ifelse(is.na(x), "—", paste0(sign, sprintf("%.2f", abs(x))))
}

# Each bar spans the paired species in that row. Each species has equal
# weight, regardless of range size. Give the counts alongside the bars.
y <- 9 + 5.3 * (0:5)
bar_left <- 45
scale <- 47 / pmax(1, groups$paired)
outside_end <- bar_left + groups$higher_outside * scale
inside_start <- outside_end + groups$equal * scale
face <- c("bold", rep("plain", 5))
summary_panel <- grid::grobTree(
  figure_text("A", 1, 3.5, 11, "bold"),
  figure_text("Group", 9, 3.5, face = "bold"),
  figure_text(c("Species", "Share of species"), c(35, 68.5), 3.5, face = "bold", just = "centre"),
  figure_text("Higher outside", 106, 3.5, face = "bold", colour = outside, just = "centre"),
  figure_text("Equal", 125, 3.5, face = "bold", just = "centre"),
  figure_text("Higher inside", 143, 3.5, face = "bold", colour = inside, just = "centre"),
  figure_text("Median (pp)", 169, 3.5, face = "bold", just = "centre"),
  figure_text(groups$taxon_label, 1, y, 8.5, face),
  figure_text(groups$paired, 35, y, 8.5, face, just = "centre"),
  grid::rectGrob(mm(bar_left), mm(height - y), mm(groups$higher_outside * scale), mm(3.4),
                 just = "left", gp = grid::gpar(fill = outside, col = NA)),
  grid::rectGrob(mm(outside_end), mm(height - y), mm(groups$equal * scale), mm(3.4),
                 just = "left", gp = grid::gpar(fill = equal, col = NA)),
  grid::rectGrob(mm(inside_start), mm(height - y), mm(groups$higher_inside * scale), mm(3.4),
                 just = "left", gp = grid::gpar(fill = inside, col = NA)),
  figure_text(groups$higher_outside, 106, y, 8.5, face, outside, "centre"),
  figure_text(groups$equal, 125, y, 8.5, face, just = "centre"),
  figure_text(groups$higher_inside, 143, y, 8.5, face, inside, "centre"),
  figure_text(difference_label(groups$median_difference_pp), 169, y, 8.5, face, just = "centre")
)

# --- 4) Panel B. Show each paired species on the same signed scale -----------

#' Draw one group in order of increasing inside minus outside difference
#' @param group Display name from the publication labels.
#' @param left,top Left edge and heading position in millimetres.
#' @return Species names, signed differences and the corresponding points.
species_group <- function(group, left, top) {
  x <- species[species$panel == "B" & species$taxon_label == group, ]
  if (!nrow(x)) return(figure_text(paste(group, "(no pairs)"), left, top, 8.5))
  y <- top + 4.6 + pitch * (seq_len(nrow(x)) - 1)
  difference <- x$difference_pp
  origin <- left + 57
  point <- origin + 15 * difference / span
  ticks <- origin + 0.5 * c(-30, -15, 0, 15, 30)
  stopifnot(all(point >= left + 40 & point <= left + 75))
  colour <- ifelse(difference > 0, inside, outside)
  tied <- abs(difference) <= 1e-10
  grid::grobTree(
    grid::rectGrob(mm(left), mm(height - top), mm(87), mm(5), just = "left",
                   gp = grid::gpar(fill = band, col = NA)),
    figure_text(group, left + 0.6, top, 8.5, "bold"),
    figure_text(c(paste0("−", span), paste0("−", span / 2), "0", paste0("+", span / 2), paste0("+", span)), ticks, top, 7.5, just = "centre"),
    figure_text("pp", left + 83, top, 8, "bold", just = "centre"),
    grid::rectGrob(mm(left), mm(height - y), mm(87), mm(pitch), just = "left",
                   gp = grid::gpar(fill = rep(c("white", "#F3F6F7"), length.out = nrow(x)), col = NA)),
    grid::segmentsGrob(mm(ticks), mm(height - min(y) + pitch / 2),
                       mm(ticks), mm(height - max(y) - pitch / 2),
                       gp = grid::gpar(col = c("#DCE2E5", "#DCE2E5", "grey45", "#DCE2E5", "#DCE2E5"),
                                       lwd = 0.7)),
    figure_text(x$scientific_name, left + 0.6, y, 7.25, "italic"),
    grid::segmentsGrob(mm(origin), mm(height - y), mm(point), mm(height - y),
                       gp = grid::gpar(col = colour, lwd = 1.25)),
    grid::pointsGrob(mm(point), mm(height - y), pch = ifelse(tied, 22, 21), size = mm(2.1),
                     gp = grid::gpar(col = colour, lwd = 0.9,
                                     fill = ifelse(tied, equal, ifelse(difference > 0, inside, "white")))),
    figure_text(difference_label(difference), left + 86, y, 7.25, colour = colour, just = "right")
  )
}

# Keep the two largest groups at the top of the columns. Place the
# remaining paired species below the seabirds and repeat the scale.
paired_panel <- grid::grobTree(
  figure_text("B", 1, 42, 11, "bold"),
  figure_text("Inside − outside (pp)", 9, 42, 8.5),
  grid::pointsGrob(mm(c(95, 129, 146)), mm(rep(height - 42, 3)), pch = c(21, 22, 21), size = mm(2.6),
                   gp = grid::gpar(col = c(outside, outside, inside), fill = c("white", equal, inside))),
  figure_text(c("Higher outside", "Equal", "Higher inside"), c(98, 132, 149), 42, 8.5),
  species_group(taxa[1], 1, 48.5)
)
top <- 48.5
for (group in taxa[-1]) {
  paired_panel <- grid::addGrob(paired_panel, species_group(group, 92, top))
  top <- top + 7.8 + pitch * groups$paired[groups$taxon_label == group]
}

# --- 5) Show available percentages for ranges missing one or both zones -----

rows <- 201 + 4.5 * seq_len(nrow(unpaired))
percent <- function(x) ifelse(is.na(x), "—", sprintf("%.2f%%", x))
unpaired_panel <- if (!nrow(unpaired)) grid::nullGrob() else grid::grobTree(
  figure_text("C", 1, 195, 11, "bold"),
  figure_text("Unpaired ranges", 9, 195, 8.5, "bold"),
  grid::rectGrob(mm(1), mm(height - 201), mm(87), mm(5), just = "left",
                 gp = grid::gpar(fill = band, col = NA)),
  figure_text("Species", 1.6, 201, 8.5, "bold"),
  figure_text(c("Inside", "Outside"), c(66, 87), 201, 8, "bold", just = "right"),
  figure_text(unpaired$scientific_name, 1.6, rows, 8, "italic"),
  figure_text(percent(unpaired$inside_pct), 66, rows, 8, just = "right"),
  figure_text(percent(unpaired$outside_pct), 87, rows, 8, just = "right")
)
figure <- grid::grobTree(summary_panel, paired_panel, unpaired_panel)
save_paper_figure(figure, outdir, "figure_s5", height = height)

# --- 6) Save both source tables in display order and record the inputs --------

write.csv(species, file.path(outdir, "figure_s5_data.csv"), row.names = FALSE, na = "")
write.csv(groups, file.path(outdir, "group_summary.csv"), row.names = FALSE)
files <- c(paths[c("labels", "pairs", "taxa")], "scripts/pipeline/plot_figure_s5.R",
           "R/recorded_inputs.R", "R/paper_inputs.R", "R/paper_figures.R")
hashes <- vapply(files, digest::digest, character(1), algo = "sha256", file = TRUE,
                 serialize = FALSE, USE.NAMES = FALSE)
files[1] <- basename(files[1])
write.csv(data.frame(path = unname(files), sha256 = hashes),
          file.path(outdir, "input_files.csv"), row.names = FALSE)
writeLines(c(
  paste0("Step 12: ", run_id, ", union of persistent thermal and velocity fronts."),
  "Exposure: positive recorded hours for assigned gears in 2016–2025.",
  "Denominator: each species' mapped ocean range in the corresponding zone.",
  "A: direction counts and median paired differences. Each paired species counts once.",
  paste("B: inside minus outside in percentage points for", sum(paired), "paired species."),
  paste("C: available percentages for", nrow(unpaired), "unpaired species. Dashes indicate no range."),
  "Order: taxonomic group, signed difference, scientific name.",
  paste("Export: 180 x", height, "mm, Cairo PDF and 300 dpi PNG."),
  "", trimws(capture.output(sessionInfo()), which = "right")
), file.path(outdir, "settings.txt"))
message("Wrote Figure S5 and its supporting tables to ", outdir)
