# ==============================================================================
#  Ocean Fronts Roadmap | Count and summarize exposure on the native grid
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Count species with positive fishing hours in Step 06. Use the same
#    ocean cells for the quartiles in the area tables and Figure 1.
#
#  Inputs
#    Source R/roadmap_analysis.R for the grid and raster checks. Step 03
#    supplies the front and ocean masks. Step 06 supplies the count raster.
#
#  Outputs
#    Step 06 writes the count GeoTIFF and returns per-species checks.
#    Steps 07 and 09 use the masks and positive counts in memory. Step 07
#    also returns area and richness summaries by front and latitude band.
# ==============================================================================

# --- 1) Count exposed species and retain range diagnostics --------------------

#' Count exposed species in fixed-size row blocks
#'
#' The preparation step has already summed the assigned gears within each
#' species range. In-range zeros include cells without a record for any
#' assigned gear. NoData marks cells outside that species' mapped range.
#'
#' Write the full grid here. Steps 07 and 09 apply the shared ocean mask,
#' so these per-species diagnostics precede the coastal exclusion.
#'
#' @param layers One validated fishing-effort raster per species.
#' @param path Destination GeoTIFF.
#' @return Per-species positive, zero-effort, and outside-range cell counts.
count_exposure <- function(layers, path) {
  stack <- do.call(c, layers)
  output <- roadmap_grid()
  names(output) <- "exposed_species"
  positive <- zero <- numeric(length(layers))

  terra::readStart(stack)
  on.exit(terra::readStop(stack), add = TRUE)
  terra::writeStart(output, path, datatype = "INT2U")
  on.exit(terra::writeStop(output), add = TRUE)

  # Read 32 rows at a time to limit memory use across the species stack.
  # Each matrix row represents one cell and each column represents one species.
  for (row in seq.int(1L, terra::nrow(stack), by = 32L)) {
    nrows <- min(32L, terra::nrow(stack) - row + 1L)
    hours <- terra::readValues(stack, row = row, nrows = nrows, mat = TRUE)
    if (any(is.infinite(hours) | hours < 0, na.rm = TRUE)) {
      stop("The fishing-effort rasters contain invalid hours near row ", row, ".")
    }

    # Column sums feed the species checks. Row sums give the richness map.
    # A cell outside every mapped range receives a count of zero.
    exposed <- hours > 0
    positive <- positive + colSums(exposed, na.rm = TRUE)
    zero <- zero + colSums(hours == 0, na.rm = TRUE)
    terra::writeValues(output, rowSums(exposed, na.rm = TRUE), row, nrows)
  }

  data.frame(
    positive_cells = positive,
    zero_effort_range_cells = zero,
    outside_range_cells = terra::ncell(stack) - positive - zero
  )
}

# --- 2) Check the front layers and select positive ocean cells ----------------

#' Read the four masks prepared by Step 03
#'
#' @param path Path to front_masks.tif.
#' @return The aligned velocity, thermal, union and ocean layers in order.
roadmap_front_masks <- function(path) {
  masks <- roadmap_raster(path, 4L)
  if (!identical(names(masks), c("velocity", "thermal", "union", "ocean"))) {
    stop("Expected velocity, thermal, union, and ocean mask layers.")
  }
  masks
}

#' Select the cells used for the shared exposure quartiles
#'
#' Keep the full count raster for area totals. Only positive ocean cells
#' enter the global distribution used for both the table and the legends.
#'
#' @param exposure Species counts from Step 06.
#' @param masks Checked front and ocean masks from Step 03.
#' @return A SpatRaster with positive ocean counts and NA elsewhere.
roadmap_positive_ocean_exposure <- function(exposure, masks) {
  terra::ifel(masks$ocean == 1 & exposure > 0, exposure, NA)
}

# --- 3) Assign cells to latitude bands and define the pooled regions ----------

#' Group the six latitude bands used for the inside and outside comparisons
#'
#' @param exposure Count raster defining the latitude of each cell center.
#' @return The band ID raster and a named list of IDs for each region.
roadmap_latitude_bands <- function(exposure) {
  # Number the bands from south to north using latitude at each cell center.
  # The global and pooled summaries below reuse these six disjoint bands.
  latitude <- terra::init(exposure, "y")
  band_id <- terra::ifel(
    latitude < -60, 1,
    terra::ifel(
      latitude < -23.5, 2,
      terra::ifel(
        latitude < 0, 3,
        terra::ifel(latitude <= 23.5, 4, terra::ifel(latitude <= 60, 5, 6))
      )
    )
  )

  bands <- list(
    global          = 1:6,
    tropics         = 3:4,
    tropics_north   = 4,
    tropics_south   = 3,
    temperate       = c(2, 5),
    temperate_north = 5,
    temperate_south = 2,
    polar           = c(1, 6),
    polar_north     = 6,
    polar_south     = 1
  )

  list(id = band_id, regions = bands)
}

# --- 4) Sum ocean area and exposed species within each zone -------------------

#' Calculate area and exposed-species richness for one front definition
#'
#' Pool the six base bands by summing their numerators and denominators
#' before division. This gives each square kilometer the same weight.
#'
#' @param front Name of the union, velocity or thermal layer in masks.
#' @param masks Checked front and ocean layers.
#' @param metrics Area, cell counts and species-area totals on the native grid.
#' @param band_id Latitude band assigned to each cell center.
#' @param bands Named list of band IDs to pool for each region.
#' @return A data frame with separate inside and outside rows for each
#'   region. Areas are in km² and species_area_index is in species-km².
summarize_front <- function(front, masks, metrics, band_id, bands) {
  # Each band has two zone IDs. Even IDs identify outside cells and
  # odd IDs identify inside cells. One zonal sum covers all 12 zones.
  zone_id <- band_id * 2 + masks[[front]]
  zones <- terra::zonal(metrics, zone_id, "sum", na.rm = TRUE)
  names(zones)[[1]] <- "zone_id"

  do.call(rbind, lapply(names(bands), function(band) {
    do.call(rbind, lapply(c(1L, 0L), function(inside) {
      rows <- zones$zone_id %in% (bands[[band]] * 2 + inside)
      sums <- colSums(zones[rows, -1, drop = FALSE], na.rm = TRUE)

      # The two richness means share a species-area numerator. The first
      # includes all ocean in the zone. The second conditions on at least
      # one exposed species. A zero denominator leaves the mean undefined.
      data.frame(
        front = front,
        band = band,
        zone = c("outside", "inside")[inside + 1L],
        as.list(sums),
        proportion_ocean_area_exposed = if (sums[["area_km2"]] > 0) {
          sums[["exposed_area_km2"]] / sums[["area_km2"]]
        } else NA_real_,
        area_weighted_mean_exposed_species = if (sums[["area_km2"]] > 0) {
          sums[["species_area_index"]] / sums[["area_km2"]]
        } else NA_real_,
        mean_exposed_species_in_occupied_area = if (sums[["exposed_area_km2"]] > 0) {
          sums[["species_area_index"]] / sums[["exposed_area_km2"]]
        } else NA_real_,
        proportion_ocean_cells_exposed = if (sums[["ocean_cells"]] > 0) {
          sums[["exposed_cells"]] / sums[["ocean_cells"]]
        } else NA_real_
      )
    }))
  }))
}
