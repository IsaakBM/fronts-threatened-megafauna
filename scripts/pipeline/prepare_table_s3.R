#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Table S3. Sensitivity of fishing exposure comparisons
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Compare thresholds, latitude weights, regional omissions and
#    membership of the mapped species cohort under both threshold rules.
#
#  Inputs
#    Verified Steps 10, 11 and 13 tables and saved latitude comparisons.
#
#  Outputs
#    Table S3 as a CSV and two-page PDF with the input records.
#    Choose a new output directory for each version.
#
#  Run from the repository root
#    Rscript --vanilla scripts/pipeline/prepare_table_s3.R outputs/tables/supplement/table_s3
# ==============================================================================

source("R/recorded_inputs.R")
source("R/paper_inputs.R")
source("R/paper_figures.R")

# --- 1) Select the saved threshold, latitude and species comparisons ----------

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Supply a new output directory.")
outdir <- sub("/+$", "", args[1])
if (!nzchar(outdir) || file.exists(outdir)) stop("Choose a new output directory: ", outdir)

paths <- paper_inputs()[c("thresholds", "weighted", "weights", "standardization",
                          "regional_omissions", "full", "omissions", "groups")]
thresholds <- read.csv(paths[["thresholds"]])
thresholds <- thresholds[thresholds$latitude_band == "global", ]
weighted <- read.csv(paths[["weighted"]])
weights <- read.csv(paths[["weights"]])
standard <- read.csv(paths[["standardization"]])
regions <- read.csv(paths[["regional_omissions"]])

# Figure S4 compares membership for combined fronts globally. Keep both
# rules for every selection, including groups below the fixed minimum.
global_cohort <- function(path) {
  x <- read.csv(path)
  x[x$front_definition == "union" & x$latitude_band == "global", ]
}

full <- global_cohort(paths[["full"]])
single <- global_cohort(paths[["omissions"]])
groups <- global_cohort(paths[["groups"]])
fronts <- names(front_labels)
bands <- names(band_labels)
schemes <- c("observed", "three_bands", "six_bands")
metrics <- c("high_exposure_pct", "any_exposure_pct", "mean_exposed_species")
minimum <- high_minimum(full)
maximum <- max(thresholds$minimum_exposed_species)
weighted_minimum <- high_minimum(weighted)
stopifnot(nrow(thresholds) == length(fronts) * maximum,
          setequal(thresholds$minimum_exposed_species, seq_len(maximum)),
          all(full$maximum_exposed_species == maximum),
          all(table(thresholds$front_definition, thresholds$minimum_exposed_species) == 1),
          all(thresholds$figure_1_upper_class == (thresholds$minimum_exposed_species == minimum)),
          nrow(weighted) == 30, all(weighted$original_cutoff == unique(full$upper_quartile_cutoff)),
          isTRUE(all.equal(weighted$ratio_change_from_original,
                           weighted$high_exposure_inside_to_outside_ratio - weighted$original_ratio,
                           tolerance = 1e-8, scale = 1)),
          nrow(standard) == 27, all(table(standard$front_definition, standard$scheme, standard$metric) == 1),
          setequal(weights$latitude_band, bands), nrow(weights) == 10,
          all(abs(tapply(weights$weight, weights$scheme, sum) - 1) < 1e-12),
          nrow(regions) == 18, all(regions$minimum_high_exposure_species == minimum),
          nrow(full) == 2, all(full$n_species == 106),
          nrow(single) == 212, all(single$n_species == 105), nrow(groups) == 28)
message("PASS  Original thresholds, latitude comparisons and global species selections")

# --- 2) Give the saved estimates common column names for the CSV --------------

# Use the original percentages and ratios before rounding. Keep very
# small positive percentages at the high end of the threshold series.
# The latitude comparisons also include an area-weighted mean in species.
values <- data.frame(
  analysis = "threshold", front_definition = thresholds$front_definition, latitude_band = "global",
  comparison = "minimum_count", member = "", threshold_rule = "fixed",
  n_species = 106L, maximum_exposed_species = NA_integer_,
  minimum_exposed_species = thresholds$minimum_exposed_species, metric = "exposure_pct",
  inside = thresholds$inside_pct, outside = thresholds$outside_pct,
  inside_to_outside_ratio = thresholds$inside_to_outside_ratio
)

#' Select the saved high-exposure contrasts from Steps 11 and 13
#' @param x Table with a minimum count and high-exposure percentages.
#' @param analysis,band,comparison,member Selection and geographic coverage.
#' @param rule,n,maximum Threshold rule, number of maps and highest cell count.
#' @return One row per recorded comparison.
high_rows <- function(x, analysis, band, comparison, member, rule, n = 106L, maximum = NA_integer_) {
  data.frame(
    analysis = analysis, front_definition = x$front_definition, latitude_band = band,
    comparison = comparison, member = member, threshold_rule = rule,
    n_species = n, maximum_exposed_species = maximum,
    minimum_exposed_species = x$minimum_high_exposure_species, metric = "high_exposure_pct",
    inside = x$inside_ocean_area_high_exposure_pct, outside = x$outside_ocean_area_high_exposure_pct,
    inside_to_outside_ratio = x$high_exposure_inside_to_outside_ratio
  )
}

# Retain the original cell-based reference and the small differences
# recorded by Step 13 alongside the area-weighted estimates.
area <- high_rows(weighted, "weighted", weighted$latitude_band, "upper_quartile", "", "area_weighted")
latitude <- data.frame(
  analysis = "standardization", front_definition = standard$front_definition, latitude_band = "global",
  comparison = standard$scheme, member = "",
  threshold_rule = ifelse(standard$metric == "mean_exposed_species", "", "fixed"),
  n_species = 106L, maximum_exposed_species = NA_integer_,
  minimum_exposed_species = c(minimum, 1L, NA_integer_)[match(standard$metric, metrics)],
  metric = standard$metric, inside = standard$inside, outside = standard$outside,
  inside_to_outside_ratio = standard$inside_to_outside_ratio
)
omitted <- high_rows(regions, "regional_omissions", "five_bands", "omit_region",
                     regions$omitted_region, "fixed")
values <- rbind(values, area, latitude, omitted)
selections <- list(full = full, omissions = single, groups = groups)
for (name in names(selections)) {
  x <- selections[[name]]
  rows <- high_rows(x, name, x$latitude_band, x$comparison, x$member, x$threshold_rule,
                    x$n_species, x$maximum_exposed_species)
  values <- rbind(values, rows)
}
values$original_ratio <- NA_real_
values$ratio_change_from_original <- NA_real_
index <- values$analysis == "weighted"
values$original_ratio[index] <- weighted$original_ratio
values$ratio_change_from_original[index] <- weighted$ratio_change_from_original
undefined <- values$threshold_rule == "cohort" & is.na(values$minimum_exposed_species)
stopifnot(nrow(values) == nrow(thresholds) + 30 + 27 + 18 + 2 + 212 + 28,
          identical(is.na(values$inside), undefined), identical(is.na(values$outside), undefined),
          identical(is.na(values$inside_to_outside_ratio), undefined | values$outside == 0))

# --- 3) Pair both rules by selection and identify the single omissions --------

# Place the fixed and cohort results side by side. The maximum is the
# highest count in one ocean cell for the retained maps under either rule.
species <- values[values$analysis %in% c("full", "omissions", "groups"), ]
fixed <- species[species$threshold_rule == "fixed", ]
cohort <- species[species$threshold_rule == "cohort", ]
key <- function(x) paste(x$comparison, x$member)
stopifnot(!anyDuplicated(key(fixed)), !anyDuplicated(key(cohort)), setequal(key(fixed), key(cohort)))
cohort <- cohort[match(key(fixed), key(cohort)), ]
stopifnot(identical(fixed$n_species, cohort$n_species),
          identical(fixed$maximum_exposed_species, cohort$maximum_exposed_species),
          all(fixed$minimum_exposed_species == minimum))

# Show each name once across both rules, keeping all omissions in the CSV.
extremes <- function(x) {
  one <- x[x$analysis == "omissions", ]
  ratio <- one$inside_to_outside_ratio
  one$member[c(which.min(ratio), which.max(ratio))]
}
limits <- unique(c(extremes(fixed), extremes(cohort)))
taxa <- c("Sharks & Rays" = "Sharks and rays", "Seabirds" = "Seabirds", "Pinnipeds" = "Pinnipeds",
          "Sea Turtles" = "Sea turtles", "Cetacean" = "Cetaceans")

# --- 4) Use the Table S2 layout for the two sets of comparisons --------------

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

#' Start a page with grouped headings above the numeric columns
#' @param page,subtitle Page title and reading guide.
#' @param headings,edges Column groups and their boundaries.
#' @param labels,right Column labels and right edges for the values.
#' @return Draw the page title and column headings.
start_page <- function(page, subtitle, headings, edges, labels, right) {
  grid::grid.newpage()
  table_text("Table S3.", 10, 10, 13, "bold", mark)
  table_text("Sensitivity of fishing exposure inside and outside persistent fronts", 33, 10, 13, "bold")
  table_text(page, 287, 10, 9, "bold", mark, "right")
  table_text(subtitle, 10, 16, 8.5)
  grid::grid.lines(mm(c(10, 287)), mm(c(191, 191)), gp = grid::gpar(col = mark, lwd = 1.2))
  left <- head(edges, -1)
  end <- tail(edges, -1)
  table_text(headings, (left + end) / 2, 23, 9, "bold", mark, "centre")
  grid::grid.segments(mm(left + 2), mm(184), mm(end - 2), mm(184),
                      gp = grid::gpar(col = "#B2C6CC", lwd = 0.8))
  table_text("Comparison", 11, 29.5, face = "bold")
  table_text(labels, right, 29.5, face = "bold", just = "right")
}

#' Print a group of rows below its heading
#' @param top,pitch Vertical position and spacing in millimetres.
#' @param heading,labels Section title and row labels.
#' @param x,right,edges Numeric columns, right edges and group boundaries.
#' @param highlight Rows in bold.
#' @param scientific Whether the first column contains scientific names.
#' @return Vertical position for the next section.
table_block <- function(top, pitch, heading, labels, x, right, edges,
                        highlight = integer(), scientific = FALSE) {
  n <- nrow(x)
  stopifnot(n == length(labels), ncol(x) == length(right))
  y <- top + 6 + (seq_len(n) - 0.5) * pitch
  bottom <- top + 6 + n * pitch
  face <- ifelse(seq_len(n) %in% highlight, "bold", "plain")
  grid::grid.rect(mm(10), mm(210 - top - 3), mm(277), mm(6), just = "left",
                  gp = grid::gpar(fill = band, col = NA))
  table_text(heading, 11, top + 3, 9, "bold")
  grid::grid.rect(mm(10), mm(210 - y), mm(277), mm(pitch), just = "left",
                  gp = grid::gpar(fill = rep_len(c("white", "#F3F6F7"), n), col = NA))
  grid::grid.segments(mm(edges), mm(210 - top - 6), mm(edges), mm(210 - bottom),
                      gp = grid::gpar(col = "#CCD9DD", lwd = 0.65))
  table_text(labels, 11, y, face = if (scientific) "italic" else face)
  for (j in seq_along(x)) {
    number <- x[[j]]
    digits <- if (grepl("ratio", names(x)[j])) 3 else 2
    if (names(x)[j] %in% c("n_species", "maximum_exposed_species", "minimum_exposed_species")) digits <- 0
    printed <- ifelse(is.na(number), "—", sprintf("%.*f", digits, number))
    table_text(printed, right[j], y, face = face, just = "right")
  }
  bottom
}

end_page <- function(y, notes) {
  grid::grid.lines(mm(c(10, 287)), mm(rep(210 - y, 2)), gp = grid::gpar(col = mark, lwd = 0.8))
  table_text(notes, 10, y + 5 + (seq_along(notes) - 1) * 4.5, 8)
}

# --- 5) Compare thresholds and geography for all three front definitions -----

geography_page <- function() {
  edges <- c(62, 137, 212, 287)
  right <- c(85, 112, 132, 160, 187, 207, 235, 262, 282)
  start_page("Thresholds and latitude     1 / 2",
             paste("Ratios divide the inside value by the outside value.",
                   "Percentages use all ocean area in each zone, including cells with zero exposed species."),
             paste(front_labels, "fronts"), edges, rep(c("Inside", "Outside", "Ratio"), 3), right)

  # Match each row by its threshold, weighting scheme or omitted band.
  # The geographic tables use a different order from the threshold table.
  by_front <- function(x, id, order) {
    columns <- c("inside", "outside", "inside_to_outside_ratio")
    parts <- lapply(fronts, function(front) {
      index <- which(x$front_definition == front)
      stopifnot(!anyDuplicated(id[index]), setequal(id[index], order))
      x[index[match(order, id[index])], columns]
    })
    do.call(cbind, parts)
  }

  counts <- intersect((minimum - 1L):(minimum + 1L), seq_len(maximum))
  x <- values[values$analysis == "threshold" & values$minimum_exposed_species %in% counts, ]
  a <- by_front(x, x$minimum_exposed_species, counts)
  w <- area[area$latitude_band == "global", ]
  a <- rbind(a, by_front(w, w$latitude_band, "global"))
  labels <- sprintf("≥%d species", counts)
  labels[counts == minimum] <- paste(labels[counts == minimum], "(Figure 1)")
  labels <- c(labels, sprintf("≥%d (area-weighted cutoff)", weighted_minimum))
  top <- table_block(32.5, 6, "A    Global ocean area at or above each minimum (%)", labels,
                     a, right, head(edges, -1), highlight = match(minimum, counts))

  headings <- c(sprintf("B    Latitude standardization for ≥%d exposed species (%% of ocean area)", minimum),
                "C    Latitude standardization for ≥1 exposed species (% of ocean area)",
                "D    Latitude standardization for the mean number of exposed species per cell")
  labels <- c("Observed", "Three pooled bands", "Six hemispheric bands")
  for (i in seq_along(metrics)) {
    x <- latitude[latitude$metric == metrics[i], ]
    top <- table_block(top, 6, headings[i], labels, by_front(x, x$comparison, schemes),
                       right, head(edges, -1))
  }

  order <- bands[grepl("_(north|south)$", bands)]
  top <- table_block(top, 6, sprintf("E    Area with ≥%d exposed species after omitting each latitude band (%% of remaining ocean area)", minimum),
                     band_labels[order], by_front(omitted, omitted$member, order), right, head(edges, -1))
  # Print the common weights as proportions in the same order as the bands.
  shares <- sprintf("%.4f", weights$weight[match(bands, weights$latitude_band)])
  end_page(top, c(
    sprintf("A   Global 75th percentile of positive counts by cell, %g species, and by area, %g species. Only counts strictly above each cutoff qualify.",
            unique(full$upper_quartile_cutoff), unique(weighted$upper_quartile_cutoff)),
    paste("B–D   Standardization gives both zones the same latitude weights. Pooled tropical, temperate and polar weights were",
          paste0(paste(shares[2:4], collapse = ", "), ".")),
    paste("The six weights, in the order shown in E, were", paste0(paste(shares[5:10], collapse = ", "), ".")),
    "E   Each row excludes the named band from both zones. Band boundaries are 60° S, 23.5° S, the equator, 23.5° N and 60° N."
  ))
}

# --- 6) Show the retained maps and both rules for combined fronts -------------

membership_page <- function() {
  edges <- c(74, 116, 192, 287)
  right <- c(91, 114, 141, 168, 187, 210, 236, 262, 282)
  start_page("Species membership     2 / 2",
             paste("Global comparisons for combined fronts. Each percentage gives the share of ocean area",
                   "in that zone meeting the minimum. Ratios divide inside by outside."),
             c("Species counts", sprintf("Fixed minimum of %d species", minimum), "Minimum based on the retained species"),
             edges, c("Retained", "Max. in cell", "Inside (%)", "Outside (%)", "Ratio", "Min.", "Inside (%)", "Outside (%)", "Ratio"),
             right)

  # The two source-only rows also give the complementary source omissions.
  # Seabirds and BirdLife select the same 40 maps.
  paired <- data.frame(fixed[c("n_species", "maximum_exposed_species", "inside", "outside", "inside_to_outside_ratio")],
                       cohort[c("minimum_exposed_species", "inside", "outside", "inside_to_outside_ratio")])
  section <- function(top, title, comparison, members, labels, scientific = FALSE) {
    index <- match(paste(comparison, members), key(fixed))
    stopifnot(!anyNA(index))
    table_block(top, if (length(limits) > 3) 6.5 else 7, title, labels, paired[index, ], right, head(edges, -1),
                highlight = which(comparison == "full"), scientific = scientific)
  }
  top <- section(32.5, "F    Reference", "full", "All species", "All mapped species")
  if (length(limits)) top <- section(top, "G    Single-species omissions giving the lowest or highest ratio under either rule",
                 "leave_one_out", limits, limits, scientific = TRUE)
  top <- section(top, "H    Taxonomic group omitted", "omit_group", names(taxa), taxa)
  top <- section(top, "I     Taxonomic group analysed alone", "group_only", names(taxa), taxa)
  top <- section(top, "J    Range source analysed alone", "group_only", c("BirdLife", "AquaX"),
                 c("BirdLife International (IUCN Red List)", "AquaX"))
  end_page(top, c(
    "Max. in cell is the largest number of exposed species in any one cell. Min. is the first integer above the global 75th percentile of positive cell counts for the retained species.",
    "A dash marks an undefined value. Ratios require a positive outside percentage. A cohort cutoff requires at least one positive ocean cell.",
    "G   Each row omits one species. The CSV includes all 106 omissions under both rules. The lowest and highest ratios describe sensitivity to species membership.",
    "J   BirdLife supplied all seabird ranges and AquaX supplied all other ranges. These comparisons cannot separate the effects of range source and taxonomy."
  ))
}

# --- 7) Export the two pages, source values and input checksums --------------

print_table <- function(path) {
  grDevices::cairo_pdf(path, width = 297 / 25.4, height = 210 / 25.4, onefile = TRUE)
  on.exit(grDevices::dev.off())
  geography_page()
  membership_page()
}

if (!capabilities("cairo")) stop("The PDF export requires Cairo.")
if (!dir.create(outdir, recursive = TRUE)) stop("Cannot create ", outdir)
print_table(file.path(outdir, "table_s3.pdf"))
write.csv(values, file.path(outdir, "table_s3.csv"), row.names = FALSE, na = "")
files <- c(paths, "scripts/pipeline/prepare_table_s3.R", "R/recorded_inputs.R",
           "R/paper_inputs.R", "R/paper_figures.R")
hashes <- vapply(files, digest::digest, character(1), algo = "sha256", file = TRUE,
                 serialize = FALSE, USE.NAMES = FALSE)
write.csv(data.frame(path = unname(files), sha256 = hashes),
          file.path(outdir, "input_files.csv"), row.names = FALSE)
writeLines(c(
  paste0("Reference run: ", run_id, " and saved latitude comparisons."),
  paste("Thresholds: 1 through", maximum, "globally. Upper class starts at", minimum),
  "Area weighting: the 30 original Step 13 comparisons retain their recorded reference and change.",
  "Latitude: three metrics under observed, three-band and six-band schemes and six separate omissions.",
  "Membership: combined fronts globally, with fixed and cohort thresholds for every selection.",
  "Ratios divide the inside value by the outside value. Blank ratios have a zero outside percentage.",
  "Export: two landscape A4 pages, Cairo PDF. Percentages and means to two decimals, ratios to three.",
  "", trimws(capture.output(sessionInfo()), which = "right")
), file.path(outdir, "settings.txt"))
message("Wrote Table S3 and its input records to ", outdir)
