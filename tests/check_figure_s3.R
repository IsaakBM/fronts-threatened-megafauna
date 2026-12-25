#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Check Figure S3 regional fishing effort
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Test the date line, display maxima and native counts. Compare the
#    saved figure with both the regional review and Step 06.
#
#  Inputs
#    Local Figure S3 files and the data-prep publication inputs.
#    The six original maps and land geometry stay on GRIT.
#
#  Outputs
#    Check the saved files in place and use a small grid in memory.
#
#  Run from the repository root
#    Rscript --vanilla tests/check_figure_s3.R [PUBLICATION_INPUT_DIR]
# ==============================================================================

source("R/recorded_inputs.R")
source("tests/publication_inventory.R")
source("R/paper_inputs.R")
source("R/regional_effort.R")

# --- 1) Place four cells across the date line and two raster strips -----------

map <- terra::rast(nrow = 180, ncol = 360, xmin = -180, xmax = 180,
                   ymin = -90, ymax = 90, crs = "EPSG:4326")
hours <- matrix(NA_real_, 180, 360)
hours[60, c(360, 1)] <- c(0, 12)
hours[61, 1:2] <- c(2, 4)
terra::values(map) <- as.vector(t(hours))
counts <- data.frame(range_cells = 4, positive_cells = 3)
centre <- c(180, 31)
fine <- regional_effort(map, centre, 8, 1, counts)
coarse <- regional_effort(map, centre, 8, 4, counts)
stopifnot(identical(as.numeric(na.omit(as.vector(t(fine$hours)))), c(0, 12, 2, 4)),
          fine$hours[5, 180 - fine$lon[1]] == 0, fine$hours[5, 181 - fine$lon[1]] == 12,
          sum(!is.na(coarse$hours)) == 2, coarse$hours[2, 2] == 0, coarse$hours[2, 3] == 12)
colours <- effort_colours(matrix(c(NA, 0, 0.001, 10, 20000)), c("low", "mid", "high"), "zero")
stopifnot(identical(as.vector(colours), c("transparent", "zero", "low", "mid", "high")))
message("PASS  Date line, maximum across strips, missing cells, zeros and positive hours")

# --- 2) Reject an incomplete map, a count mismatch and a reused directory -----

wrong <- counts
wrong$positive_cells <- 2
stopifnot(inherits(try(regional_effort(map, c(0, 31), 8, 1, counts), silent = TRUE), "try-error"),
          inherits(try(regional_effort(map, centre, 8, 1, wrong), silent = TRUE), "try-error"))
saved <- "outputs/figures/supplement/figure_s3"
stopifnot(dir.exists(saved))
attempt <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"),
                                    c("--vanilla", "scripts/pipeline/plot_figure_s3.R",
                                      saved, "maps", "fronts"), stdout = TRUE, stderr = TRUE))
stopifnot(attr(attempt, "status") != 0, any(grepl("Choose a new output directory", attempt)))
message("PASS  Cropped range, incorrect positive count and existing destination rejected")

# --- 3) Compare the six annotated records with both original sources ----------

args <- commandArgs(trailingOnly = TRUE)
if (length(args) > 1L) stop("Supply only the optional publication input directory.")
paths <- if (length(args)) paper_inputs(TRUE, args[1]) else paper_inputs(TRUE)
review <- read.csv(paths["examples"])
labels <- read.csv(paths["labels"])
qc <- read.csv(paths["qc"])
examples <- read.csv(file.path(saved, "figure_s3_data.csv"))
labels <- labels[match(examples$scientific_name, labels$scientific_name), ]
qc <- qc[match(examples$scientific_name, qc$scientific_name), ]
shared <- intersect(names(examples), names(qc))
fields <- setdiff(names(review), "fishing_hours")
stopifnot(identical(examples$panel, LETTERS[1:6]),
          identical(examples[fields], review[fields]),
          all(vapply(shared, function(field) identical(examples[[field]], qc[[field]]), logical(1))),
          identical(examples$common_name, labels$common_name),
          identical(examples$gears, labels$gears), identical(examples$range_source, labels$range_source),
          all(examples$positive_cells + examples$zero_effort_range_cells == examples$range_cells),
          identical(examples$panel[examples$positive_cells == 0], c("A", "D")))
message("PASS  Six native-grid examples, assigned gears, species labels and Step 06 counts")

# --- 4) Check the recorded spatial inputs, scripts and both exports -----------

records <- "outputs/provenance/fronts-analysis-106-1237b03"
original <- rbind(read.csv(file.path(records, "exposure/input_files.csv")),
                  read.csv(file.path(records, "figure/input_files.csv")))
index <- match(c(examples$output_filename, "land.rds"), basename(original$path))
settings <- readLines(file.path(saved, "settings.txt"))
stopifnot(any(grepl("Seals: AquaX, Current > 0.", settings, fixed = TRUE)))
files <- read.csv(file.path(saved, "input_files.csv"))
stopifnot(nrow(files) == 15, !anyDuplicated(files$path),
          identical(files$path[1:7], original$path[index]),
          identical(files$sha256[1:7], original$sha256[index]))
verify_publication(files$path[-(1:7)], files$sha256[-(1:7)])
pdf <- file.path(saved, "figure_s3.pdf")
png <- file.path(saved, "figure_s3.png")
stopifnot(identical(readBin(pdf, "raw", 4), charToRaw("%PDF")),
          identical(readBin(png, "raw", 4), as.raw(c(137, 80, 78, 71))))
message("PASS  Original map and coastline records, scripts, PDF and PNG")
