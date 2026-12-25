# ==============================================================================
#  Ocean Fronts Roadmap | Shared labels and styles for the paper
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Keep front definitions, latitude bands and zone symbols consistent
#    across new figures. Preserve the existing Figure 1 map and legends.
#
#  Outputs
#    Display labels, a ggplot2 theme and paired PDF and PNG exports.
# ==============================================================================

# --- 1) Use the same names for each comparison across figures and tables ------

front_labels <- c(union = "Combined", velocity = "Velocity", thermal = "Thermal")
band_labels <- c(
  global = "Global", tropics = "Tropics", temperate = "Temperate", polar = "Polar",
  tropics_north = "Northern tropics", tropics_south = "Southern tropics",
  temperate_north = "Northern temperate", temperate_south = "Southern temperate",
  polar_north = "Northern polar", polar_south = "Southern polar"
)
zone_labels <- c(inside = "Inside fronts", outside = "Outside fronts")

# Keep the original outline colours for maps. Use a darker orange on
# white for small marks and distinguish the two zones in greyscale.
front_colours <- c(thermal = "#1874CD", velocity = "#CD2626")
zone_colours <- c(inside = "#B94708", outside = "#494949")
zone_shapes <- c(inside = 16, outside = 1)
zone_lines <- c(inside = "solid", outside = "dashed")

# --- 2) Keep panel letters and axis labels legible at the final size ----------

#' Format a quantitative panel at its intended print size
#' @param size Base type size in points.
#' @return A ggplot2 theme for application to individual panels.
paper_theme <- function(size = 9) {
  ggplot2::theme_classic(base_size = size, base_family = "sans") +
    ggplot2::theme(
      axis.text = ggplot2::element_text(colour = "grey20", size = size - 1),
      axis.line = ggplot2::element_line(linewidth = 0.3, colour = "grey40"),
      axis.ticks = ggplot2::element_line(linewidth = 0.3, colour = "grey40"),
      legend.position = "bottom", legend.title = ggplot2::element_blank(),
      legend.text = ggplot2::element_text(size = size - 1),
      plot.tag = ggplot2::element_text(face = "bold", size = size + 2),
      plot.title = ggplot2::element_text(face = "bold", size = size + 1)
    )
}

# --- 3) Save each figure at the same physical size in both formats ------------

#' Write a vector PDF and a 300 dpi PNG to a new figure directory
#' @param plot Completed ggplot or assembled grid object.
#' @param outdir New directory for this version.
#' @param name Figure basename without an extension.
#' @param height Height in millimetres.
#' @param width Width in millimetres. Default to a double-column figure.
#' @return Paths of the two exported files, invisibly.
save_paper_figure <- function(plot, outdir, name, height, width = 180) {
  stopifnot(length(name) == 1L, grepl("^[a-zA-Z0-9_-]+$", name),
            is.finite(height), height > 0, is.finite(width), width > 0)
  if (!capabilities("cairo")) stop("The PDF and PNG exports require Cairo.")
  if (file.exists(outdir)) stop("Choose a new output directory: ", outdir)
  if (!dir.create(outdir, recursive = TRUE)) stop("Cannot create ", outdir)
  paths <- file.path(outdir, paste0(name, c(".pdf", ".png")))
  ggplot2::ggsave(paths[1], plot = plot, device = grDevices::cairo_pdf,
                  width = width, height = height, units = "mm", bg = "white")
  ggplot2::ggsave(paths[2], plot = plot, device = grDevices::png, type = "cairo",
                  width = width, height = height, units = "mm", dpi = 300, bg = "white")
  invisible(paths)
}
