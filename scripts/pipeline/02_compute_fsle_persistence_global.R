#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Compute global velocity-front persistence
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Rebuild FSLE persistence from daily absolute values. Step 03 can also
#    use the archived upper-quartile raster or the reference polygon directly.
#
#  Inputs
#    Monthly AVISO GeoTIFF stacks of daily layers. The default window runs
#    from January 1994 through August 2022. Supply both YYYY-MM arguments
#    to select a shorter interval.
#
#  Outputs
#    Three persistence GeoTIFFs ending in _Q1_pct.tif, _Q2_pct.tif and
#    _Q3_pct.tif
#    aviso_months.csv, input_files.csv and settings.txt
#
#  Preview from the repository root (see docs/roadmap-analysis-on-grit.md)
#    aviso_dir=/home/sandbox-sparc/AVISO_monthly_rs
#    DRY_RUN=1 bash scripts/runners/run_02_compute_fsle_persistence_global.sh \
#      "$run_dir/fsle" "$aviso_dir" 2010-01 2010-03
# ==============================================================================

source("R/roadmap_analysis.R")
source("R/fsle_quartiles_global_hpc.R")

# --- 1) Set the inclusive monthly window --------------------------------------

args <- roadmap_args(c("OUTPUT_DIR", "AVISO_DIR", "[FIRST_MONTH]", "[LAST_MONTH]"), 2L)
if (length(args) == 3L) stop("Supply both months as YYYY-MM.")
months <- if (length(args) == 4L) args[3:4] else c("1994-01", "2022-08")
if (any(!grepl("^[0-9]{4}-(0[1-9]|1[0-2])$", months)) || months[[1]] > months[[2]]) {
  stop("Expected an ordered YYYY-MM window.")
}

# --- 2) Match the monthly AVISO stacks to the requested window ----------------

expected <- format(seq(as.Date(paste0(months[[1]], "-01")),
                       as.Date(paste0(months[[2]], "-01")), by = "month"), "%Y-%m")
pattern <- "^dt_global_allsat_madt_fsle_([0-9]{4}-[0-9]{2})[.]tif$"
files <- list.files(args[[2]], pattern, full.names = TRUE)
file_month <- sub(pattern, "\\1", basename(files))
selected <- file_month %in% expected
files <- files[selected]
file_month <- file_month[selected]

if (!length(files) || anyDuplicated(file_month)) {
  stop("Expected one AVISO stack per available month in the selected window.")
}

# The AVISO inventory has a documented gap from June to December 1998.
# Allow those months to be absent and flag any additional gaps. Missing
# stacks supply no daily layers to the persistence denominator.
missing_months <- setdiff(expected, file_month)
known_gaps <- sprintf("1998-%02d", 6:12)
if (length(setdiff(missing_months, known_gaps))) {
  stop("Unexpected missing AVISO stacks: ", paste(setdiff(missing_months, known_gaps),
                                                 collapse = ", "))
}

# --- 3) Check the grid and count daily layers in each selected stack ----------

template <- terra::rast(files[[1]])[[1]]
days <- vapply(files, function(path) {
  raster <- terra::rast(path)
  if (!terra::compareGeom(raster[[1]], template, stopOnError = FALSE)) {
    stop("Unexpected AVISO grid: ", path)
  }
  terra::nlyr(raster)
}, numeric(1))

# --- 4) Compute persistence across the selected monthly stacks ----------------

# Each worker processes one stack at a time. Limit the pool to the
# allocated CPUs and the number of files available in this window.
workers <- as.integer(Sys.getenv("SLURM_CPUS_PER_TASK", unset = "1"))
if (is.na(workers) || workers < 1L) stop("Expected a positive SLURM_CPUS_PER_TASK.")
prefix <- paste0("fsle_quartiles_", months[[1]], "_", months[[2]])
result <- compute_fsle_quartile_persistence(
  fsle_dir = args[[2]],
  outdir = args[[1]],
  prefix = prefix,
  n_cores = min(workers, length(files)),
  fsle_files = files,
  partial_dir = tempfile("fsle-partials-")
)

stopifnot(result$total_days == sum(days))

# --- 5) Record the monthly inventory and the common daily denominator ---------

# For the large AVISO stacks, retain file sizes and layer counts and
# skip the additional full-file read required for SHA-256 checksums.
write.csv(data.frame(month = file_month, file = basename(files), daily_layers = days),
          file.path(args[[1]], "aviso_months.csv"), row.names = FALSE)

roadmap_record(args[[1]], c(
  paste("Requested months:", paste(months, collapse = " through ")),
  paste("Missing months:", paste(missing_months, collapse = ", ")),
  paste("Daily layers used as persistence denominator:", result$total_days),
  "Method: daily global quartiles of absolute FSLE. Q3 is strictly above the 75th percentile."
), files, hash = FALSE)
