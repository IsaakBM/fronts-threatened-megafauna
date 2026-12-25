#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check Figure 2 against the saved comparisons
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Match every displayed threshold and zone percentage to its source.
#    Check the two polar rows and the repeated global comparison separately.
#
#  Inputs
#    The Figure 2 products and the verified Step 07 and Step 10 tables.
#
#  Outputs
#    Render a fresh copy in a temporary directory and report checks to
#    the console. Leave the saved figure and analytical tables in place.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_figure_2.R
# ==============================================================================

source("R/recorded_inputs.R")
source("tests/publication_inventory.R")
source("R/paper_inputs.R")

# --- 1) Render both formats and check that a second run leaves them alone -----

saved <- "outputs/figures/main/figure_2"
work <- tempfile("roadmap-figure-2-")
script <- "scripts/pipeline/plot_figure_2.R"
rscript <- file.path(R.home("bin"), "Rscript")
command <- c("--vanilla", script, shQuote(work))
stopifnot(system2(rscript, command) == 0)
files <- c("figure_2.png", "figure_2.pdf", "figure_2_data.csv", "input_files.csv", "settings.txt")
hashes <- vapply(file.path(work, files), digest::digest, character(1), file = TRUE,
                 algo = "sha256", serialize = FALSE, USE.NAMES = FALSE)
stopifnot(system2(rscript, command, stdout = FALSE, stderr = FALSE) != 0)
verify_recorded_files(file.path(work, files), hashes)

# Fonts and PDF timestamps can vary. Match the underlying data and
# input inventories between runs and check each file format separately.
for (folder in c(work, saved)) {
  pdf <- file.path(folder, "figure_2.pdf")
  png <- file.path(folder, "figure_2.png")
  stopifnot(identical(readBin(pdf, "raw", 4), charToRaw("%PDF")),
            identical(readBin(png, "raw", 4), as.raw(c(137, 80, 78, 71))))
  inputs <- read.csv(file.path(folder, "input_files.csv"))
  stopifnot(nrow(inputs) == 7, !anyDuplicated(inputs$path))
  verify_publication(inputs$path, inputs$sha256, archived = folder == saved)
}
check_regeneration(saved, work)
verify_recorded_files(file.path(saved, files[3]), hashes[3])
message("PASS  Recorded and regenerated figure data, input hashes and overwrite protection")

# --- 2) Check every minimum count and both global curves in panel A -----------

paths <- paper_inputs()
thresholds <- read.csv(paths[["thresholds"]])
high <- read.csv(paths[["high"]])
values <- read.csv(file.path(saved, "figure_2_data.csv"))
a <- values[values$panel == "A", ]
b <- values[values$panel == "B", ]
c_front <- values[values$panel == "C", ]
source_rows <- thresholds[thresholds$front_definition == "union" &
                          thresholds$latitude_band == "global", ]
stopifnot(nrow(values) == 53, identical(a$minimum_exposed_species, 1:43),
          identical(a[names(a)[-1]], source_rows[names(a)[-1]]),
          all(diff(a$inside_pct) <= 0), all(diff(a$outside_pct) <= 0),
          identical(which(source_rows$figure_1_upper_class), 22L))

# Check the ordering described in the legend at every integer minimum.
# At the final count, both percentages round to zero at two decimals.
stopifnot(identical(a$minimum_exposed_species[a$inside_pct < a$outside_pct], c(1:17, 43L)),
          identical(a$minimum_exposed_species[a$inside_pct > a$outside_pct], 18:42),
          source_rows$inside_cells[43] == 0, source_rows$outside_cells[43] == 2)
stopifnot(round(a$inside_to_outside_ratio[24], 6) == 1.887826)
message("PASS  Both curves at all 43 thresholds, the two final cells and the Figure 1 reference")

# --- 3) Compare panels B and C directly with Step 07 before rounding ----------

bands <- c("global", "tropics_north", "tropics_south", "temperate_north",
           "temperate_south", "polar_north", "polar_south")
stopifnot(identical(b$latitude_band, bands), all(b$front_definition == "union"),
          identical(c_front$front_definition, c("union", "velocity", "thermal")),
          all(c_front$latitude_band == "global"))
pairs <- rbind(b, c_front)
rows <- match(paste(pairs$front_definition, pairs$latitude_band),
              paste(high$front_definition, high$latitude_band))
polar <- pairs$latitude_band == "polar_south"
stopifnot(!anyNA(rows), all(pairs$minimum_exposed_species == 22),
          identical(pairs$inside_pct, high$inside_ocean_area_high_exposure_pct[rows]),
          identical(pairs$outside_pct, high$outside_ocean_area_high_exposure_pct[rows]),
          identical(pairs$inside_to_outside_ratio, high$high_exposure_inside_to_outside_ratio[rows]),
          identical(is.na(pairs$inside_to_outside_ratio), polar),
          all(pairs$inside_pct[polar] == 0), all(pairs$outside_pct[polar] == 0))
global <- values[values$front_definition == "union" & values$latitude_band == "global" &
                 values$minimum_exposed_species == 22, ]
stopifnot(nrow(global) == 3, all(round(global$inside_pct, 2) == 17.97),
          all(round(global$outside_pct, 2) == 11.67), all(round(global$inside_to_outside_ratio, 6) == 1.539009))
message("PASS  Seven latitude rows, three front definitions and undefined southern polar ratios")
