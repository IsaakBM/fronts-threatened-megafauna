#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check the publication inputs and figure exports
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Verify the labels, the link between Steps 07 and 10 and the optional
#    species handoff. Exercise both file formats with synthetic data.
#
#  Inputs
#    Analysis checkout and an optional directory of publication inputs.
#
#  Outputs
#    A temporary PDF and PNG. Leave all manuscript files in place.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_paper_inputs.R [PUBLICATION_INPUT_DIR]
# ==============================================================================

source("R/recorded_inputs.R")
source("R/paper_inputs.R")
source("R/paper_figures.R")

# --- 1) Check the labels and values shared by all three Figure 2 panels -------

args <- commandArgs(trailingOnly = TRUE)
if (length(args) > 1L) stop("Supply only the optional publication input directory.")
paths <- paper_inputs()
regions <- read.csv(paths[["regions"]])
thresholds <- read.csv(paths[["thresholds"]])
upper <- thresholds[thresholds$figure_1_upper_class, ]
rows <- match(paste(regions$front_definition, regions$latitude_band),
              paste(upper$front_definition, upper$latitude_band))
stopifnot(nrow(regions) == 30, nrow(upper) == 30, !anyNA(rows), !anyDuplicated(rows),
          setequal(regions$front_definition, names(front_labels)),
          setequal(regions$latitude_band, names(band_labels)),
          all(upper$minimum_exposed_species == 22),
          isTRUE(all.equal(regions$inside_high_exposure_pct, upper$inside_pct[rows])),
          isTRUE(all.equal(regions$outside_high_exposure_pct, upper$outside_pct[rows])),
          isTRUE(all.equal(regions$high_exposure_ratio, upper$inside_to_outside_ratio[rows])),
          identical(is.na(regions$high_exposure_ratio), regions$latitude_band == "polar_south"))
message("PASS  Recorded tables and Figure 2 comparisons, including undefined southern polar ratios")

# --- 2) Match all species to Step 12 when the data-prep checkout is present ---

if (length(args)) {
  paths <- paper_inputs(TRUE, args[1])
  labels <- read.csv(paths[["labels"]])
  mapped <- labels[labels$map_status == "complete", ]
  pairs <- read.csv(paths[["pairs"]])
  index <- match(pairs$scientific_name, mapped$scientific_name)
  stopifnot(nrow(mapped) == 106, !anyDuplicated(mapped$scientific_name), !anyNA(index),
            all(tabulate(index, nrow(mapped)) == 3))
  for (field in c("taxonomic_group", "range_source", "aphia_id", "common_name")) {
    stopifnot(identical(pairs[[field]], mapped[[field]][index]))
  }
  message("PASS  All 318 species comparisons match the publication labels")
}

# --- 3) Test both figure devices and protect existing outputs -----------------

sample_data <- data.frame(zone = rep(names(zone_labels), each = 2), x = 1:2, y = c(1, 3, 2, 4))
plot <- ggplot2::ggplot(sample_data, ggplot2::aes(x, y, colour = zone, shape = zone,
                                                 linetype = zone)) +
  ggplot2::geom_line() + ggplot2::geom_point() +
  ggplot2::scale_colour_manual(values = zone_colours, labels = zone_labels) +
  ggplot2::scale_shape_manual(values = zone_shapes, labels = zone_labels) +
  ggplot2::scale_linetype_manual(values = zone_lines, labels = zone_labels) +
  paper_theme()
outdir <- tempfile("roadmap-figure-")
files <- save_paper_figure(plot, outdir, "test", height = 65, width = 90)
stopifnot(identical(readBin(files[1], "raw", 4), charToRaw("%PDF")),
          identical(readBin(files[2], "raw", 4), as.raw(c(137, 80, 78, 71))))
before <- tools::md5sum(files)
retry <- try(save_paper_figure(plot, outdir, "test", height = 70), silent = TRUE)
stopifnot(inherits(retry, "try-error"), identical(before, tools::md5sum(files)))
message("PASS  Temporary PDF and PNG exports and refusal to overwrite either file")
