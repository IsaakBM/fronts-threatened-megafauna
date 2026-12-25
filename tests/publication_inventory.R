# Publication snapshots contain the hashes of the scripts used at the time.
# Compare the archived sources with their Git blobs. Verify all data directly.
verify_publication <- function(paths, hashes, archived = TRUE) {
  code <- endsWith(paths, ".R") & archived
  verify_recorded_files(paths[!code], hashes[!code])
  if (any(code)) {
    copy <- tempfile()
    on.exit(unlink(copy))
    for (i in which(code)) {
      revision <- paste0("d629ca6599d3d34ecc23d1e8cf0cf1b9fd43ca6d:", paths[i])
      stopifnot(system2("git", c("show", shQuote(revision)), stdout = copy) == 0)
      verify_recorded_files(copy, hashes[i])
    }
  }
}

# Regeneration must retain every path and data hash. Only source hashes change.
check_regeneration <- function(saved, work) {
  previous <- read.csv(file.path(saved, "input_files.csv"))
  current <- read.csv(file.path(work, "input_files.csv"))
  stopifnot(identical(previous$path, current$path))
  code <- endsWith(current$path, ".R")
  stopifnot(identical(previous$sha256[!code], current$sha256[!code]))
  verify_recorded_files(current$path[code], current$sha256[code])
}
