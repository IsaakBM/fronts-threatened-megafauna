# Workflow Overview

This repository preserves the main paper workflow from `gfw_roadmap` while
excluding exploratory branches and oversized data baggage.

## Analytical sequence

1. Aggregate Global Fishing Watch effort by cell and gear.
2. Build velocity-front persistence products from FSLE.
3. Build front hotspot polygons for velocity and thermal persistence.
4. Generate species-specific fishing exposure rasters for BirdLife and AquaX.
5. Count exposed threatened megafauna species per grid cell.
6. Summarize inside vs outside high front persistence areas.
7. Produce final manuscript figures and tables.

## Scope boundaries

The repository focuses on:

- the paper’s main analytical path
- the main figure family
- manuscript-facing summary tables

It deliberately excludes:

- `legacy/`
- `reprex/`
- exploratory plotting branches
- giant raw and intermediate data payloads
