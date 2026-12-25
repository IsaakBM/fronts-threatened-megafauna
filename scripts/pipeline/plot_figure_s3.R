#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Figure S3. Fishing effort within six species ranges
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Show how recorded fishing hours vary within the six ranges selected
#    for the regional review. Keep the native cell counts in the panel data.
#
#  Inputs
#    The Step 06 species checks and overlap maps, and the Figure 1 coastline.
#
#  Outputs
#    Figure S3 as a PDF and PNG, the six plotted records and input hashes.
#    Choose a new output directory for each version.
#
#  Run from the repository root with the recorded GRIT inputs
#    Rscript --vanilla scripts/pipeline/plot_figure_s3.R OUTPUT_DIR OVERLAP_DIR FRONT_OUTPUT_DIR
# ==============================================================================

source("R/roadmap_analysis.R")
source("R/recorded_inputs.R")
source("R/paper_figures.R")
source("R/regional_effort.R")

# --- 1) Match the regional review to the original Step 06 species maps --------

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 3L) stop("Supply new output, species overlap and Step 03 directories.")
outdir <- sub("/+$", "", args[1])
if (!nzchar(outdir) || file.exists(outdir)) stop("Choose a new output directory: ", outdir)

records <- "outputs/provenance/fronts-analysis-106-f0cd107"
paths <- c(qc = "outputs/tables/qc/species_exposure_qc.csv",
           maps = file.path(records, "exposure/input_files.csv"),
           figure = file.path(records, "figure/input_files.csv"))
checks <- read.table(file.path(records, "SHA256SUMS"), colClasses = "character")
verify_recorded_files(paths, checks$V1[match(paths, checks$V2)])

# Follow the order in check_species_gfw_overlap.R in the data-prep checkout.
selection <- c("Leucocarbo carunculatus", "Pseudobulweria macgillivrayi",
               "Synthliboramphus wumizusume", "Synthliboramphus craveri",
               "Neomonachus schauinslandi", "Monachus monachus")
qc <- read.csv(paths["qc"])
species <- qc[match(selection, qc$scientific_name), ]
stopifnot(!anyDuplicated(qc$scientific_name), identical(species$scientific_name, selection),
          all(species$status == "complete"), all(species$gfw_version == "v20261019"),
          all(species$gfw_start_date == "2016-01-01"), all(species$gfw_end_date == "2025-12-31"))
species$range_cells <- species$positive_cells + species$zero_effort_range_cells
fields <- c("scientific_name", "common_name", "range_source", "gears", "range_cells",
            "positive_cells", "zero_effort_range_cells", "output_filename",
            "gfw_version", "gfw_start_date", "gfw_end_date")
examples <- data.frame(panel = LETTERS[1:6], species[fields])

inventory <- rbind(read.csv(paths["maps"]), read.csv(paths["figure"]))
spatial <- c(file.path(args[2], examples$output_filename), file.path(args[3], "land.rds"))
original <- inventory[match(basename(spatial), basename(inventory$path)), ]
verify_recorded_files(spatial, original$sha256)
message("PASS  Six original species maps and the Figure 1 coastline")

# --- 2) Frame each complete range, including both sides of the date line ------

# Use the original cells for the four seabirds. Group 4 x 4 cells for
# display in the two wider views. Keep Step 06 counts at native resolution.
frames <- data.frame(lon = c(174.1, 178.65, 137.35, -115.25, 195.4, 2.4),
                     lat = c(-40.95, -17.7, 39.5, 30.8, 24, 36),
                     span = c(1.2, 5, 23, 21, 64, 68), block = c(1, 1, 1, 1, 4, 4))
terra::terraOptions(memmax = 0.24, memfrac = 0.35, memmin = 0.01, threads = 1, progress = 0)
sf::sf_use_s2(FALSE)
land <- sf::st_make_valid(readRDS(spatial[7]))
land <- sf::st_wrap_dateline(land, options = c("WRAPDATELINE=YES", "DATELINEOFFSET=180"),
                             quiet = TRUE)
# Clip the coastline in the same longitude and latitude plane as each map.
coast <- sf::st_set_crs(sf::st_geometry(land), NA)
palette <- tail(grDevices::hcl.colors(270, "YlOrRd", rev = TRUE), 256)
zero <- "#B3D5E6"
land_fill <- "#E4E3DF"

#' Draw the land beneath the mapped cells
#' @param view Regional limits and display matrix.
#' @param shift Degrees added to western longitudes across the date line.
#' @return A polygon path in the current map coordinates.
regional_land <- function(view, shift = 0) {
  bounds <- c(xmin = max(-180, view$lon[1] - shift), ymin = view$lat[1],
              xmax = min(180, view$lon[2] - shift), ymax = view$lat[2])
  clipped <- sf::st_crop(coast, sf::st_bbox(bounds))
  if (!length(clipped)) return(grid::nullGrob())
  # Dissolve country borders and keep every island of multipart features.
  outline <- sf::st_union(sf::st_make_valid(clipped))
  polygons <- sf::st_cast(outline, "POLYGON")
  stopifnot(isTRUE(all.equal(sum(sf::st_area(polygons)), sum(sf::st_area(outline)))))
  xy <- sf::st_coordinates(polygons)
  grid::pathGrob(x = xy[, "X"] + shift, y = xy[, "Y"], default.units = "native",
                 id = as.integer(interaction(xy[, "L1"], xy[, "L2"], drop = TRUE)),
                 pathId = xy[, "L2"], gp = grid::gpar(fill = land_fill, col = "grey55", lwd = 0.45))
}

#' Label meridians and parallels in a regional view
#' @param limits Two geographic bounds in degrees.
#' @param longitude Use east and west labels for the horizontal axis.
#' @return Tick positions and labels.
regional_ticks <- function(limits, longitude) {
  at <- pretty(limits, n = 4)
  at <- at[at > limits[1] + 0.045 * diff(limits) & at < limits[2] - 0.045 * diff(limits)]
  value <- if (longitude) (at + 180) %% 360 - 180 else at
  side <- if (longitude) ifelse(value < 0, "W", "E") else ifelse(value < 0, "S", "N")
  side[abs(value) %in% c(0, 180)] <- ""
  list(at = at, label = paste0(abs(value), "°", side))
}

# --- 3) Draw the six maps with panel letters and scientific names -----

#' Draw one regional example and check all its cells against Step 06
#' @param i Position of the species in the original review.
#' @return A labelled map in its position on the page.
regional_panel <- function(i) {
  record <- examples[i, ]
  frame <- frames[i, ]
  view <- regional_effort(roadmap_raster(spatial[i]), c(frame$lon, frame$lat),
                          frame$span, frame$block, record)
  message("PASS  Complete range and both native counts for ", record$scientific_name)
  pixels <- effort_colours(view$hours, palette, zero)
  lon <- regional_ticks(view$lon, TRUE)
  lat <- regional_ticks(view$lat, FALSE)
  tick <- grid::gpar(fontsize = 8, col = "grey25")
  edge <- grid::gpar(col = "grey50", lwd = 0.6, fill = NA)
  mm <- function(x) grid::unit(x, "mm")
  native <- function(x) grid::unit(x, "native")

  # Enlarge only the sparse positive marks in E to keep them visible
  # at print size. Their locations and colours follow the display grid.
  marks <- grid::nullGrob()
  if (record$panel == "E") {
    index <- which(view$hours > 0, arr.ind = TRUE)
    marks <- grid::pointsGrob((index[, 2] - 0.5) / ncol(pixels),
                              1 - (index[, 1] - 0.5) / nrow(pixels),
                              default.units = "npc", pch = 21, size = mm(1.25),
                              gp = grid::gpar(fill = pixels[index], col = "#803813", lwd = 0.5))
  }

  map <- grid::grobTree(
    regional_land(view),
    if (view$lon[2] > 180) regional_land(view, 360) else grid::nullGrob(),
    grid::rasterGrob(pixels, width = 1, height = 1, interpolate = FALSE),
    marks, grid::rectGrob(gp = edge),
    grid::segmentsGrob(native(lon$at), mm(0), native(lon$at), mm(-1), gp = edge),
    grid::segmentsGrob(mm(0), native(lat$at), mm(-1), native(lat$at), gp = edge),
    grid::textGrob(lon$label, native(lon$at), mm(-3.3), gp = tick),
    grid::textGrob(lat$label, mm(-1.6), native(lat$at), just = "right", gp = tick),
    vp = grid::viewport(x = mm(10), y = mm(6), width = mm(78), height = mm(48),
                        xscale = view$lon, yscale = view$lat, just = c("left", "bottom"))
  )

  # The legend gives common names, assigned gears and native cell counts.
  grid::grobTree(
    map,
    grid::textGrob(record$panel, mm(1), mm(58), just = "left",
                   gp = grid::gpar(fontsize = 11, fontface = "bold")),
    grid::textGrob(record$scientific_name, mm(10), mm(58), just = "left",
                   gp = grid::gpar(fontsize = 9, fontface = "italic")),
    vp = grid::viewport(x = mm(1 + 89 * ((i - 1) %% 2)), y = mm(21 + 63 * ((6 - i) %/% 2)),
                        width = mm(90), height = mm(62), just = c("left", "bottom"))
  )
}

# --- 4) Share the logarithmic key and distinguish zero hours from NoData -----

mm <- function(x) grid::unit(x, "mm")
key <- grid::grobTree(
  grid::textGrob("Fishing hours per cell", mm(10), mm(15),
                 just = "left", gp = grid::gpar(fontsize = 9, fontface = "bold")),
  grid::rasterGrob(matrix(palette, nrow = 1), x = mm(58), y = mm(10),
                   width = mm(96), height = mm(4), interpolate = FALSE),
  grid::textGrob(c("≤0.01", "0.1", "1", "10", "100", "1,000", "≥10,000"),
                 mm(seq(10, 106, by = 16)), mm(5), gp = grid::gpar(fontsize = 8)),
  grid::rectGrob(mm(122), mm(c(15, 10, 5)), mm(5), mm(3.5),
                 gp = grid::gpar(fill = c(zero, "white", land_fill), col = "grey60", lwd = 0.5)),
  grid::textGrob(c("Zero hours in range", "Outside mapped range", "Land"),
                 mm(126.5), mm(c(15, 10, 5)), just = "left", gp = grid::gpar(fontsize = 8))
)
grDevices::pdf(NULL)
panels <- lapply(1:6, regional_panel)
figure <- do.call(grid::grobTree, c(panels, list(key)))
invisible(grDevices::dev.off())
save_paper_figure(figure, outdir, "figure_s3", height = 209)

# --- 5) Keep the native counts and input identities with the figure ----------

write.csv(examples, file.path(outdir, "figure_s3_data.csv"), row.names = FALSE)
files <- c(paths, "scripts/pipeline/plot_figure_s3.R", "R/regional_effort.R",
           "R/roadmap_analysis.R", "R/recorded_inputs.R", "R/paper_figures.R")
hashes <- vapply(files, digest::digest, character(1), algo = "sha256", file = TRUE,
                 serialize = FALSE, USE.NAMES = FALSE)
write.csv(data.frame(path = c(original$path, files), sha256 = c(original$sha256, hashes)),
          file.path(outdir, "input_files.csv"), row.names = FALSE)
writeLines(c(
  "Step 06 species maps before the ocean mask, fronts-analysis-106-f0cd107.",
  "GFW v20261019, cumulative hours for assigned gears from 2016-01-01 to 2025-12-31.",
  "Seabirds: BirdLife International (IUCN Red List). Seals: AquaX, including Current = 0.",
  "Counts: positive cells / all mapped 0.05-degree cells before display aggregation.",
  "A-D: native grid. E-F: maximum hours per 4 x 4 block. E: enlarged positive marks.",
  "Display: longitude and latitude, aspect corrected at each central latitude.",
  "Export: 180 x 209 mm, Cairo PDF and 300 dpi PNG.",
  "", trimws(capture.output(sessionInfo()), which = "right"),
  paste(names(sf::sf_extSoftVersion()), sf::sf_extSoftVersion(), collapse = ", ")
), file.path(outdir, "settings.txt"))
message("Wrote Figure S3 and its supporting tables to ", outdir)
