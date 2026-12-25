#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Figure S4. Sensitivity of the high-exposure ratio
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Compare the inside to outside ratio after omitting individual species,
#    taxonomic groups and latitude bands. Show each group alone as well.
#
#  Inputs
#    Verified Step 11 species comparisons and Step 13 regional omissions.
#    Read the saved thresholds, percentages and ratios for combined fronts.
#
#  Outputs
#    Figure S4 as a PDF and PNG, the plotted rows and the input records.
#    Choose a new output directory for each version.
#
#  Run from the repository root
#    Rscript --vanilla scripts/pipeline/plot_figure_s4.R outputs/figures/supplement/figure_s4
# ==============================================================================

source("R/recorded_inputs.R")
source("R/paper_inputs.R")
source("R/paper_figures.R")

# --- 1) Select the global comparisons for the union of persistent fronts ------

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Supply a new output directory.")
outdir <- sub("/+$", "", args[1])
if (!nzchar(outdir) || file.exists(outdir)) stop("Choose a new output directory: ", outdir)

paths <- paper_inputs()[c("full", "omissions", "groups", "regional_omissions")]

#' Read the two threshold rules for each Step 11 comparison
#' @param path Recorded species sensitivity table.
#' @return Global combined-front rows in source order.
global_comparisons <- function(path) {
  x <- read.csv(path)
  x[x$front_definition == "union" & x$latitude_band == "global", ]
}

full <- global_comparisons(paths[["full"]])
single <- global_comparisons(paths[["omissions"]])
groups <- global_comparisons(paths[["groups"]])
regions <- read.csv(paths[["regional_omissions"]])
regions <- regions[regions$front_definition == "union", ]

rules <- c("fixed", "cohort")
reference <- full$high_exposure_inside_to_outside_ratio[full$threshold_rule == "fixed"]
cutoff <- unique(full$minimum_high_exposure_species)
stopifnot(identical(cutoff, high_minimum(full)), identical(full$threshold_rule, rules),
          all(full$n_species == 106), all(full$high_exposure_inside_to_outside_ratio == reference),
          nrow(single) == 212, all(single$n_species == 105),
          all(table(single$member, single$threshold_rule) == 1),
          nrow(groups) == 28, all(table(groups$member, groups$threshold_rule, groups$comparison) == 1),
          nrow(regions) == 6, all(abs(regions$global_ratio - reference) < 1e-8),
          all(regions$minimum_high_exposure_species == cutoff))

# All species with zero recorded effort retain their places in
# both series. Removing any one of them leaves the full ratio unchanged.
zero <- single[!single$positive_effort, ]
stopifnot(nrow(zero) == 2 * length(unique(zero$member)),
          all(abs(zero$high_exposure_inside_to_outside_ratio - reference) < 1e-8))
for (x in list(single, groups)) {
  fixed <- x$threshold_rule == "fixed"
  stopifnot(all(x$minimum_high_exposure_species[fixed] == cutoff),
            isTRUE(all.equal(x$minimum_high_exposure_species[!fixed], floor(x$cohort_q75[!fixed]) + 1)))
}

# --- 2) Match the range sources to the corresponding taxonomic selections -----

# BirdLife covers the 40 seabirds. Omitting them retains the 66 AquaX
# maps. Check the complementary rows before displaying each set once.
taxa <- c("Sharks & Rays" = "Sharks and rays", Seabirds = "Seabirds", Pinnipeds = "Pinnipeds",
          "Sea Turtles" = "Sea turtles", Cetacean = "Cetaceans")
source_rows <- groups[groups$grouping == "range_source", ]
groups <- groups[groups$grouping == "taxonomic_group", ]
birds <- groups[groups$member == "Seabirds", ]
other <- ifelse(source_rows$comparison == "omit_group", "group_only", "omit_group")
selection <- ifelse(source_rows$member == "AquaX", other, source_rows$comparison)
index <- match(paste(selection, source_rows$threshold_rule),
               paste(birds$comparison, birds$threshold_rule))
measures <- c("n_species", "maximum_exposed_species", "minimum_high_exposure_species",
              "inside_ocean_area_high_exposure_pct", "outside_ocean_area_high_exposure_pct",
              "high_exposure_inside_to_outside_ratio")
stopifnot(setequal(groups$member, names(taxa)), !anyNA(index),
          all((single$taxonomic_group == "Seabirds") == (single$range_source == "BirdLife")),
          isTRUE(all.equal(source_rows[measures], birds[index, measures], check.attributes = FALSE)),
          all(is.na(groups$high_exposure_inside_to_outside_ratio) ==
                (is.na(groups$outside_ocean_area_high_exposure_pct) | groups$outside_ocean_area_high_exposure_pct == 0)))
message("PASS  Both threshold rules, zero-effort species and equivalent range-source selections")

# --- 3) Retain the original values and order the rows for each panel ----------

# Rank the omissions independently under each rule. Scientific names
# break ties for display. The two points at a rank can refer to different species.
single <- single[order(match(single$threshold_rule, rules),
                       single$high_exposure_inside_to_outside_ratio, single$member), ]
single$rank <- rep(1:106, 2)

# Hold the Figure 1 threshold fixed when omitting a group. For each
# group alone, use its own upper quartile. Table S3 retains both rules.
omitted <- groups[groups$comparison == "omit_group" & groups$threshold_rule == "fixed", ]
alone <- groups[groups$comparison == "group_only" & groups$threshold_rule == "cohort", ]
omitted <- omitted[match(names(taxa), omitted$member), ]
alone <- alone[match(names(taxa), alone$member), ]
stopifnot(identical(omitted$member, names(taxa)), identical(alone$member, names(taxa)),
          all(omitted$n_species + alone$n_species == full$n_species[1]))
bands <- c("tropics_north", "tropics_south", "temperate_north",
           "temperate_south", "polar_north", "polar_south")
stopifnot(setequal(regions$omitted_region, bands))
regions <- regions[match(bands, regions$omitted_region), ]

# Keep the two full-cohort records with the ranked points, group
# comparisons and six regional omissions. Step 13 uses only the fixed rule.
fields <- c("comparison", "grouping", "member", "threshold_rule", "front_definition", measures)
values <- rbind(
  data.frame(panel = "Reference", rank = NA_integer_, full[fields]),
  data.frame(panel = "A", rank = single$rank, single[fields]),
  data.frame(panel = "B", rank = NA_integer_, omitted[fields]),
  data.frame(panel = "C", rank = NA_integer_, alone[fields]),
  data.frame(panel = "D", rank = NA_integer_, comparison = "omit_region",
             grouping = "latitude_band", member = regions$omitted_region, threshold_rule = "fixed",
             front_definition = regions$front_definition, n_species = full$n_species[1],
             maximum_exposed_species = NA_integer_, regions[measures[3:6]])
)

# --- 4) Panel A. Rank each set of 106 single-species omissions ----------------

height <- 202
ink <- "#232323"
fixed_colour <- "#096477"
cohort_colour <- "#734395"
guide <- "#D5DDE0"
mm <- function(x) grid::unit(x, "mm")

#' Place text relative to the upper left of the page
#' @param label,x,y Text and its position in millimetres.
#' @param size,face,colour,just Type size, face, colour and justification.
#' @return A text grob.
figure_text <- function(label, x, y, size = 8, face = "plain", colour = ink, just = "left") {
  grid::textGrob(label, mm(x), mm(height - y), just = just,
                 gp = grid::gpar(fontsize = size, fontface = face, col = colour))
}

#' Draw single-species omissions in rank order
#' @param rule Fixed or cohort threshold.
#' @param left Left margin in millimetres.
#' @param colour Point and heading colour.
#' @return Ranked omission plot with its observed sensitivity range.
omission_plot <- function(rule, left, colour) {
  x <- single[single$threshold_rule == rule, ]
  x <- x[is.finite(x$high_exposure_inside_to_outside_ratio), ]
  limits <- range(x$high_exposure_inside_to_outside_ratio)
  minimum <- sort(unique(x$minimum_high_exposure_species))
  title <- if (rule == "fixed") {
    paste0("Fixed ≥", minimum, " species")
  } else {
    paste("Cohort minimum", paste(minimum, collapse = " or "))
  }
  # Identify the two omissions at the ends of each range. Offset only
  # the labels and draw the leaders behind the original points.
  bounds <- range(c(reference, single$high_exposure_inside_to_outside_ratio), finite = TRUE)
  padding <- max(0.04, diff(bounds) * 0.3)
  axis <- bounds + c(-1, 1) * padding
  ticks <- pretty(bounds, 3)
  ticks <- ticks[ticks >= axis[1] & ticks <= axis[2]]
  label_y <- bounds + c(-1, 1) * padding * 0.55
  label_x <- if (rule == "fixed") c(10, 82) else c(24, 97)
  ends <- c(1, nrow(x))
  plot <- ggplot2::ggplot(x, ggplot2::aes(rank, high_exposure_inside_to_outside_ratio)) +
    ggplot2::geom_hline(yintercept = ticks, colour = guide, linewidth = 0.25) +
    ggplot2::geom_hline(yintercept = reference, colour = "grey35",
                        linewidth = 0.35, linetype = "dashed") +
    ggplot2::annotate("segment", x = ends, y = limits, xend = label_x, yend = label_y,
                      colour = "grey40", linewidth = 0.3) +
    ggplot2::annotate("text", x = label_x + c(1, -1), y = label_y, label = x$member[ends],
                      hjust = c(0, 1), fontface = "italic", size = 2.8, colour = ink) +
    ggplot2::geom_point(colour = colour, size = 1.25, stroke = 0, shape = 16) +
    ggplot2::scale_x_continuous(breaks = c(1, 25, 50, 75, 106), limits = c(-1, 108),
                                expand = c(0, 0)) +
    ggplot2::scale_y_continuous(breaks = ticks, limits = axis,
                                expand = c(0, 0)) +
    ggplot2::labs(x = "Rank of omitted species", y = "Inside / outside ratio") +
    paper_theme() +
    ggplot2::theme(plot.margin = ggplot2::margin(0, 4, 1, 3))
  grid::grobTree(
    figure_text(title, left + 47, 4, 9, "bold", colour, "centre"),
    grid::grobTree(ggplot2::ggplotGrob(plot),
                   vp = grid::viewport(x = mm(left), y = mm(height - 52),
                                       width = mm(88), height = mm(45),
                                       just = c("left", "bottom")))
  )
}

# --- 5) Panels B and C. Compare groups on a common logarithmic ratio axis -----

#' Draw the ratio axis and mark the full comparison on each set of rows
#' @param x Numeric ratios in display order.
#' @param y Row centres from the top of the page in millimetres.
#' @param left,right Boundaries of the ratio axis in millimetres.
#' @param regional Use the narrower linear scale for the latitude omissions.
#' @param colour Colour of the observed ratios.
#' @return The points, tick labels and reference lines.
group_ratios <- c(omitted$high_exposure_inside_to_outside_ratio, alone$high_exposure_inside_to_outside_ratio)
ratio_axis <- function(x, y, left, right, regional, colour) {
  observed <- c(reference, if (regional) x else group_ratios)
  observed <- observed[is.finite(observed)]
  logarithmic <- !regional && all(observed > 0)
  if (logarithmic) {
    powers <- range(c(-1, 2, floor(log2(observed)), ceiling(log2(observed))))
    ticks <- 2^seq(powers[1], powers[2], by = max(1, ceiling(diff(powers) / 6)))
    limits <- powers + c(-0.15, 0.15)
  } else {
    ticks <- pretty(range(c(1, observed)), 5)
    limits <- range(ticks) + c(-0.05, 0.05) * diff(range(ticks))
  }
  position <- function(value) {
    if (logarithmic) value <- log2(value)
    left + (value - limits[1]) / diff(limits) * (right - left)
  }
  keep <- is.finite(x)
  stopifnot(all(position(x[keep]) >= left), all(position(x[keep]) <= right))
  top <- mm(height - min(y) + 3)
  bottom <- mm(height - max(y) - 3)
  grid::grobTree(
    grid::segmentsGrob(mm(left), mm(height - y), mm(right), mm(height - y),
                       gp = grid::gpar(col = guide, lwd = 0.7)),
    grid::segmentsGrob(mm(position(ticks)), top, mm(position(ticks)), bottom,
                       gp = grid::gpar(col = ifelse(ticks == 1, "grey45", guide), lwd = 0.8)),
    grid::segmentsGrob(mm(position(reference)), top, mm(position(reference)), bottom,
                       gp = grid::gpar(col = "grey35", lty = "dashed", lwd = 1)),
    if (any(keep)) grid::circleGrob(mm(position(x[keep])), mm(height - y[keep]), r = mm(1.28),
                     gp = grid::gpar(col = "white", fill = colour, lwd = 0.65)),
    figure_text(as.character(ticks), position(ticks), max(y) + 6, just = "centre")
  )
}

#' Show one threshold rule per panel and align the five groups
#' @param x Omitted groups at the fixed threshold or individual groups at their own thresholds.
#' @param letter,top Panel letter and distance from the top in millimetres.
#' @return A ratio plot with the minimum counts shown separately for panel C.
group_panel <- function(x, letter, top) {
  fixed <- all(x$threshold_rule == "fixed")
  colour <- if (fixed) fixed_colour else cohort_colour
  rule <- if (fixed) paste0("Fixed ≥", cutoff, " species") else "Group-specific minimum"
  y <- top + 7 + 6 * (seq_len(nrow(x)) - 1)
  ratio <- x$high_exposure_inside_to_outside_ratio
  grid::grobTree(
    figure_text(letter, 2, top, 11, "bold"),
    figure_text(if (fixed) "Omitted group" else "Group alone", 9, top, face = "bold"),
    figure_text(rule, 89, top, face = "bold", colour = colour, just = "centre"),
    figure_text("Ratio", 173, top, face = "bold", just = "centre"),
    figure_text(taxa[x$member], 3, y, 8.5),
    ratio_axis(ratio, y, 37, 141, FALSE, colour),
    if (!fixed) grid::grobTree(
      figure_text("Threshold", 154, top, face = "bold", just = "centre"),
      figure_text(ifelse(is.na(x$minimum_high_exposure_species), "—", paste0("≥", x$minimum_high_exposure_species)), 154, y, 8.5, just = "centre")
    ),
    figure_text(ifelse(is.na(ratio), "—", sprintf("%.2f", ratio)), 173, y, 8.5, just = "centre")
  )
}

# --- 6) Panel D. Retain the fixed threshold in the five remaining bands ------

# The Step 13 denominators change with each omission. Keep both area
# percentages alongside their ratio, including the two polar omissions.
y <- 158 + 6 * (0:5)
regional <- grid::grobTree(
  figure_text("D", 2, 151, 11, "bold"),
  figure_text("Omitted band", 9, 151, face = "bold"),
  figure_text(paste0("Fixed ≥", cutoff, " species"), 77, 151, face = "bold", colour = fixed_colour, just = "centre"),
  figure_text(c("Inside (%)", "Outside (%)", "Ratio"), c(130, 153, 173), 151,
              face = "bold", just = "centre"),
  figure_text(band_labels[bands], 3, y, 8.5),
  ratio_axis(regions$high_exposure_inside_to_outside_ratio, y, 37, 117, TRUE, fixed_colour),
  figure_text(sprintf("%.2f", regions$inside_ocean_area_high_exposure_pct), 130, y, 8.5, just = "centre"),
  figure_text(sprintf("%.2f", regions$outside_ocean_area_high_exposure_pct), 153, y, 8.5, just = "centre"),
  figure_text(ifelse(is.na(regions$high_exposure_inside_to_outside_ratio), "—",
                     sprintf("%.2f", regions$high_exposure_inside_to_outside_ratio)), 173, y, 8.5, just = "centre")
)

grDevices::pdf(NULL)
figure <- grid::grobTree(
  figure_text("A", 2, 4, 11, "bold"),
  omission_plot("fixed", 1, fixed_colour), omission_plot("cohort", 92, cohort_colour),
  group_panel(omitted, "B", 59),
  group_panel(alone, "C", 105),
  regional
)
invisible(grDevices::dev.off())
save_paper_figure(figure, outdir, "figure_s4", height = height)

# --- 7) Keep the original ratios, percentages and input records ---------------

write.csv(values, file.path(outdir, "figure_s4_data.csv"), row.names = FALSE, na = "")
files <- c(paths, "scripts/pipeline/plot_figure_s4.R", "R/recorded_inputs.R",
           "R/paper_inputs.R", "R/paper_figures.R")
hashes <- vapply(files, digest::digest, character(1), algo = "sha256", file = TRUE,
                 serialize = FALSE, USE.NAMES = FALSE)
write.csv(data.frame(path = unname(files), sha256 = hashes),
          file.path(outdir, "input_files.csv"), row.names = FALSE)
writeLines(c(
  paste0("Reference run: ", run_id, ". Combined persistent fronts."),
  "Ratio: percentage of ocean area with high exposure inside divided by that outside.",
  "A: 106 omissions ranked independently for each rule. Ranges describe sensitivity.",
  "B: omit one taxonomic group at the fixed threshold. Shared ratio axis.",
  "C: each group alone at its own upper quartile. Shared ratio axis.",
  "Seabirds use BirdLife International (IUCN Red List). All other groups use AquaX.",
  "D: six omitted latitude bands, fixed threshold only. Linear ratio axis.",
  paste("Fixed minimum:", cutoff, "species. Cohort: first count above the positive-cell 75th percentile."),
  "Blank ratios indicate a missing cutoff or zero qualifying area outside. Step 13 provides no maximum.",
  paste("Export: 180 x", height, "mm, Cairo PDF and 300 dpi PNG."),
  "", trimws(capture.output(sessionInfo()), which = "right")
), file.path(outdir, "settings.txt"))
message("Wrote Figure S4 and its supporting tables to ", outdir)
