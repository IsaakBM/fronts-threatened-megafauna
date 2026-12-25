# Fronts, Threatened Megafauna, and Fishing Exposure

[![R](https://img.shields.io/badge/R-required-blue.svg)](https://www.r-project.org/)
[![RStudio Project](https://img.shields.io/badge/RStudio-Project-75AADB.svg)](https://posit.co/products/open-source/rstudio/)
[![Lifecycle: research compendium](https://img.shields.io/badge/lifecycle-research%20compendium-orange.svg)](https://www.reproducibilitynetwork.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![DOI: pending](https://img.shields.io/badge/DOI-Zenodo%20pending-lightgrey.svg)](https://zenodo.org/)
![Status](https://img.shields.io/badge/status-paper%20submission%20draft-lightgrey.svg)

This repository contains the R workflow, figures and tables for the full paper.

> *Ocean Fronts Concentrate Fishing Pressure on Threatened Megafauna*  
> Lee Hannah, Sarayu Ramnath, Kylie L. Scales, Vincent Rossi, Ana Sequeira, Tammy E. Davies, Elliott Hazen, Daniel Dunn, Peter I. Miller, Sophie Laran, Valeria Falabella, Lenaya-Aiden Gonzales, Isaac Brito-Morales  
> Prepared for submission to *Proceedings of the National Academy of Sciences* (PNAS).  
> Working repository title: `fronts-threatened-megafauna`

## Full-paper analysis

The [species manifest](outputs/provenance/fronts-analysis-106-1237b03/exposure/species_manifest.csv)
lists 107 species. The data-prep repository supplied 106 maps, covering
66 AquaX species and 40 seabirds with BirdLife ranges. The Australian
Sea Lion is awaiting a range model. We retained all 106 maps, including
four with no positive recorded effort from the assigned gears.

AquaX ranges include only cells with `Current > 0`. The BirdLife ranges
use the original polygons. For each 0.05° cell, we count the species whose mapped range overlaps
positive recorded fishing hours from their assigned gears. The counts
describe potential spatial exposure. See the [manuscript crosswalk](docs/manuscript_crosswalk.md)
for the definitions, denominators and results.

- View [Figure 1](outputs/figures/main/figure_1.png) and the
  [high-exposure comparison](outputs/tables/main/high_exposure_inside_outside_by_lat_band.csv).
- Check the [working inputs](docs/full_paper_data_handoff.md) and
  [reproduce the comparisons from the saved tables](docs/reproducibility_notes.md).
- Preview the [GRIT workflow](docs/roadmap-analysis-on-grit.md) using
  the recorded species batch and front masks. The formal release is pending.

## Workflow map

| Stage | Entry point | Products |
| --- | --- | --- |
| 02. Velocity persistence (optional rebuild) | [FSLE](scripts/pipeline/02_compute_fsle_persistence_global.R) | Daily-quartile persistence rasters and AVISO inventory |
| 03. Front and ocean masks | [Front polygons and analysis masks](scripts/pipeline/03_build_front_hotspot_polygons.R) | Velocity, thermal, union, and ocean masks on the common grid |
| 06. Species exposure | [Count raster](scripts/pipeline/06_count_species_exposure.R) | Positive-hours species counts and per-species checks |
| 07. Front comparisons | [Inside and outside area](scripts/pipeline/07_summarize_inside_outside_area.R) | Global and latitude-band tables with ocean-only denominators |
| 09. Manuscript figure | [Figure 1](scripts/pipeline/09_plot_main_figure.R) | Robinson map from the same exposure and front classifications |

The [Brief Report archive](archive/brief_report/README.md) preserves the
earlier scripts from `gfw_roadmap`. The [baseline record](docs/brief_report_baseline.md)
documents the earlier files and area denominator.

## Repository Layout

```text
fronts-threatened-megafauna/
  README.md
  fronts-threatened-megafauna.Rproj
  LICENSE
  .gitignore
  R/                              # Active analysis functions
  scripts/
    pipeline/                     # Five numbered R entry points
    runners/                      # GRIT launchers that default to dry runs
    slurm/                        # Workers for the active stages
  config/                         # Future data release pin
  archive/
    brief_report/                 # Superseded analysis, workers, and helpers
    bioregional_front_persistence/ # Historical Longhurst trial
  data/
    raw/                          # Metadata, placeholders, and access notes only
    processed/                    # Small derived products or documented placeholders
  outputs/
    figures/                      # Full-paper figures
    tables/                       # Full-paper summaries and species QC
    exposure/                     # Full-paper exposure raster
    fronts/                       # Verified polygons and FSLE persistence
    boundaries/                   # Longhurst trial inputs
    provenance/                   # Settings, input inventories, checksums
    brief_report/                 # Historical figures, tables, and exposure
  docs/                           # Reproducibility and provenance documentation
  manuscript/                     # Manuscript metadata and repo crosswalk only
```

The working manuscript `.docx` is intentionally not included. See
`manuscript/README.md` for manuscript linkage notes.

## Data Availability and Restrictions

### Included manuscript-linked derived products

The checkout holds the [full-paper outputs](outputs/README.md), the verified
velocity and thermal front products, and the [Brief Report reference
assets](docs/brief_report_baseline.md). Full-paper figures and summaries are in
`outputs/figures/main/` and `outputs/tables/main/`. The Brief Report copies live
under `outputs/brief_report/`. Complete runs remain in shared GRIT storage.

### Non-redistributable source data

Thermal front climatology inputs are not redistributed in this repository.
Access requires permission from:

**Peter Miller**  
Plymouth Marine Laboratory  
PIM@pml.ac.uk

### External inputs

The source GFW Parquet, AquaX models, BirdLife polygons, individual
species maps and raw AVISO stacks are held outside this repository.
The [data sources](docs/data_sources.md) identify the versions, locations
and access contacts. The [raw data directory](data/raw/README.md) contains
metadata and access notes.

## Documentation Index

- [Workflow overview](docs/workflow_overview.md)
- [Scripts and GRIT launchers](docs/script_inventory.md)
- [Data sources and access](docs/data_sources.md)
- [Full-paper data handoff](docs/full_paper_data_handoff.md)
- [Reproducibility notes](docs/reproducibility_notes.md)
- [Known issues and assumptions](docs/known_issues_and_assumptions.md)
- [Manuscript crosswalk](docs/manuscript_crosswalk.md)
- [Brief Report baseline](docs/brief_report_baseline.md)

## Code and Data Availability Statement Draft

The curated R workflow, plotting scripts, and reproducibility documentation for
this study are available in this repository. Some raw inputs and large
intermediate products are not redistributed here because of third-party access
restrictions, file size, or both. In particular, thermal front climatology
source data belong to Peter Miller and require permission for access. Large raw
and intermediate raster products are documented in the repository but excluded
from version control. Reproduction therefore depends on obtaining the external
source datasets described in the [data sources](docs/data_sources.md).

## License

Code and documentation are released under the MIT License. Data products may
be subject to their original provider terms and restrictions.
