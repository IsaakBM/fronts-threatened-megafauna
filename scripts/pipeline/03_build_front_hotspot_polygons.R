#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Prepare front polygons and ocean masks
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Align the two persistent front definitions and the coastline to the
#    0.05-degree grid shared by the area summaries and Figure 1.
#
#  Inputs
#    Velocity   Reference RDS polygon or upper-quartile FSLE persistence TIFF
#    Thermal    Reference RDS polygon or Peter Miller's median39 NetCDF
#    Land       naturalearth, an RDS geometry or a vector file readable by sf
#
#  Outputs
#    front_masks.tif with velocity, thermal, union and ocean layers
#    velocity_fronts.rds, thermal_fronts.rds and land.rds for plotting
#    front_mask_qc.csv, input_files.csv and settings.txt
#
#  Preview from the repository root (see docs/roadmap-analysis-on-grit.md)
#    velocity=outputs/fronts/velocity/polygons/fsle_quartiles_1994_2022_Q3_pct_cut50.rds
#    thermal=outputs/fronts/thermal/polygons/thermal_front_persistence_q75_data_median39.rds
#    DRY_RUN=1 bash scripts/runners/run_03_build_front_hotspot_polygons.sh \
#      "$run_dir/fronts" "$velocity" "$thermal" naturalearth --verify-archive
# ==============================================================================

suppressPackageStartupMessages(library(terra))
source("R/roadmap_analysis.R")
source("R/front_hotspot_polygons.R")

# --- 1) Resolve the three spatial inputs and the optional archive check -------

args <- roadmap_args(c("OUTPUT_DIR", "VELOCITY_RDS_OR_Q3_TIF",
                       "THERMAL_RDS_OR_MEDIAN39_NC", "LAND_FILE_OR_naturalearth",
                       "[--verify-archive]"), 4L)
if (length(args) == 5L && args[[5]] != "--verify-archive") stop("Expected --verify-archive.")

sf::sf_use_s2(FALSE)
outdir <- args[[1]]
velocity_path <- args[[2]]
thermal_path <- args[[3]]
land_path <- args[[4]]

# --- 2) Read the coastline and align its coordinates to WGS84 -----------------

# The reference run uses the medium-resolution Natural Earth countries.
# Supplying the saved land geometry allows the same coastline to be reused.
land <- if (land_path == "naturalearth") {
  rnaturalearth::ne_countries(scale = "medium", returnclass = "sf")
} else if (grepl("[.]rds$", land_path, ignore.case = TRUE)) {
  readRDS(land_path)
} else {
  sf::st_read(land_path, quiet = TRUE)
}
land <- sf::st_transform(land, 4326)

# --- 3) Reuse reference polygons or apply thresholds on the native grids ------

# RDS inputs already contain the selected polygons. For a velocity raster,
# retain cells above 50% persistence in the daily upper FSLE quartile.
velocity <- if (grepl("[.]rds$", velocity_path, ignore.case = TRUE)) {
  readRDS(velocity_path)
} else {
  make_front_polygon(
    velocity_path,
    cutoff = 50, cutoff_type = "absolute",
    outdir = outdir, outfile = "velocity_fronts"
  )$sf
}

# For median39, calculate Q75 across positive persistence values. Retain
# patches of at least 20 native cells using eight-neighbor connectivity.
thermal <- if (grepl("[.]rds$", thermal_path, ignore.case = TRUE)) {
  readRDS(thermal_path)
} else {
  make_front_polygon(
    thermal_path,
    cutoff = 0.75, cutoff_type = "quantile",
    outdir = outdir, outfile = "thermal_fronts",
    remove_small_patches = TRUE, min_patch_cells = 20
  )$sf
}

# --- 4) Classify front membership and ocean area on the common grid -----------

grid <- roadmap_grid()

# Front membership follows the cell center. For the ocean denominator,
# exclude every cell touched by land, including partial coastal cells.
velocity_mask <- !is.na(terra::rasterize(terra::vect(velocity), grid, field = 1))
thermal_mask <- !is.na(terra::rasterize(terra::vect(thermal), grid, field = 1))
land_mask <- !is.na(terra::rasterize(terra::vect(land), grid, field = 1, touches = TRUE))

# Count overlapping fronts once in the union. Keep the ocean mask separate
# so Steps 07 and 09 can apply the same land exclusion to every definition.
masks <- c(velocity_mask, thermal_mask, velocity_mask | thermal_mask, !land_mask)
names(masks) <- c("velocity", "thermal", "union", "ocean")

# --- 5) Compare the two individual front masks with the archived polygons -----

# With --verify-archive, require cell-by-cell agreement. Equal cell counts
# alone could conceal a shift in the location of a front.
archive <- c(
  "outputs/fronts/velocity/polygons/fsle_quartiles_1994_2022_Q3_pct_cut50.rds",
  "outputs/fronts/thermal/polygons/thermal_front_persistence_q75_data_median39.rds"
)

qc <- data.frame(mask = names(masks), cells = terra::global(masks, "sum")[[1]],
                 differing_archive_cells = NA_real_)

if (length(args) == 5L) {
  for (i in seq_along(archive)) {
    reference <- terra::rasterize(terra::vect(readRDS(archive[[i]])), grid, field = 1)
    qc$differing_archive_cells[[i]] <- terra::global(
      masks[[i]] != !is.na(reference), "sum"
    )[[1]]
  }
  if (any(qc$differing_archive_cells[1:2] != 0)) stop("Front masks differ from the archive.")
}

# --- 6) Save aligned masks, plotting geometries and verification results ------

terra::writeRaster(masks, file.path(outdir, "front_masks.tif"), datatype = "INT1U")
saveRDS(velocity, file.path(outdir, "velocity_fronts.rds"))
saveRDS(thermal, file.path(outdir, "thermal_fronts.rds"))
saveRDS(land, file.path(outdir, "land.rds"))
write.csv(qc, file.path(outdir, "front_mask_qc.csv"), row.names = FALSE)

roadmap_record(outdir, c(
  "Velocity: daily upper-quartile persistence strictly above 50%.",
  "Thermal: Peter Miller median39, strict positive-value Q75 threshold, minimum 20 native cells, eight-neighbor patches.",
  "Fronts are assigned by cell center. Land is assigned to every touched cell.",
  paste("Land source:", if (land_path == "naturalearth") {
    paste("Natural Earth medium, rnaturalearthdata", utils::packageVersion("rnaturalearthdata"))
  } else land_path)
), c(velocity_path, thermal_path, if (land_path != "naturalearth") land_path,
     if (length(args) == 5L) archive))
