# Compare verified nonmissing maps and the complete positive-Current run.
# Usage: ROADMAP_RUN_DIR=/absolute/run Rscript --vanilla \
#   scripts/pipeline/compare_range_rules.R ORIGINAL_OVERLAP_DIR NEW_OUTPUT_DIR
source("R/recorded_inputs.R")
source("R/roadmap_analysis.R")
source("R/paper_inputs.R")

# All retained cells must have the same fishing hours. Count the lost
# positive records per grid cell independently of the two count rasters.
compare_maps <- function(before, after, review, old_count, new_count) {
  lost <- integer(terra::ncell(old_count))
  for (i in seq_along(before)) {
    old <- terra::rast(before[i])
    new <- terra::rast(after[i])
    stopifnot(terra::compareGeom(old_count, old, new), terra::nlyr(old) == 1L, terra::nlyr(new) == 1L)
    a <- terra::values(old, mat = FALSE)
    b <- terra::values(new, mat = FALSE)
    keep <- !is.na(b)
    removed <- which(!is.na(a) & !keep)
    positive <- removed[a[removed] > 0]
    if (!identical(a[keep], b[keep]) || length(removed) != review$removed_cells[i] ||
        length(positive) != review$removed_positive_cells[i] ||
        !isTRUE(all.equal(sum(a[positive]), review$removed_hours[i], tolerance = 1e-8))) {
      stop("Unexpected change in ", basename(before[i]))
    }
    lost[positive] <- lost[positive] + 1L
  }
  delta <- terra::values(old_count, mat = FALSE) - terra::values(new_count, mat = FALSE)
  stopifnot(all(delta == lost))
  terra::setValues(old_count, lost)
}

# Join by scientific keys, never by file order. Keep undefined contrasts blank.
changes <- function(before, after, keys, fields) {
  key <- function(x) do.call(paste, c(x[keys], sep = "\r"))
  left <- key(before)
  right <- key(after)
  stopifnot(!anyDuplicated(left), !anyDuplicated(right), setequal(left, right))
  after <- after[match(left, right), ]
  out <- before[keys]
  for (field in fields) {
    stopifnot(field %in% names(before), field %in% names(after))
    out[[paste0(field, "_original")]] <- before[[field]]
    out[[paste0(field, "_corrected")]] <- after[[field]]
    out[[paste0(field, "_change")]] <- after[[field]] - before[[field]]
  }
  out
}

# Counts above a run's maximum have zero qualifying area and no ratio.
extend_thresholds <- function(x, maximum) {
  last <- max(x$minimum_exposed_species)
  if (last >= maximum) return(x)
  extra <- x[x$minimum_exposed_species == last, ]
  extra[c("inside_cells", "outside_cells", "inside_area_km2", "outside_area_km2",
          "inside_pct", "outside_pct", "difference_pp")] <- 0
  extra[c("inside_to_outside_ratio", "relative_difference_pct")] <- NA_real_
  extra$figure_1_upper_class <- FALSE
  extra <- extra[rep(seq_len(nrow(extra)), each = maximum - last), ]
  extra$minimum_exposed_species <- rep(seq.int(last + 1L, maximum), length.out = nrow(extra))
  rbind(x, extra)
}

compare_tables <- function(before, after, historical) {
  read_pair <- function(name) list(read.csv(before[[name]]), read.csv(after[[name]]))
  products <- list()
  geography <- c("front_definition", "latitude_band")
  contrast <- c("inside", "outside", "inside_to_outside_ratio")
  high <- c("minimum_high_exposure_species", "inside_ocean_area_high_exposure_pct",
            "outside_ocean_area_high_exposure_pct", "high_exposure_inside_to_outside_ratio")
  compare <- function(name, keys, fields) {
    pair <- read_pair(name)
    changes(pair[[1]], pair[[2]], keys, fields)
  }
  products$area <- compare("area", c("front", "band", "zone"),
                           c("ocean_cells", "area_km2", "exposed_cells", "exposed_area_km2", "species_area_index"))
  stopifnot(all(products$area$ocean_cells_change == 0), all(abs(products$area$area_km2_change) < 0.001),
            all(products$area$exposed_cells_change <= 0))
  products$regions <- compare("regions", geography, setdiff(names(read.csv(before["regions"])), geography))
  products$weighted <- compare("weighted", geography, c("upper_quartile_cutoff", high))
  products$standardization <- compare("standardization", c("front_definition", "scheme", "metric"), contrast)
  products$regional_omissions <- compare("regional_omissions", c("front_definition", "omitted_region"), high)
  products$species_fronts <- compare("pairs", c("front_definition", "scientific_name", "taxonomic_group"),
                                     c("inside_range_km2", "outside_range_km2", "inside_exposed_km2",
                                       "outside_exposed_km2", "inside_pct", "outside_pct", "difference_pp"))
  products$taxa <- compare("taxa", c("front_definition", "taxonomic_group"),
                           c("paired", "unpaired", "higher_inside", "higher_outside", "equal",
                             "zero_effort_in_ocean", "median_difference_pp"))
  keys <- c(geography, "comparison", "grouping", "member", "threshold_rule")
  fields <- c("maximum_exposed_species", "cohort_q75", high)
  sensitivity <- lapply(c("full", "groups", "omissions"), function(name) read_pair(name))
  select <- function(i) do.call(rbind, lapply(sensitivity, function(x) x[[i]][c(keys, fields)]))
  previous <- select(1)
  products$membership <- changes(previous, select(2), keys, fields)
  fixed <- previous[previous$threshold_rule == "fixed", ]
  stopifnot(all(fixed$minimum_high_exposure_species == 24))
  common <- read.csv(historical)
  stopifnot(all(common$threshold_rule == "historical_24"), all(common$minimum_high_exposure_species == 24))
  products$membership_24 <- changes(fixed, common, setdiff(keys, "threshold_rule"), fields)

  curves <- read_pair("thresholds")
  maximum <- max(24L, curves[[1]]$minimum_exposed_species, curves[[2]]$minimum_exposed_species)
  curves <- lapply(curves, extend_thresholds, maximum)
  products$thresholds <- changes(curves[[1]], curves[[2]], c(geography, "minimum_exposed_species"),
                                 c("inside_cells", "outside_cells", "inside_area_km2", "outside_area_km2",
                                   "inside_pct", "outside_pct", "difference_pp", "inside_to_outside_ratio"))
  stopifnot(all(products$thresholds$inside_cells_change <= 0),
            all(products$thresholds$outside_cells_change <= 0))
  products
}

compare_run <- function(args) {
  if (!active_run || length(args) != 2L || file.exists(args[2])) {
    stop("Set ROADMAP_RUN_DIR and supply the original overlap directory and a new comparison directory.")
  }
  before <- paper_inputs(archived = TRUE)
  old <- read.csv(before["qc"])
  if (any(old$aquax_range_rule == "positive", na.rm = TRUE)) {
    stop("Run the historical comparison from analysis revision 1237b03 with the original maps.")
  }
  after <- paper_inputs(TRUE)
  new <- read.csv(after["qc"])
  files <- old$output_filename
  stopifnot(length(files) == 106, identical(files, new$output_filename),
            identical(old$scientific_name, new$scientific_name), identical(old$gears, new$gears),
            all(new$aquax_range_rule[new$range_source == "AquaX"] == "positive"))
  maps <- c(analysis_inputs("maps", archived = TRUE), analysis_inputs("maps"))
  hashes <- lapply(maps, function(path) {
    index <- read.csv(path)
    stopifnot(!anyDuplicated(basename(index$path)))
    index$sha256[match(files, basename(index$path))]
  })
  original <- file.path(args[1], files)
  corrected <- file.path(run_dir, "overlap", files)
  verify_recorded_files(original, hashes[[1]])
  verify_recorded_files(corrected, hashes[[2]])
  review_file <- file.path(run_dir, "review/species_overlap_review.csv")
  sources <- read.csv(after["sources"])
  verify_recorded_files(review_file, sources$sha256[sources$file == basename(review_file)])
  review <- read.csv(review_file)
  review <- review[match(files, review$output_filename), ]
  stopifnot(identical(review$map_sha256, hashes[[2]]),
            all(review$positive_cells == new$positive_cells),
            all(review$removed_positive_cells == old$positive_cells - new$positive_cells),
            all(review$removed_cells == new$outside_range_cells - old$outside_range_cells),
            all(review$removed_cells[new$range_source == "BirdLife"] == 0))
  old_grid <- "outputs/exposure/species_exposure.tif"
  original_inputs <- read.csv(analysis_inputs("rasters", archived = TRUE))
  verify_recorded_files(old_grid, original_inputs$sha256[basename(original_inputs$path) == basename(old_grid)])
  new_grid <- verify_stage(file.path(run_dir, "exposure/species_exposure.tif"))
  removed <- compare_maps(original, corrected, review, roadmap_raster(old_grid), roadmap_raster(new_grid))

  labels <- read.csv(after["labels"])
  review$taxonomic_group <- labels$taxonomic_group[match(review$scientific_name, labels$scientific_name)]
  review$original_positive_cells <- old$positive_cells
  review$original_range_cells <- old$positive_cells + old$zero_effort_range_cells
  review$original_hours <- review$fishing_hours + review$removed_hours
  totals <- aggregate(cbind(removed_cells, removed_positive_cells, removed_hours,
                            original_range_cells, original_positive_cells, original_hours) ~
                        range_source + taxonomic_group, review, sum)
  products <- list(species = review, groups = totals)
  historical <- verify_stage(file.path(run_dir, "species-sensitivity/historical_24.csv"))
  products <- c(products, compare_tables(before, after, historical))
  if (!dir.create(args[2], recursive = TRUE)) stop("Cannot create comparison directory.")
  for (name in names(products)) {
    write.csv(products[[name]], file.path(args[2], paste0(name, ".csv")), row.names = FALSE, na = "")
  }
  terra::writeRaster(removed, file.path(args[2], "removed_exposure.tif"), datatype = "INT2U")
  roadmap_record(args[2], c(paste("Original:", reference_run), paste("Corrected:", run_id),
                             "Table changes: corrected minus original. Raster: original minus corrected.",
                             "Removed hours and cells are species sums and can include the same grid cell repeatedly."),
                 c(before, after, maps, old_grid, new_grid, review_file, historical))
}

if (sys.nframe() == 0L) compare_run(commandArgs(trailingOnly = TRUE))
