# ==============================================================================
#  Ocean Fronts Roadmap | Shared analysis functions
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Check the analysis grid, record inputs and compute the statistics
#    shared by the area summaries and Figure 1.
#
#  Use
#    Source this file from the repository root with source("R/roadmap_analysis.R").
#    Each pipeline stage supplies its own positional arguments and input paths.
#
#  Outputs
#    roadmap_record() writes input_files.csv and settings.txt in the stage
#    directory. The calling scripts write the rasters, tables and figures.
# ==============================================================================

# --- 1) Validate stage arguments and the 0.05-degree grid ---------------------

#' Read the positional arguments for a pipeline stage
#'
#' For a direct R run, create an empty output directory before starting.
#' On GRIT the shared worker creates a temporary stage directory and moves
#' it to the requested destination after the R script succeeds.
#'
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
  # Use the same global extent and cell origins as the per-gear GFW rasters.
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

# --- 2) Record the input files, analysis settings and software versions -------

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
#'
#' Prefer the revision recorded by the job runner. For direct R calls,
#' use the revision of the checkout in the current working directory.
#'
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
  if (nzchar(Sys.getenv("ROADMAP_RUN_DIR"))) {
    source("R/recorded_inputs.R", local = TRUE)
    seal_stage(outdir)
  }
  invisible(inputs)
}

# --- 3) Calculate the common class boundaries for Steps 07 and 09 -------------

#' Compute quartile breaks for positive counts on the native ocean grid
#'
#' Each positive cell contributes one observation to the global distribution.
#' Step 07 uses the fourth break to define high exposure. Step 09 uses all
#' distinct breaks for both map legends.
#'
#' @param ocean_exposure A raster with positive exposed-species counts and NoData
#'   elsewhere.
#' @return The five type-7 quantiles before removing ties, or missing values
#'   when the raster has no positive cells.
roadmap_exposure_quantiles <- function(ocean_exposure) {
  values <- terra::freq(ocean_exposure)
  if (is.null(values) || !nrow(values)) return(rep(NA_real_, 5L))
  values <- values[order(values$value), ]

  # Locate the two ranks bracketing each type-7 quantile in the cumulative
  # frequency table. This avoids expanding a vector of all positive cells.
  positions <- 1 + (sum(values$count) - 1) * seq(0, 1, 0.25)
  cumulative <- cumsum(values$count)
  lower <- values$value[findInterval(floor(positions) - 1, cumulative) + 1L]
  upper <- values$value[findInterval(ceiling(positions) - 1, cumulative) + 1L]

  # Interpolate between ranks using the fractional part of each position.
  lower + (positions %% 1) * (upper - lower)
}

# --- 4) Pair inside and outside rows and compare coverage and mean richness ---

#' Pair the inside and outside rows of an area summary
#' @param summary Area summary with front, band, and zone columns.
#' @return A list containing the inside and matched outside rows.
roadmap_zone_pairs <- function(summary) {
  keys <- c("front", "band", "zone")
  if (!all(keys %in% names(summary)) || anyNA(summary[keys]) ||
      any(!summary$zone %in% c("inside", "outside"))) {
    stop("Expected area summaries with front, latitude band, and inside/outside zone.")
  }

  # Match by front definition and latitude band so row order cannot
  # change the pair of denominators used in a comparison.
  inside <- summary[summary$zone == "inside", ]
  outside <- summary[summary$zone == "outside", ]
  inside_key <- paste(inside$front, inside$band)
  outside_key <- paste(outside$front, outside$band)

  if (!length(inside_key) || anyDuplicated(inside_key) || anyDuplicated(outside_key) ||
      !setequal(inside_key, outside_key)) {
    stop("Expected one inside and one outside row per front and latitude band.")
  }
  list(inside = inside, outside = outside[match(inside_key, outside_key), ])
}

#' Compare exposure inside and outside each front definition and latitude band
#' @param summary Area summary with one inside and one outside row for each
#'   front definition and band.
#' @return One row per comparison, with ratios using outside as the denominator.
#'   A zero or missing outside value yields a missing ratio and percent change.
roadmap_exposure_ratios <- function(summary) {
  required <- c("area_km2", "proportion_ocean_area_exposed",
                "area_weighted_mean_exposed_species")
  if (!all(required %in% names(summary))) stop("Expected area and exposure statistics.")

  paired <- roadmap_zone_pairs(summary)
  inside <- paired$inside
  outside <- paired$outside

  # Coverage uses ocean area with any exposure. Mean richness uses the
  # sum of species-km². Both have the full zone ocean area as denominator.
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

# --- 5) Compare the prevalence and location of high-exposure area -------------


#' Compare the share of ocean area in the upper exposure class
#'
#' The within-zone percentages describe how much of each zone exceeds the
#' cutoff. The final two columns describe the fraction of all ocean and
#' the fraction of all high-exposure area that lie inside fronts.
#'
#' @param summary Area summary with a high-exposure area total for each zone.
#' @param cutoff Global 75th percentile of positive ocean-cell species counts.
#' @return One row per front definition and latitude band.
roadmap_high_exposure_summary <- function(summary, cutoff) {
  paired <- roadmap_zone_pairs(summary)
  inside <- paired$inside
  outside <- paired$outside

  inside_share <- inside$high_exposure_area_km2 /
    ifelse(inside$area_km2 > 0, inside$area_km2, NA_real_)
  outside_share <- outside$high_exposure_area_km2 /
    ifelse(outside$area_km2 > 0, outside$area_km2, NA_real_)

  # When neither zone reaches the threshold, both shares can be zero.
  # Their ratio and the front share of total high-exposure area are undefined.
  ratio <- inside_share / ifelse(outside_share > 0, outside_share, NA_real_)

  total_area <- inside$area_km2 + outside$area_km2
  total_high_area <- inside$high_exposure_area_km2 + outside$high_exposure_area_km2

  data.frame(
    front_definition = inside$front,
    latitude_band = inside$band,
    upper_quartile_cutoff = cutoff,
    minimum_high_exposure_species = floor(cutoff) + 1,
    inside_ocean_area_km2 = inside$area_km2,
    outside_ocean_area_km2 = outside$area_km2,
    inside_high_exposure_area_km2 = inside$high_exposure_area_km2,
    outside_high_exposure_area_km2 = outside$high_exposure_area_km2,
    inside_ocean_area_high_exposure_pct = 100 * inside_share,
    outside_ocean_area_high_exposure_pct = 100 * outside_share,
    high_exposure_inside_to_outside_ratio = ratio,
    high_exposure_relative_difference_pct = 100 * (ratio - 1),
    share_of_ocean_area_inside_fronts_pct = 100 * inside$area_km2 /
      ifelse(total_area > 0, total_area, NA_real_),
    share_of_high_exposure_area_inside_fronts_pct = 100 * inside$high_exposure_area_km2 /
      ifelse(total_high_area > 0, total_high_area, NA_real_)
  )
}
