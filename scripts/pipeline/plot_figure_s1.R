#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Figure S1. Persistent ocean fronts and their overlap
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Show the two front footprints and their intersection on the same
#    ocean domain used for Figures 1 and 2.
#
#  Inputs
#    The Step 03 mask and land geometry recorded for Figure 1 and the
#    saved partition of ocean area by front type and latitude.
#
#  Outputs
#    Figure S1 as a PDF and PNG, the four global ocean areas and the
#    input records. Choose a new output directory for each version.
#
#  Run from the repository root with the recorded GRIT inputs
#    Rscript --vanilla scripts/pipeline/plot_figure_s1.R OUTPUT_DIR FRONT_OUTPUT_DIR
# ==============================================================================

source("R/roadmap_analysis.R")
source("R/exposure_grid.R")
source("R/recorded_inputs.R")
source("R/front_overlap.R")
source("R/paper_figures.R")

# --- 1) Verify both spatial inputs before opening the original mask -----------

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) stop("Supply a new output directory and the Step 03 directory.")
outdir <- sub("/+$", "", args[1])
if (!nzchar(outdir) || file.exists(outdir)) stop("Choose a new output directory: ", outdir)

records <- "outputs/provenance/fronts-analysis-106-f0cd107"
inventory <- file.path(records, "figure/input_files.csv")
checks <- read.table(file.path(records, "SHA256SUMS"), colClasses = "character")
verify_recorded_files(inventory, checks$V1[checks$V2 == inventory])
inputs <- read.csv(inventory)
spatial <- file.path(args[2], c("front_masks.tif", "land.rds"))
verify_recorded_files(spatial, inputs$sha256[match(basename(spatial), basename(inputs$path))])
overlap <- "outputs/tables/robustness/front_overlap_by_latitude.csv"
checks <- read.table("config/latitude-inputs.sha256", colClasses = "character")
verify_recorded_files(overlap, checks$V1[checks$V2 == overlap])
message("PASS  Figure 1 masks and coastline and the saved front area table")

# --- 2) Check the four classes on the native 0.05-degree grid -----------------

# Keep the large intermediate layers on disk at double precision.
terra::terraOptions(memmax = 0.24, memfrac = 0.35, memmin = 0.01, datatype = "FLT8S",
                    threads = 1, progress = 0)
masks <- roadmap_front_masks(spatial[1])
result <- front_overlap_grid(masks, read.csv(overlap))
areas <- result$areas[result$areas$latitude_band == "global", ]
message("PASS  All four cell counts and ocean areas in each of ten latitude comparisons")

# --- 3) Prepare one Robinson grid and the Figure 1 coastline ------------------

# A single nearest-neighbour projection keeps the footprint of shared
# cells identical across panels. The caption reports the native areas.
robinson <- "+proj=robin +lon_0=0 +datum=WGS84 +units=m +no_defs"
projected <- terra::project(result$display, robinson, method = "near",
                            res = 10000, mask = TRUE, threads = FALSE)
bounds <- terra::ext(projected)
classes <- as.integer(terra::values(projected, mat = FALSE))
stopifnot(setequal(unique(classes[!is.na(classes)]), 0:4))

sf::sf_use_s2(FALSE)
land <- sf::st_make_valid(readRDS(spatial[2]))
land <- sf::st_wrap_dateline(land, options = c("WRAPDATELINE=YES", "DATELINEOFFSET=180"),
                             quiet = TRUE)
land <- sf::st_transform(land, robinson)
lon <- seq(-180, 180, by = 0.5)
lat <- seq(-90, 90, by = 0.5)
footprint <- sf::st_sfc(sf::st_linestring(rbind(
  cbind(lon, -90), cbind(180, lat), cbind(rev(lon), 90), cbind(-180, rev(lat))
)), crs = 4326)
footprint <- sf::st_transform(footprint, robinson)
frame <- sf::st_bbox(footprint)
graticule <- sf::st_graticule(lon = seq(-180, 180, by = 60), lat = c(-60, 0, 60),
                              crs = sf::st_crs(robinson), margin = 1e-5)

# --- 4) Draw the two footprints and the four mutually exclusive ocean zones ---

colours <- c(neither = "#EDF1F4", velocity_only = front_colours[["velocity"]],
             thermal_only = front_colours[["thermal"]], both = "#782B9B", land = "grey20")

#' Draw one full-globe panel using the same underlying classes
#' @param palette Colours for classes 0 through 4, including the coastal exclusion.
#' @param letter Panel letter.
#' @param left,bottom,width,height Panel bounds in millimetres.
#' @return A map and panel letter in a grid viewport.
front_panel <- function(palette, letter, left, bottom, width, height) {
  pixels <- matrix(palette[classes + 1L], nrow = terra::nrow(projected),
                   ncol = terra::ncol(projected), byrow = TRUE)
  map <- ggplot2::ggplot() +
    ggplot2::annotation_raster(pixels, bounds$xmin, bounds$xmax, bounds$ymin, bounds$ymax) +
    ggplot2::geom_sf(data = graticule, colour = "grey55", linewidth = 0.16, alpha = 0.35) +
    ggplot2::geom_sf(data = land, fill = colours[["land"]], colour = "grey25", linewidth = 0.08) +
    ggplot2::geom_sf(data = footprint, colour = "grey50", linewidth = 0.23) +
    ggplot2::coord_sf(crs = sf::st_crs(robinson), default_crs = sf::st_crs(robinson),
                      xlim = frame[c("xmin", "xmax")] + c(-1, 1) * 100000,
                      ylim = frame[c("ymin", "ymax")] + c(-1, 1) * 100000,
                      expand = FALSE, datum = NA) +
    ggplot2::theme_void()
  grid::grobTree(
    grid::grobTree(ggplot2::ggplotGrob(map),
                   vp = grid::viewport(y = 0, height = grid::unit(height, "mm"),
                                       just = "bottom")),
    grid::textGrob(letter, x = grid::unit(2, "mm"), y = grid::unit(height - 4, "mm"),
                   just = "left", gp = grid::gpar(fontsize = 11, fontface = "bold")),
    vp = grid::viewport(x = left, y = bottom, width = width, height = height,
                        default.units = "mm", just = c("left", "bottom"))
  )
}

# --- 5) Label the four classes in panel C and keep areas in the caption -------

labels <- c(thermal_only = "Thermal only", velocity_only = "Velocity only",
            both = "Both fronts", neither = "Neither front")
areas <- areas[match(names(labels), areas$front_zone), ]
key_x <- grid::unit(c(18, 58, 99, 137), "mm")
key <- grid::grobTree(
  grid::rectGrob(x = key_x, y = grid::unit(5, "mm"), width = grid::unit(4, "mm"),
                 height = grid::unit(4, "mm"), gp = grid::gpar(fill = colours[names(labels)],
                                                            col = c(NA, NA, NA, "grey70"))),
  grid::textGrob(labels, x = key_x + grid::unit(3.5, "mm"), y = grid::unit(5, "mm"),
                 just = "left", gp = grid::gpar(fontsize = 9))
)

# Shared cells take the colour of each front in A and B. In C they
# appear only once, in purple. Keep the land mask in all three panels.
thermal <- colours[c("neither", "neither", "thermal_only", "thermal_only", "land")]
velocity <- colours[c("neither", "velocity_only", "neither", "velocity_only", "land")]
grDevices::pdf(NULL)
figure <- grid::grobTree(
  front_panel(thermal, "A", 0, 106, 88, 45),
  front_panel(velocity, "B", 92, 106, 88, 45),
  front_panel(colours, "C", 0, 10, 180, 92),
  key
)
invisible(grDevices::dev.off())
save_paper_figure(figure, outdir, "figure_s1", height = 152)

# --- 6) Keep the native area rows and input identities with the figure --------

write.csv(areas, file.path(outdir, "figure_s1_data.csv"), row.names = FALSE)
files <- c(spatial, inventory, overlap, "scripts/pipeline/plot_figure_s1.R",
           "R/front_overlap.R", "R/exposure_grid.R", "R/roadmap_analysis.R",
           "R/recorded_inputs.R", "R/paper_figures.R")
hashes <- vapply(files, digest::digest, character(1), algo = "sha256", file = TRUE,
                 serialize = FALSE, USE.NAMES = FALSE)
# Retain the recorded locations when a copy of the pilot inputs was used.
files[1:2] <- inputs$path[match(basename(spatial), basename(inputs$path))]
write.csv(data.frame(path = files, sha256 = hashes),
          file.path(outdir, "input_files.csv"), row.names = FALSE)
writeLines(c(
  "Reference masks: fronts-analysis-pilot-acfe337, as used by Figure 1.",
  "Ocean areas: native 0.05-degree grid from fronts-analysis-106-f0cd107.",
  "A and B include shared cells. Panel C counts each ocean cell once.",
  "Display: 10 km Robinson grid, nearest neighbour, centred on 0 degrees.",
  "Export: 180 x 152 mm, Cairo PDF and 300 dpi PNG.",
  "", trimws(capture.output(sessionInfo()), which = "right"),
  paste(names(sf::sf_extSoftVersion()), sf::sf_extSoftVersion(), collapse = ", ")
), file.path(outdir, "settings.txt"))
message("Wrote Figure S1 and its supporting tables to ", outdir)
