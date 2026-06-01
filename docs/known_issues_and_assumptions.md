# Known Issues and Assumptions

This curated compendium intentionally preserves some inherited code behavior
from the working repository rather than silently rewriting methods.

## Current known issues

- Several retained scripts still use absolute HPC paths.
- Output filenames in the working repository evolved across variants and may
  require one final standardization pass before public release.
- Some scripts assume externally generated intermediate products already exist.
- The main figure script has accrued several user-facing toggles for paper
  styling; these should be frozen before archival release.

## Working assumption

The scientific logic in the retained scripts is closer to final than the
repository architecture is. This compendium therefore prioritizes curation and
documentation over algorithmic rewrites.
