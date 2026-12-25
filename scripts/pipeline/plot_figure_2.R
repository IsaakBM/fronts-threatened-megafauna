#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Figure 2. Exposure across persistent fronts
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Compare the full distribution of exposed species counts inside and
#    outside fronts. Use the Figure 1 upper class for panels B and C.
#
#  Inputs
#    Verified Step 10 thresholds, regional comparisons and Step 07 areas.
#    Read the recorded percentages and ratios directly from the tables.
#
#  Outputs
#    Figure 2 as a PDF and PNG, the plotted values and their input records.
#    Choose a new output directory for each version.
#
#  Run from the repository root
#    Rscript --vanilla scripts/pipeline/plot_figure_2.R outputs/figures/main/figure_2
# ==============================================================================

source("R/recorded_inputs.R")
source("R/paper_inputs.R")
source("R/paper_figures.R")

# --- 1) Check the upper class against the original Step 07 percentages --------

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Supply a new output directory.")
outdir <- sub("/+$", "", args[1])
if (!nzchar(outdir) || file.exists(outdir)) stop("Choose a new output directory: ", outdir)

paths <- paper_inputs()[c("thresholds", "regions", "high")]
thresholds <- read.csv(paths[["thresholds"]])
regions <- read.csv(paths[["regions"]])
high <- read.csv(paths[["high"]])
upper <- thresholds[thresholds$figure_1_upper_class, ]
cutoff <- unique(high$minimum_high_exposure_species)
key <- paste(high$front_definition, high$latitude_band)
stopifnot(length(key) == 30, !anyDuplicated(key), identical(cutoff, high_minimum(high)),
          all(upper$minimum_exposed_species == cutoff),
          all(regions$minimum_high_exposure_species == cutoff))

# Each definition has its own outside zone. Match both keys before
# comparing the upper class with the separately accumulated Step 10 areas.
for (x in list(upper, regions)) {
  rows <- match(key, paste(x$front_definition, x$latitude_band))
  stopifnot(nrow(x) == 30, !anyNA(rows))
  fields <- if ("inside_pct" %in% names(x)) {
    c("inside_pct", "outside_pct", "inside_to_outside_ratio")
  } else {
    c("inside_high_exposure_pct", "outside_high_exposure_pct", "high_exposure_ratio")
  }
  reference <- c("inside_ocean_area_high_exposure_pct", "outside_ocean_area_high_exposure_pct",
                 "high_exposure_inside_to_outside_ratio")
  for (i in seq_along(fields)) {
    stopifnot(isTRUE(all.equal(x[[fields[i]]][rows], high[[reference[i]]], tolerance = 1e-7)))
  }
}

# --- 2) Select the plotted rows and retain the unrounded source values --------

global <- thresholds[thresholds$front_definition == "union" & thresholds$latitude_band == "global", ]
global <- global[order(global$minimum_exposed_species), ]
maximum <- max(global$minimum_exposed_species)
stopifnot(identical(global$minimum_exposed_species, seq_len(maximum)))
ticks <- seq_len(maximum)
ticks <- ticks[ticks %% 5 == 0 & abs(ticks - cutoff) > 2 & maximum - ticks > 2]
bands <- c("global", "tropics_north", "tropics_south", "temperate_north",
           "temperate_south", "polar_north", "polar_south")
keys <- paste(regions$front_definition, regions$latitude_band)
latitude <- regions[match(paste("union", bands), keys), ]
fronts <- regions[match(paste(names(front_labels), "global"), keys), ]
stopifnot(identical(is.na(latitude$high_exposure_ratio), latitude$outside_high_exposure_pct == 0))

# The combined global comparison appears in all three panels. Keep
# its Step 10 row for A and its regional summary for B and C.
values <- data.frame(
  panel = "A", front_definition = global$front_definition, latitude_band = global$latitude_band,
  minimum_exposed_species = global$minimum_exposed_species, inside_pct = global$inside_pct,
  outside_pct = global$outside_pct, inside_to_outside_ratio = global$inside_to_outside_ratio
)
selected <- rbind(latitude, fronts)
values <- rbind(values, data.frame(
  panel = rep(c("B", "C"), c(nrow(latitude), nrow(fronts))),
  front_definition = selected$front_definition, latitude_band = selected$latitude_band,
  minimum_exposed_species = selected$minimum_high_exposure_species,
  inside_pct = selected$inside_high_exposure_pct, outside_pct = selected$outside_high_exposure_pct,
  inside_to_outside_ratio = selected$high_exposure_ratio
))

# --- 3) Panel A. Follow the cumulative distribution across all counts ------

# Give each recorded minimum the same symbols. Pair the two percentages
# at each count, as in panels B and C. The dotted line links the curves
# to the first count in Figure 1's highest class. Draw the open circles
# first so both symbols remain visible where the two curves meet.
curve <- data.frame(
  count = rep(global$minimum_exposed_species, 2),
  zone = rep(c("outside", "inside"), each = nrow(global)),
  pct = c(global$outside_pct, global$inside_pct)
)
ink <- "#232323"
guide <- "#DEDEDE"
a <- ggplot2::ggplot(curve, ggplot2::aes(count, pct, colour = zone, linetype = zone)) +
  ggplot2::geom_hline(yintercept = seq(10, 60, 10), colour = guide, linewidth = 0.25) +
  ggplot2::geom_vline(xintercept = cutoff, colour = "grey60", linewidth = 0.3,
                      linetype = "dotted") +
  ggplot2::geom_segment(data = global, inherit.aes = FALSE,
                        ggplot2::aes(x = minimum_exposed_species, xend = minimum_exposed_species,
                                     y = outside_pct, yend = inside_pct),
                        colour = "grey80", linewidth = 0.35) +
  ggplot2::geom_line(linewidth = 0.6, lineend = "round") +
  ggplot2::geom_point(ggplot2::aes(shape = zone, size = zone), stroke = 0.55, fill = "white") +
  ggplot2::scale_size_manual(values = c(inside = 1.15, outside = 1.95), labels = zone_labels) +
  ggplot2::scale_colour_manual(values = zone_colours, labels = zone_labels) +
  ggplot2::scale_linetype_manual(values = zone_lines, labels = zone_labels) +
  ggplot2::scale_shape_manual(values = c(inside = zone_shapes[["inside"]], outside = 21),
                              labels = zone_labels) +
  ggplot2::scale_x_continuous(breaks = sort(unique(c(1, ticks, cutoff, maximum))),
                              expand = ggplot2::expansion(add = 0.5)) +
  ggplot2::scale_y_continuous(breaks = seq(0, 60, 10), limits = c(0, 60),
                              expand = ggplot2::expansion(mult = c(0.015, 0.02))) +
  ggplot2::labs(x = "Minimum number of exposed species", y = "Ocean area meeting the minimum (%)") +
  paper_theme() +
  ggplot2::theme(
    legend.position = "inside", legend.position.inside = c(0.97, 0.83),
    legend.justification = c(1, 0.5), legend.direction = "vertical",
    legend.key.width = grid::unit(13, "mm"), legend.text = ggplot2::element_text(size = 9),
    legend.background = ggplot2::element_rect(fill = "white", colour = NA),
    axis.title.x = ggplot2::element_text(margin = ggplot2::margin(t = 6)),
    plot.margin = ggplot2::margin(4, 10, 4, 5)
  )

# --- 4) Panels B and C. Pair the two percentages at the same threshold ---------

#' Draw the high-exposure comparisons with a common percentage scale
#' @param x Selected panel rows in display order.
#' @param labels Latitude or front labels for those rows.
#' @param regional Show the global and six hemispheric rows for panel B.
#' @return A ggplot with the recorded ratios in a separate column.
scale_max <- 15 * ceiling(max(30, selected$inside_high_exposure_pct, selected$outside_high_exposure_pct) / 15)
high_exposure_panel <- function(x, labels, regional) {
  x$row <- if (regional) 7:1 else c(6.5, 4, 1.5)
  x$ratio <- ifelse(is.na(x$inside_to_outside_ratio), "—",
                    sprintf("%.2f×", x$inside_to_outside_ratio))
  ggplot2::ggplot(x, ggplot2::aes(y = row)) +
    ggplot2::annotate("segment", x = seq(0, scale_max, length.out = 4), xend = seq(0, scale_max, length.out = 4),
                      y = 0.35, yend = 7.55, colour = guide, linewidth = 0.25) +
    ggplot2::geom_segment(ggplot2::aes(x = outside_pct, xend = inside_pct, yend = row),
                          colour = "grey62", linewidth = 0.65) +
    ggplot2::geom_point(ggplot2::aes(x = outside_pct), shape = 21, size = 2.6,
                        stroke = 0.8, fill = "white", colour = zone_colours[["outside"]]) +
    ggplot2::geom_point(ggplot2::aes(x = inside_pct), size = 2.3, shape = 21,
                        fill = zone_colours[["inside"]], colour = "white", stroke = 0.45) +
    ggplot2::geom_text(ggplot2::aes(label = ratio), x = 1.2 * scale_max, size = 2.9, colour = ink) +
    ggplot2::annotate("text", x = 1.2 * scale_max, y = 8, label = "Ratio", fontface = "bold",
                      size = 2.9, colour = ink) +
    ggplot2::scale_x_continuous(breaks = seq(0, scale_max, length.out = 4), limits = scale_max * c(-0.05, 1.37),
                                expand = c(0, 0)) +
    ggplot2::scale_y_continuous(breaks = x$row, labels = labels, limits = c(0.35, 8.4),
                                expand = c(0, 0)) +
    ggplot2::labs(x = paste0("Ocean area with ≥", cutoff, " exposed species (%)"), y = NULL) +
    paper_theme() +
    ggplot2::theme(
      axis.line = ggplot2::element_blank(), axis.ticks = ggplot2::element_blank(),
      axis.title.x = ggplot2::element_text(margin = ggplot2::margin(t = 5)),
      axis.text.y = ggplot2::element_text(hjust = 1, margin = ggplot2::margin(r = 5)),
      plot.margin = ggplot2::margin(0, 4, 5, 6)
    )
}

b <- high_exposure_panel(values[values$panel == "B", ], band_labels[bands], TRUE)
c_front <- high_exposure_panel(values[values$panel == "C", ], front_labels, FALSE)

# --- 5) Align the panel letters and export at double-column width -------------

#' Position a plot and its letter on the page
#' @param plot Completed ggplot.
#' @param letter Panel letter.
#' @param left,bottom,width,height Panel bounds in millimetres.
#' @return A grid object containing the letter and plot.
figure_panel <- function(plot, letter, left, bottom, width, height) {
  grid::grobTree(
    grid::grobTree(ggplot2::ggplotGrob(plot),
                   vp = grid::viewport(y = 0, height = grid::unit(height - 4, "mm"),
                                       just = "bottom")),
    grid::textGrob(letter, x = grid::unit(2, "mm"), y = grid::unit(height - 3, "mm"),
                   just = "left", gp = grid::gpar(fontsize = 11, fontface = "bold")),
    vp = grid::viewport(x = left, y = bottom, width = width, height = height,
                        default.units = "mm", just = c("left", "bottom"))
  )
}

# Retain the threshold on both lower axes. The legend describes the
# geographic coverage and front definitions for each comparison.
grDevices::pdf(NULL)
figure <- grid::grobTree(
  figure_panel(a, "A", 0, 69, 180, 98),
  figure_panel(b, "B", 0, 1, 97, 65),
  figure_panel(c_front, "C", 99, 1, 81, 65)
)
invisible(grDevices::dev.off())
save_paper_figure(figure, outdir, "figure_2", height = 168)

# --- 6) Keep the source percentages and input identities with the figure ------

write.csv(values, file.path(outdir, "figure_2_data.csv"), row.names = FALSE, na = "")
files <- c(paths, "scripts/pipeline/plot_figure_2.R", "R/recorded_inputs.R",
           "R/paper_inputs.R", "R/paper_figures.R")
hashes <- vapply(files, digest::digest, character(1), algo = "sha256", file = TRUE,
                 serialize = FALSE, USE.NAMES = FALSE)
write.csv(data.frame(path = unname(files), sha256 = hashes),
          file.path(outdir, "input_files.csv"), row.names = FALSE)
writeLines(c(
  paste0("Reference run: ", run_id, "."),
  "A: paired cumulative percentages at all observed global minima for combined fronts.",
  "B: combined fronts, global ocean and six hemispheric bands.",
  "C: global ocean, combined, velocity and thermal fronts.",
  paste("Figure 1 reference in A and minimum in B and C:", cutoff, "exposed species."),
  "Each denominator includes ocean cells with zero exposed species.",
  "Ratios: inside divided by outside. A blank ratio is undefined.",
  "Display: 180 x 168 mm, Cairo PDF and 300 dpi PNG.",
  "", trimws(capture.output(sessionInfo()), which = "right")
), file.path(outdir, "settings.txt"))
message("Wrote Figure 2 and its supporting tables to ", outdir)
