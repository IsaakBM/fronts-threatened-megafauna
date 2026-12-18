#!/usr/bin/env Rscript
# ==============================================================================
# Ocean Fronts Roadmap | Render Figure 1 in Robinson projection
#
# Author: Isaac Brito-Morales
#
# Purpose
#   Plot exposed species in color inside persistent fronts and grayscale outside.
#   Classify cells on the same grid as the analysis before projecting the map.
# ==============================================================================

source("R/roadmap_analysis.R")

# --- 1) Read the exposure and analysis masks ------------------------------------
args <- roadmap_args(c("OUTPUT_DIR", "FRONT_OUTPUT_DIR", "EXPOSURE_OUTPUT_DIR"))
outdir <- args[[1]]
mask_path <- file.path(args[[2]], "front_masks.tif")
exposure_path <- file.path(args[[3]], "species_exposure.tif")
polygon_paths <- file.path(args[[2]], c("velocity_fronts.rds", "thermal_fronts.rds", "land.rds"))
masks <- roadmap_raster(mask_path, 4L)
if (!identical(names(masks), c("velocity", "thermal", "union", "ocean"))) {
  stop("Expected velocity, thermal, union, and ocean mask layers.")
}
exposure <- roadmap_raster(exposure_path)

# --- 2) Set shared quartile breaks and prepare the display raster ----------------
ocean_exposure <- terra::ifel(masks$ocean == 1 & exposure > 0, exposure, NA)
values <- terra::freq(ocean_exposure)
if (is.null(values) || !nrow(values)) stop("There are no exposed ocean cells to plot.")
values <- values[order(values$value), ]
# Compute type-7 quantiles from the frequency table without expanding every cell.
positions <- 1 + (sum(values$count) - 1) * seq(0, 1, 0.25)
cumulative <- cumsum(values$count)
lower <- values$value[findInterval(floor(positions) - 1, cumulative) + 1L]
upper <- values$value[findInterval(ceiling(positions) - 1, cumulative) + 1L]
breaks <- unique(lower + (positions %% 1) * (upper - lower))
classes <- if (length(breaks) == 1L) {
  terra::ifel(!is.na(ocean_exposure), 1, NA)
} else {
  terra::classify(ocean_exposure, cbind(head(breaks, -1), tail(breaks, -1),
                                     seq_len(length(breaks) - 1L)), include.lowest = TRUE)
}
n_classes <- max(1L, length(breaks) - 1L)
display <- terra::crop(classes + masks$union * n_classes,
                       terra::ext(-180, 180, -60, 75))
robinson <- "+proj=robin +lon_0=0 +datum=WGS84 +units=m +no_defs"
projected <- terra::project(display, robinson, method = "near",
                            res = 10000, mask = TRUE)

# --- 3) Prepare display-only outlines and legends --------------------------------

#' Project a set of display outlines after clipping to the map extent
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
  geometry <- suppressMessages(suppressWarnings(sf::st_crop(
    geometry, c(xmin = -180, ymin = -60, xmax = 180, ymax = 75)
  )))
  sf::st_transform(geometry, robinson)
}

sf::sf_use_s2(FALSE)
velocity <- plot_geometry(polygon_paths[[1]], simplify = TRUE)
thermal <- plot_geometry(polygon_paths[[2]], simplify = TRUE)
land <- plot_geometry(polygon_paths[[3]])
bin_labels <- if (length(breaks) == 1L) as.character(breaks) else {
  paste0(c("", rep(">", n_classes - 1L)), format(head(breaks, -1), trim = TRUE),
         "–", format(tail(breaks, -1), trim = TRUE))
}
labels <- c(paste("Outside", bin_labels), paste("Inside", bin_labels))
palette <- c(grDevices::colorRampPalette(c("#f2f2f2", "#adadad"))(n_classes),
             grDevices::colorRampPalette(c("#fff4a3", "#ffbe3b", "#ff7f32", "#d7191c"))(n_classes))
lon <- seq(-180, 180, by = 0.5)
lat <- seq(-60, 75, by = 0.5)
footprint <- sf::st_sfc(sf::st_linestring(rbind(
  cbind(lon, -60), cbind(180, lat), cbind(rev(lon), 75), cbind(-180, rev(lat))
)), crs = 4326)
footprint <- sf::st_transform(footprint, robinson)

# --- 4) Render the publication PNG and record the display settings ---------------
map_colors <- matrix(palette[terra::values(projected)], nrow = terra::nrow(projected),
                     ncol = terra::ncol(projected), byrow = TRUE)
bounds <- terra::ext(projected)
legend_keys <- data.frame(class = factor(seq_along(palette)), x = NA_real_, y = NA_real_)
figure <- ggplot2::ggplot() +
  ggplot2::annotation_raster(map_colors, bounds$xmin, bounds$xmax, bounds$ymin, bounds$ymax) +
  ggplot2::geom_point(data = legend_keys, ggplot2::aes(x, y, fill = class),
                      shape = 22, na.rm = TRUE, show.legend = c(fill = TRUE)) +
  ggplot2::geom_sf(data = velocity, ggplot2::aes(color = "Velocity"), fill = NA,
                   linewidth = 0.3, key_glyph = "path", show.legend = c(colour = TRUE)) +
  ggplot2::geom_sf(data = thermal, ggplot2::aes(color = "Thermal"), fill = NA,
                   linewidth = 0.3, key_glyph = "path", show.legend = c(colour = TRUE)) +
  ggplot2::geom_sf(data = land, fill = "grey20", color = "grey30", linewidth = 0.2) +
  ggplot2::geom_sf(data = footprint, color = "grey50", linewidth = 0.4) +
  ggplot2::coord_sf(crs = sf::st_crs(robinson), default_crs = sf::st_crs(robinson),
                    expand = FALSE, datum = NA) +
  ggplot2::scale_fill_manual(name = "Exposed species", values = palette, labels = labels,
                            drop = FALSE, guide = ggplot2::guide_legend(
                              order = 1, override.aes = list(size = 4)
                            )) +
  ggplot2::scale_color_manual(name = "Persistent fronts",
                              values = c(Thermal = "dodgerblue3", Velocity = "firebrick3"),
                              guide = ggplot2::guide_legend(order = 2)) +
  ggplot2::theme_void() +
  ggplot2::theme(plot.margin = ggplot2::margin(8, 12, 8, 8))
ggplot2::ggsave(file.path(outdir, "figure_1.png"), plot = figure, width = 14, height = 7,
                units = "in", dpi = 300, bg = "white")
roadmap_record(outdir, c(
  "Classification: shared ocean and union masks on the native 0.05-degree grid.",
  paste("Shared quartile breaks from positive ocean cells:", paste(breaks, collapse = ", ")),
  "Display: Robinson projection, nearest-neighbor classes at 10 km, 60 S to 75 N.",
  "Front outlines simplified at 0.2 degrees for display."
), c(mask_path, exposure_path, polygon_paths))
