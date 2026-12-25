#!/usr/bin/env Rscript
# ==============================================================================
#  Ocean Fronts Roadmap | Table S3. Taxonomic group comparisons
#
#  Author: Isaac Brito-Morales
#  Email:  ibrito@conservation.org
#
#  Purpose
#    Keep the maximum count and both threshold rules together for each
#    taxonomic group omitted or analysed alone in Figure S4.
#
#  Inputs
#    Verified Step 11 group comparisons for combined fronts globally.
#
#  Outputs
#    One CSV with the two recorded comparisons side by side.
#    Choose a new file for each version.
#
#  Run from the repository root
#    Rscript --vanilla scripts/pipeline/prepare_table_s3_groups.R outputs/tables/supplement/table_s3_groups.csv
# ==============================================================================

source("R/recorded_inputs.R")
source("R/paper_inputs.R")

# --- 1) Select the ten taxonomic comparisons under each threshold rule --------

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Supply a new CSV file.")
output <- args[1]
if (!nzchar(output) || file.exists(output)) stop("Choose a new output file: ", output)

paths <- paper_inputs()
groups <- read.csv(paths[["groups"]])
groups <- groups[groups$front_definition == "union" & groups$latitude_band == "global" &
                   groups$grouping == "taxonomic_group", ]
taxa <- c("Sharks & Rays", "Seabirds", "Pinnipeds", "Sea Turtles", "Cetacean")
comparisons <- c("omit_group", "group_only")
stopifnot(setequal(groups$member, taxa), setequal(groups$comparison, comparisons),
          setequal(groups$threshold_rule, c("fixed", "cohort")),
          all(table(groups$member, groups$comparison, groups$threshold_rule) == 1))

# --- 2) Pair the saved values in the same order as Figure S4 -----------------

# The number of maps and the highest cell count are shared by both
# rules. Leave the ratio blank when neither zone reaches the minimum.
groups <- groups[order(match(groups$comparison, comparisons), match(groups$member, taxa)), ]
fixed <- groups[groups$threshold_rule == "fixed", ]
cohort <- groups[groups$threshold_rule == "cohort", ]
shared <- c("comparison", "member", "n_species", "maximum_exposed_species")
for (field in shared) stopifnot(identical(fixed[[field]], cohort[[field]]))

values <- data.frame(
  fixed[shared],
  fixed_minimum_species = fixed$minimum_high_exposure_species,
  fixed_inside_pct = fixed$inside_ocean_area_high_exposure_pct,
  fixed_outside_pct = fixed$outside_ocean_area_high_exposure_pct,
  fixed_ratio = fixed$high_exposure_inside_to_outside_ratio,
  cohort_minimum_species = cohort$minimum_high_exposure_species,
  cohort_inside_pct = cohort$inside_ocean_area_high_exposure_pct,
  cohort_outside_pct = cohort$outside_ocean_area_high_exposure_pct,
  cohort_ratio = cohort$high_exposure_inside_to_outside_ratio
)
write.csv(values, output, row.names = FALSE, na = "")
message("Wrote the taxonomic group section of Table S3 to ", output)
