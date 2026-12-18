# ==============================================================================
# Ocean Fronts Roadmap | Shared analysis inputs and run records
# ==============================================================================

# --- 1) Validate stage arguments and grid --------------------------------------

#' Read the positional arguments for a pipeline stage
#' @param usage Argument names shown in the usage message.
#' @param required Number of required arguments.
#' @return A character vector. The first argument is an empty output directory.
roadmap_args <- function(usage, required = length(usage)) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) < required || length(args) > length(usage)) {
    stop("Usage: Rscript ", sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)),
         " ", paste(usage, collapse = " "), call. = FALSE)
  }
  output_dir <- args[[1]]
  if (!dir.exists(output_dir) ||
      length(list.files(output_dir, all.files = TRUE, no.. = TRUE))) {
    stop("Use an existing, empty output directory: ", output_dir)
  }
  terra::terraOptions(memfrac = 0.35)
  args
}

#' Create the common global fishing-effort grid
#' @return An empty 0.05-degree WGS84 SpatRaster.
roadmap_grid <- function() {
  terra::rast(ncols = 7200, nrows = 3600, xmin = -180, xmax = 180,
              ymin = -90, ymax = 90, crs = "EPSG:4326")
}

#' Read and validate a raster on the Roadmap grid
#' @param path Input GeoTIFF.
#' @param layers Expected number of raster layers.
#' @return A file-backed SpatRaster.
roadmap_raster <- function(path, layers = 1L) {
  raster <- terra::rast(path)
  if (terra::nlyr(raster) != layers ||
      !terra::compareGeom(raster, roadmap_grid(), stopOnError = FALSE)) {
    stop("Unexpected Roadmap grid or layer count: ", path)
  }
  raster
}

# --- 2) Record run inputs and settings ------------------------------------------

#' Read a Git revision without changing the checkout
#' @param directory Path inside the relevant checkout.
#' @return The commit hash or a missing value for inputs outside Git.
roadmap_revision <- function(directory) {
  git <- Sys.which("git")
  if (!nzchar(git)) return(NA_character_)
  rev <- suppressWarnings(system2(git, c("-C", shQuote(directory), "rev-parse", "HEAD"),
                                 stdout = TRUE, stderr = FALSE))
  if (length(rev) == 1L && grepl("^[a-f0-9]{40}$", rev)) rev else NA_character_
}

#' Record input file identities, scientific settings, and software versions
#' @param outdir Stage output directory.
#' @param settings Character vector with one setting per line.
#' @param paths Input paths to inventory.
#' @param hash Whether to hash the input payloads. Large AVISO stacks use their
#'   file inventory and byte sizes.
#' @return Invisibly returns the input inventory.
roadmap_record <- function(outdir, settings, paths, hash = TRUE) {
  paths <- normalizePath(unique(paths), mustWork = TRUE)
  inputs <- data.frame(path = paths, bytes = file.info(paths)$size)
  if (hash) {
    inputs$sha256 <- vapply(paths, function(path) digest::digest(
      path, algo = "sha256", file = TRUE, serialize = FALSE
    ), character(1))
  }
  write.csv(inputs, file.path(outdir, "input_files.csv"), row.names = FALSE)
  writeLines(c(
    paste("Analysis revision:", Sys.getenv("ROADMAP_ANALYSIS_COMMIT",
                                         unset = roadmap_revision("."))),
    settings, "", capture.output(sessionInfo()),
    paste(names(sf::sf_extSoftVersion()), sf::sf_extSoftVersion(), collapse = "; ")
  ), file.path(outdir, "settings.txt"))
  invisible(inputs)
}
