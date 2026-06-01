# Reproducibility Notes

## What is directly reproducible from this compendium

- the curated source code structure
- the analytical script sequence
- the manuscript-facing workflow logic
- the expected directory layout for figures and tables

## What is only partially reproducible without external staging

- GFW aggregation
- FSLE persistence generation
- thermal front polygon generation
- BirdLife and AquaX exposure rasters
- final paper figures and tables

These steps depend on external data that are not bundled here because of file
size, third-party restrictions, or both.

## Why large files are excluded even though LFS exists

Git LFS is not the right default solution for this paper compendium because:

- several core files are in the multi-gigabyte range
- external ownership restrictions still apply
- the goal is reviewable reproducibility, not storage of all upstream assets

This repository should document the workflow and required inputs clearly, while
the full payloads should live in controlled storage or separate archives.
