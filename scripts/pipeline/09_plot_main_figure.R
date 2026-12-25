#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Figure 1 in Robinson projection
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Map the number of exposed species per cell. Use the same richness
#    classes inside and outside the union of persistent fronts.
#
#  Inputs
#    Step 03 supplies front_masks.tif, velocity_fronts.rds, thermal_fronts.rds
#    and land.rds. Step 06 supplies species_exposure.tif.
#
#  Outputs
#    Write one PNG per run, plus input_files.csv and settings.txt.
#    Default          figure_1.png              Full globe
#    --crop-poles     figure_1_cropped.png      60°S to 75°N
#    --simplified     figure_1_simplified.png   Full globe without coordinates
#
#  Preview from the repository root (see docs/roadmap-analysis-on-grit.md)
#    DRY_RUN=1 bash scripts/runners/run_09_plot_main_figure.sh \
#      "$run_dir/figure" "$front_dir" "$run_dir/exposure"
# ==============================================================================

source("R/roadmap_analysis.R")
source("R/exposure_grid.R", local = TRUE)

# --- 1) Select the map variant and read the inputs from Steps 03 and 06 -------

args <- roadmap_args(c("OUTPUT_DIR", "FRONT_OUTPUT_DIR", "EXPOSURE_OUTPUT_DIR",
                       "[--crop-poles|--simplified]"), 3L)

variant <- if (length(args) == 4L) args[[4]] else "default"
crop_poles <- variant == "--crop-poles"
simplified <- variant == "--simplified"
if (length(args) == 4L && !crop_poles && !simplified) stop("Expected --crop-poles or --simplified.")

outdir <- args[[1]]
mask_path <- file.path(args[[2]], "front_masks.tif")
exposure_path <- file.path(args[[3]], "species_exposure.tif")
polygon_paths <- file.path(args[[2]], c("velocity_fronts.rds", "thermal_fronts.rds", "land.rds"))

if (nzchar(Sys.getenv("ROADMAP_RUN_DIR"))) {
  source("R/recorded_inputs.R", local = TRUE)
  verify_analysis_grid(exposure_path, c(mask_path, polygon_paths))
}
masks <- roadmap_front_masks(mask_path)
exposure <- roadmap_raster(exposure_path)

# --- 2) Classify exposed-species richness on the native grid ------------------

# Use the same global distribution of positive ocean cells as Step 07.
# Land and zero counts have no richness class. Tied quantiles can reduce
# the number of distinct intervals available for the two legends.
ocean_exposure <- roadmap_positive_ocean_exposure(exposure, masks)
breaks <- unique(roadmap_exposure_quantiles(ocean_exposure))
if (anyNA(breaks)) stop("There are no exposed ocean cells to plot.")

classes <- if (length(breaks) == 1L) {
  terra::ifel(!is.na(ocean_exposure), 1, NA)
} else {
  terra::classify(
    ocean_exposure,
    cbind(head(breaks, -1), tail(breaks, -1), seq_len(length(breaks) - 1L)),
    include.lowest = TRUE
  )
}

# Outside cells index the first half of the palette. Add one full set of
# classes for cells inside either front, including cells in both fronts.
n_classes <- max(1L, length(breaks) - 1L)
display <- classes + masks$union * n_classes

# --- 3) Project the display grid and prepare the front outlines ---------------

# Nearest-neighbor resampling preserves the class IDs. The 10 km raster
# is used only for drawing the map. Area calculations stay on the 0.05° grid.
robinson <- "+proj=robin +lon_0=0 +datum=WGS84 +units=m +no_defs"
projected <- terra::project(display, robinson, method = "near",
                            res = 10000, mask = TRUE)

#' Prepare a set of outlines for the full-globe display
#'
#' Wrap geometries at the date line before projection. The optional
#' simplification uses the geographic coordinates of the front outlines
#' and leaves the original masks and land polygons intact.
#'
#' @param path RDS with geographic features.
#' @param simplify Simplify front outlines in degrees for the display.
#' @return Spatial features in the Robinson projection.
plot_geometry <- function(path, simplify = FALSE) {
  geometry <- sf::st_make_valid(readRDS(path))
  geometry <- sf::st_wrap_dateline(geometry, options = c("WRAPDATELINE=YES",
                                                        "DATELINEOFFSET=180"),
                                  quiet = TRUE)
  if (simplify) {
    geometry <- sf::st_set_crs(geometry, NA)
    geometry <- sf::st_simplify(geometry, dTolerance = 0.2, preserveTopology = TRUE)
    geometry <- sf::st_make_valid(sf::st_set_crs(geometry, 4326))
  }
  sf::st_transform(geometry, robinson)
}

sf::sf_use_s2(FALSE)
velocity <- plot_geometry(polygon_paths[[1]], simplify = TRUE)
thermal <- plot_geometry(polygon_paths[[2]], simplify = TRUE)
land <- plot_geometry(polygon_paths[[3]])

# --- 4) Match the legend labels and colors to the shared richness classes -----

bin_labels <- if (length(breaks) == 1L) as.character(breaks) else {
  # The classes are right-closed. Express each interval as whole counts.
  lower <- c(ceiling(breaks[1]), floor(breaks[-c(1, length(breaks))]) + 1)
  upper <- floor(tail(breaks, -1))
  ifelse(lower == upper, as.character(lower), paste0(lower, "–", upper))
}
inside_palette <- c("#FFF4A3", "#FFBE3B", "#FF7F32", "#D7191C")[seq_len(n_classes)]
outside_palette <- c("#F2F2F2", "#E3E3E3", "#CDCDCD", "#ADADAD")[seq_len(n_classes)]
front_colors <- c(Thermal = "#1874CD", Velocity = "#CD2626")


# --- 5) Draw the global boundary, graticule and longitude labels --------------

# Sample the geographic frame before projection so its edges follow
# the curved Robinson boundary.
lon <- seq(-180, 180, by = 0.5)
lat <- seq(-90, 90, by = 0.5)
footprint <- sf::st_sfc(sf::st_linestring(rbind(
  cbind(lon, -90), cbind(180, lat), cbind(rev(lon), 90), cbind(-180, rev(lat))
)), crs = 4326)
footprint <- sf::st_transform(footprint, robinson)
meridians <- seq(-180, 180, by = 60)
graticule <- sf::st_graticule(lon = meridians, lat = c(-60, 0, 60),
                              crs = sf::st_crs(robinson), margin = 1e-5)
longitude_labels <- c("180°", "120°W", "60°W", "0°", "60°E", "120°E", "180°")

axis_labels <- sf::st_as_sf(data.frame(lon = meridians, lat = -90, label = longitude_labels),
                             coords = c("lon", "lat"), crs = 4326)
axis_labels <- sf::st_transform(axis_labels, robinson)

# --- 6) Build the richness and front legends ----------------------------------


#' Draw a stack of swatches and labels in the right-hand figure column
#' @param title Legend heading.
#' @param labels Swatch labels in display order.
#' @param colors Swatch colors in display order.
#' @param top Position of the top of the legend in inches above the lower edge.
#' @param outlines Draw hollow swatches for front outlines.
#' @return A grid grob.
figure_legend <- function(title, labels, colors, top, outlines = FALSE) {
  key_y <- grid::unit(top - 0.15 - (seq_along(labels) - 0.5) * 0.12, "inches")
  grid::grobTree(
    grid::textGrob(title, x = 0, y = grid::unit(top, "inches"),
                   just = c("left", "top"), gp = grid::gpar(fontsize = 8, fontface = "bold")),
    grid::rectGrob(x = grid::unit(0.0575, "inches"), y = key_y,
                   width = grid::unit(0.115, "inches"), height = grid::unit(0.115, "inches"),
                   gp = if (outlines) grid::gpar(fill = NA, col = colors, lwd = 0.8)
                   else grid::gpar(fill = colors, col = NA)),
    grid::textGrob(labels, x = grid::unit(0.155, "inches"), y = key_y,
                   just = "left", gp = grid::gpar(fontsize = 7))
  )
}

# --- 7) Set the map extent and assemble the selected Figure 1 variant ---------

palette <- c(outside_palette, inside_palette)
map_colors <- matrix(palette[terra::values(projected)], nrow = terra::nrow(projected),
                     ncol = terra::ncol(projected), byrow = TRUE)
bounds <- terra::ext(projected)
frame <- sf::st_bbox(footprint)

# Clip the projected view only. Breaks still come from all positive ocean cells.
view_y <- frame[c("ymin", "ymax")] + c(-730000, 100000)
if (crop_poles) {
  crop_limits <- sf::st_sfc(sf::st_point(c(0, -60)), sf::st_point(c(0, 75)), crs = 4326)
  view_y <- sf::st_coordinates(sf::st_transform(crop_limits, robinson))[, "Y"]
}
figure_height <- if (crop_poles) 2.85 else 3.5
figure_name <- switch(
  variant,
  "--crop-poles" = "figure_1_cropped.png",
  "--simplified" = "figure_1_simplified.png",
  "figure_1.png"
)

if (simplified) view_y <- frame[c("ymin", "ymax")] + c(-100000, 100000)
view_x <- frame[c("xmin", "xmax")] + c(if (simplified) -100000 else -690000, 100000)

map <- ggplot2::ggplot() +
  ggplot2::annotation_raster(map_colors, bounds$xmin, bounds$xmax, bounds$ymin, bounds$ymax) +
  ggplot2::geom_sf(
    data = graticule, color = "#BFBFBF", linewidth = 0.125,
    alpha = if (simplified) 0.32 else 0.8
  ) +
  ggplot2::geom_sf(data = velocity, color = front_colors[["Velocity"]], fill = NA,
                   linewidth = 0.15) +
  ggplot2::geom_sf(data = thermal, color = front_colors[["Thermal"]], fill = NA,
                   linewidth = 0.15) +
  ggplot2::geom_sf(data = land, fill = "grey20", color = "grey30", linewidth = 0.1) +
  ggplot2::geom_sf(data = footprint, color = "grey50", linewidth = 0.375) +
  (if (!crop_poles && !simplified) ggplot2::geom_sf_text(
    data = axis_labels, ggplot2::aes(label = label), nudge_y = -365000,
    size = 2.46, color = "grey30"
  )) +
  (if (!simplified) ggplot2::annotate("text", x = frame[["xmin"]] - 330000, y = 0,
                    label = "0°", size = 2.46, color = "grey30")) +
  ggplot2::coord_sf(crs = sf::st_crs(robinson), default_crs = sf::st_crs(robinson),
                    xlim = view_x,
                    ylim = view_y,
                    expand = FALSE, datum = NA) +
  ggplot2::theme_void()

# Stack the two count legends in descending order above the front outlines.
group_height <- 0.23 + 0.12 * n_classes
legend_top <- figure_height / 2 + group_height + 0.18

grDevices::pdf(NULL)
figure <- grid::grobTree(
  grid::grobTree(ggplot2::ggplotGrob(map),
                 vp = grid::viewport(x = 0, width = 0.90, just = "left")),
  grid::grobTree(
    figure_legend("Inside", rev(bin_labels), rev(inside_palette), legend_top),
    figure_legend("Outside", rev(bin_labels), rev(outside_palette),
                  legend_top - group_height),
    figure_legend("Fronts", names(front_colors), front_colors,
                  legend_top - 2 * group_height, outlines = TRUE),
    vp = grid::viewport(x = 0.907, width = 0.093, just = "left")
  )
)

invisible(grDevices::dev.off())

# --- 8) Export the PNG and record the classification and display settings -----

ggplot2::ggsave(
  file.path(outdir, figure_name),
  plot = figure, width = 7, height = figure_height,
  units = "in", dpi = 600, bg = "white",
  device = grDevices::png, type = "cairo"
)

roadmap_record(outdir, c(
  "Classification: shared ocean and union masks on the native 0.05-degree grid.",
  paste("Shared quartile breaks from positive ocean cells:", paste(breaks, collapse = ", ")),
  paste("Display: Robinson projection,",
        if (crop_poles) "view cropped to 60 S–75 N" else
          if (simplified) "full globe without axis labels, lighter graticules" else
            "full globe",
        "with the archived palettes and compact count keys, nearest-neighbor classes at 10 km."),
  "Export: 7 inches wide at 600 dpi. Labels show integer species counts.",
  "Front outlines simplified at 0.2 degrees for display."
), c(mask_path, exposure_path, polygon_paths))
