#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Table S2. Fishing exposure inside and outside fronts
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Report ocean area, any exposure, mean exposed-species richness and
#    high exposure for each front definition and latitude band.
#
#  Inputs
#    Verified Step 07 area, ratio and high-exposure tables and the saved
#    regional comparisons used for Figure 2. No raster inputs are required.
#
#  Outputs
#    Table S2 as a CSV and PDF with the input records. Choose a new
#    output directory for each version.
#
#  Run from the repository root
#    Rscript --vanilla scripts/pipeline/prepare_table_s2.R outputs/tables/supplement/table_s2
# ==============================================================================

source("R/recorded_inputs.R")
source("R/paper_inputs.R")
source("R/paper_figures.R")

# --- 1) Match every source by front definition and latitude band -------------

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Supply a new output directory.")
outdir <- sub("/+$", "", args[1])
if (!nzchar(outdir) || file.exists(outdir)) stop("Choose a new output directory: ", outdir)

paths <- paper_inputs()[c("area", "ratios", "high", "regions")]
area <- read.csv(paths[["area"]])
fronts <- names(front_labels)
bands <- names(band_labels)
expected <- paste(rep(fronts, each = length(bands)), bands)

#' Align the pooled and hemispheric rows before comparing the tables
#' @param x One row per front and latitude band.
#' @param front,band Column names for the two keys in this table.
#' @return The complete set of comparisons in publication order.
order_comparisons <- function(x, front = "front_definition", band = "latitude_band") {
  key <- paste(x[[front]], x[[band]])
  if (anyDuplicated(key) || !setequal(key, expected)) stop("Check front and latitude keys.")
  x[match(expected, key), ]
}

stopifnot(nrow(area) == 60, setequal(area$zone, c("inside", "outside")))
inside <- order_comparisons(area[area$zone == "inside", ], "front", "band")
outside <- order_comparisons(area[area$zone == "outside", ], "front", "band")
ratios <- order_comparisons(read.csv(paths[["ratios"]]))
high <- order_comparisons(read.csv(paths[["high"]]))
regions <- order_comparisons(read.csv(paths[["regions"]]))

# --- 2) Check both sets of ocean areas and the recorded exposure measures -----

# Step 07 accumulated the high-exposure denominators separately. Keep
# the original values for both sets of areas, including small differences
# in the last decimal places. They agree to the nearest square kilometre.
for (zone in c("inside", "outside")) {
  x <- if (zone == "inside") inside else outside
  denominator <- high[[paste0(zone, "_ocean_area_km2")]]
  stopifnot(all(x$area_km2 > 0), identical(x$area_km2, ratios[[paste0(zone, "_ocean_area_km2")]]),
            all(abs(x$area_km2 - denominator) < 0.001), all(round(x$area_km2) == round(denominator)),
            all(high[[paste0(zone, "_high_exposure_area_km2")]] <= x$exposed_area_km2),
            identical(regions[[paste0(zone, "_any_exposure_pct")]],
                      ratios[[paste0(zone, "_exposed_ocean_area_pct")]]),
            identical(regions[[paste0(zone, "_mean_exposed_species")]],
                      x$area_weighted_mean_exposed_species),
            identical(regions[[paste0(zone, "_high_exposure_pct")]],
                      high[[paste0(zone, "_ocean_area_high_exposure_pct")]]))
}

# Keep a measured zero on each side in the polar bands. The ratio
# and the share of high-exposure area inside fronts are undefined.
polar <- startsWith(regions$latitude_band, "polar")
stopifnot(all(high$upper_quartile_cutoff == 23), all(high$minimum_high_exposure_species == 24),
          identical(regions$minimum_high_exposure_species, high$minimum_high_exposure_species),
          identical(regions$any_exposure_ratio, ratios$exposed_ocean_area_inside_to_outside_ratio),
          identical(regions$mean_exposed_species_ratio, ratios$mean_exposed_species_inside_to_outside_ratio),
          identical(regions$high_exposure_ratio, high$high_exposure_inside_to_outside_ratio),
          all(regions$inside_high_exposure_pct[polar] == 0),
          all(regions$outside_high_exposure_pct[polar] == 0),
          identical(is.na(regions$high_exposure_ratio), polar),
          identical(is.na(regions$share_of_high_exposure_area_inside_fronts_pct), polar))
message("PASS  All 30 comparisons, both ocean-area records and nine undefined polar ratios")

# --- 3) Keep the original numerators, denominators and contrasts together ----

# The ocean-area ratio compares the sizes of the zones. Divide the two
# recorded areas only for this column. Copy the three exposure ratios
# directly from the saved comparisons before any display rounding.
values <- data.frame(
  front_definition = regions$front_definition, latitude_band = regions$latitude_band,
  inside_ocean_area_km2 = inside$area_km2, outside_ocean_area_km2 = outside$area_km2,
  ocean_area_ratio = inside$area_km2 / outside$area_km2,
  inside_any_exposure_area_km2 = inside$exposed_area_km2,
  outside_any_exposure_area_km2 = outside$exposed_area_km2,
  inside_any_exposure_pct = regions$inside_any_exposure_pct,
  outside_any_exposure_pct = regions$outside_any_exposure_pct,
  any_exposure_ratio = regions$any_exposure_ratio,
  any_exposure_relative_difference_pct = ratios$exposed_ocean_area_relative_difference_pct,
  inside_species_area_index = inside$species_area_index,
  outside_species_area_index = outside$species_area_index,
  inside_mean_exposed_species = regions$inside_mean_exposed_species,
  outside_mean_exposed_species = regions$outside_mean_exposed_species,
  mean_exposed_species_ratio = regions$mean_exposed_species_ratio,
  mean_exposed_species_relative_difference_pct = ratios$mean_exposed_species_relative_difference_pct,
  upper_quartile_cutoff = high$upper_quartile_cutoff,
  minimum_high_exposure_species = regions$minimum_high_exposure_species,
  inside_high_exposure_denominator_km2 = high$inside_ocean_area_km2,
  outside_high_exposure_denominator_km2 = high$outside_ocean_area_km2,
  inside_high_exposure_area_km2 = high$inside_high_exposure_area_km2,
  outside_high_exposure_area_km2 = high$outside_high_exposure_area_km2,
  inside_high_exposure_pct = regions$inside_high_exposure_pct,
  outside_high_exposure_pct = regions$outside_high_exposure_pct,
  high_exposure_ratio = regions$high_exposure_ratio,
  high_exposure_difference_pp = regions$high_exposure_difference_pp,
  high_exposure_relative_difference_pct = regions$high_exposure_relative_difference_pct,
  share_of_ocean_area_inside_fronts_pct = regions$share_of_ocean_area_inside_fronts_pct,
  share_of_high_exposure_area_inside_fronts_pct = regions$share_of_high_exposure_area_inside_fronts_pct
)

# --- 4) Print percentages and mean richness separately from absolute areas ----

ink <- "#232323"
mark <- "#096477"
band <- "#DCE7EA"
mm <- function(x) grid::unit(x, "mm")

#' Place a label relative to the upper left of a landscape A4 page
#' @param label,x,y Text and its position in millimetres.
#' @param size,face,colour,just Type size, face, colour and justification.
#' @return Draw the label on the current page.
table_text <- function(label, x, y, size = 8.5, face = "plain", colour = ink, just = "left") {
  grid::grid.text(label, mm(x), mm(210 - y), just = just,
                  gp = grid::gpar(fontsize = size, fontface = face, col = colour))
}

#' Print the three sets of columns and their common latitude rows
#' @param areas Show absolute areas on the second page.
#' @return Draw one page with a block for each front definition.
comparison_page <- function(areas = FALSE) {
  grid::grid.newpage()
  grid::pushViewport(grid::viewport(gp = grid::gpar(fontfamily = "sans")))
  on.exit(grid::popViewport())

  # The area ratio belongs only to total ocean area. On the first page,
  # compare the percentages within zones or the two area-weighted means.
  if (areas) {
    page <- "Ocean areas     2 / 2"
    subtitle <- paste("Areas are rounded to the nearest square kilometre.",
                      "The ratio compares total ocean area inside fronts with total ocean area outside.")
    headings <- c("Total ocean area (km²)", "Any exposure (≥1 species, km²)", "High exposure (≥24 species, km²)")
    columns <- c("inside_ocean_area_km2", "outside_ocean_area_km2", "ocean_area_ratio",
                 "inside_any_exposure_area_km2", "outside_any_exposure_area_km2",
                 "inside_high_exposure_area_km2", "outside_high_exposure_area_km2")
    labels <- c("Inside", "Outside", "Ratio", rep(c("Inside", "Outside"), 2))
    right <- c(72, 100, 122, 161, 202, 241, 282)
  } else {
    page <- "Exposure and richness     1 / 2"
    subtitle <- paste("Each percentage and area-weighted mean uses all ocean area in its zone,",
                      "including cells with zero exposed species. Ratios divide the inside value by the outside value.")
    headings <- c("Any exposure (≥1 species)", "Mean number of exposed species", "High exposure (≥24 species)")
    columns <- c("inside_any_exposure_pct", "outside_any_exposure_pct", "any_exposure_ratio",
                 "inside_mean_exposed_species", "outside_mean_exposed_species", "mean_exposed_species_ratio",
                 "inside_high_exposure_pct", "outside_high_exposure_pct", "high_exposure_ratio")
    pct <- c("Inside (%)", "Outside (%)", "Ratio")
    labels <- c(pct, "Inside", "Outside", "Ratio", pct)
    right <- c(71, 99, 122, 151, 179, 202, 231, 259, 282)
  }

  table_text("Table S2.", 10, 10, 13, "bold", mark)
  table_text("Fishing exposure inside and outside persistent fronts", 33, 10, 13, "bold")
  table_text(page, 287, 10, 9, "bold", mark, "right")
  table_text(subtitle, 10, 16, 8.5)
  grid::grid.lines(mm(c(10, 287)), mm(c(191, 191)), gp = grid::gpar(col = mark, lwd = 1.2))
  table_text(headings, c(87, 167, 247), 23, 9, "bold", mark, "centre")
  grid::grid.segments(mm(c(49, 129, 209)), mm(184), mm(c(125, 205, 285)), mm(184),
                      gp = grid::gpar(col = "#B2C6CC", lwd = 0.8))
  table_text("Latitude band", 11, 29.5, face = "bold")
  table_text(labels, right, 29.5, face = "bold", just = "right")

  # Keep the global comparison first, followed by the three pooled
  # bands and the six hemispheric bands in the same order on both pages.
  pitch <- 4.45
  face <- c("bold", rep("plain", 9))
  for (i in seq_along(fronts)) {
    x <- values[values$front_definition == fronts[i], ]
    top <- 32.5 + (i - 1) * 50.5
    y <- top + 6 + (seq_len(nrow(x)) - 0.5) * pitch
    grid::grid.rect(mm(10), mm(210 - top - 3), mm(277), mm(6), just = "left",
                    gp = grid::gpar(fill = band, col = NA))
    table_text(paste(front_labels[fronts[i]], "fronts"), 11, top + 3, 9, "bold")
    grid::grid.rect(mm(10), mm(210 - y), mm(277), mm(pitch), just = "left",
                    gp = grid::gpar(fill = rep(c("white", "#F3F6F7"), 5), col = NA))
    grid::grid.segments(mm(c(47, 127, 207)), mm(210 - top - 6),
                        mm(c(47, 127, 207)), mm(210 - top - 50.5),
                        gp = grid::gpar(col = "#CCD9DD", lwd = 0.65))
    grid::grid.lines(mm(c(10, 287)), mm(rep(210 - top - 6 - 4 * pitch, 2)),
                     gp = grid::gpar(col = "#B2C6CC", lwd = 0.65))
    table_text(band_labels[x$latitude_band], 11, y, face = face)
    for (j in seq_along(columns)) {
      number <- x[[columns[j]]]
      printed <- if (endsWith(columns[j], "_km2")) {
        formatC(number, format = "f", digits = 0, big.mark = ",")
      } else {
        ifelse(is.na(number), "—", sprintf("%.2f", number))
      }
      table_text(printed, right[j], y, face = face, just = "right")
    }
  }

  grid::grid.lines(mm(c(10, 287)), mm(c(26, 26)), gp = grid::gpar(col = mark, lwd = 0.8))
  table_text("Combined fronts include either or both front types. Each definition has its own outside zone.",
             10, 189, 8)
  table_text(paste("Tropical, temperate and polar bands combine both hemispheres, with boundaries at 23.5° and 60°.",
                   "The six rows below the rule separate north and south."), 10, 193.5, 8)
  note <- if (areas) {
    "Areas with ≥1 exposed species include those with ≥24. Do not add the two areas together."
  } else {
    "A dash marks an undefined ratio where both high-exposure percentages are zero. Ratios use the original values before rounding."
  }
  table_text(note, 10, 198, 8)
}

#' Write both pages to the same vector PDF
#' @param path New PDF destination.
#' @return Close the graphics device after drawing the two pages.
print_table <- function(path) {
  grDevices::cairo_pdf(path, width = 297 / 25.4, height = 210 / 25.4, onefile = TRUE)
  on.exit(grDevices::dev.off())
  comparison_page()
  comparison_page(areas = TRUE)
}

# --- 5) Export the comparisons and record the four source tables -------------

if (!capabilities("cairo")) stop("The PDF export requires Cairo.")
if (!dir.create(outdir, recursive = TRUE)) stop("Cannot create ", outdir)
print_table(file.path(outdir, "table_s2.pdf"))
write.csv(values, file.path(outdir, "table_s2.csv"), row.names = FALSE, na = "")
files <- c(paths, "scripts/pipeline/prepare_table_s2.R", "R/recorded_inputs.R",
           "R/paper_inputs.R", "R/paper_figures.R")
hashes <- vapply(files, digest::digest, character(1), algo = "sha256", file = TRUE,
                 serialize = FALSE, USE.NAMES = FALSE)
write.csv(data.frame(path = unname(files), sha256 = hashes),
          file.path(outdir, "input_files.csv"), row.names = FALSE)
writeLines(c(
  "Reference run: fronts-analysis-106-f0cd107 and the saved latitude comparisons.",
  "Order: combined, velocity and thermal fronts, each with ten latitude comparisons.",
  "Any exposure: at least one exposed species. High exposure: at least 24.",
  "All ocean area in each zone enters the denominator, including cells with zero exposure.",
  "Ocean-area ratio: Step 07 inside area divided by outside area in the same row.",
  "Exposure ratios: saved percentages or means compared inside and outside each front definition.",
  "The two high-exposure denominator columns retain the separately accumulated ocean areas.",
  "Blank polar contrasts and shares indicate an undefined result. Zero areas remain zero.",
  "Export: two landscape A4 pages, Cairo PDF. Areas in whole km², other measures to two decimals.",
  "", trimws(capture.output(sessionInfo()), which = "right")
), file.path(outdir, "settings.txt"))
message("Wrote Table S2 and its input records to ", outdir)
