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

# --- 3) Summarize inside-to-outside exposure comparisons -------------------------

#' Compare exposure inside and outside each front definition and latitude band
#' @param summary Area summary with one inside and one outside row for each
#'   front definition and band.
#' @return One row per comparison, with ratios using outside as the denominator.
#'   A zero or missing outside value yields a missing ratio and percent change.
roadmap_exposure_ratios <- function(summary) {
  required <- c("front", "band", "zone", "area_km2", "proportion_ocean_area_exposed",
                "area_weighted_mean_exposed_species")
  if (!all(required %in% names(summary)) ||
      anyNA(summary[c("front", "band", "zone")]) ||
      any(!summary$zone %in% c("inside", "outside"))) {
    stop("Expected area summaries with front, latitude band, and inside/outside zone.")
  }
  inside <- summary[summary$zone == "inside", ]
  outside <- summary[summary$zone == "outside", ]
  inside_key <- paste(inside$front, inside$band)
  outside_key <- paste(outside$front, outside$band)
  if (!length(inside_key) || anyDuplicated(inside_key) || anyDuplicated(outside_key) ||
      !setequal(inside_key, outside_key)) {
    stop("Expected one inside and one outside row per front and latitude band.")
  }
  outside <- outside[match(inside_key, outside_key), ]

  area_ratio <- inside$proportion_ocean_area_exposed /
    ifelse(outside$proportion_ocean_area_exposed > 0, outside$proportion_ocean_area_exposed, NA_real_)
  mean_ratio <- inside$area_weighted_mean_exposed_species /
    ifelse(outside$area_weighted_mean_exposed_species > 0,
           outside$area_weighted_mean_exposed_species, NA_real_)

  data.frame(
    front_definition = inside$front,
    latitude_band = inside$band,
    inside_ocean_area_km2 = inside$area_km2,
    outside_ocean_area_km2 = outside$area_km2,
    inside_exposed_ocean_area_pct = 100 * inside$proportion_ocean_area_exposed,
    outside_exposed_ocean_area_pct = 100 * outside$proportion_ocean_area_exposed,
    exposed_ocean_area_inside_to_outside_ratio = area_ratio,
    exposed_ocean_area_relative_difference_pct = 100 * (area_ratio - 1),
    inside_area_weighted_mean_exposed_species = inside$area_weighted_mean_exposed_species,
    outside_area_weighted_mean_exposed_species = outside$area_weighted_mean_exposed_species,
    mean_exposed_species_inside_to_outside_ratio = mean_ratio,
    mean_exposed_species_relative_difference_pct = 100 * (mean_ratio - 1)
  )
}
