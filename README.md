# Fronts, Threatened Megafauna, and Fishing Exposure

[![R](https://img.shields.io/badge/R-required-blue.svg)](https://www.r-project.org/)
[![RStudio Project](https://img.shields.io/badge/RStudio-Project-75AADB.svg)](https://posit.co/products/open-source/rstudio/)
[![Lifecycle: research compendium](https://img.shields.io/badge/lifecycle-research%20compendium-orange.svg)](https://www.reproducibilitynetwork.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![DOI: pending](https://img.shields.io/badge/DOI-Zenodo%20pending-lightgrey.svg)](https://zenodo.org/)
[![Status](https://img.shields.io/badge/status-paper%20submission%20draft-lightgrey.svg)]()

This repository contains the curated R code, workflow scripts, output
structure, and reproducibility documentation for the manuscript:

> *Ocean Fronts Concentrate Fishing Pressure on Threatened Megafauna*  
> Lee Hannah, Sarayu Ramnath, Kylie L. Scales, Vincent Rossi, Ana Sequeira, Tammy E. Davies, Elliott Hazen, Daniel Dunn, Peter I. Miller, Sophie Laran, Valeria Falabella, Lenaya-Aiden Gonzales, Isaac Brito-Morales  
> Prepared for submission to *Proceedings of the National Academy of Sciences* (PNAS).  
> Working repository title: `fronts-threatened-megafauna`

This repository contains the active full-paper workflow and selected historical
references curated from `gfw_roadmap`. The [Brief Report archive](archive/brief_report/README.md)
holds the superseded analysis scripts and their helpers.

## Workflow map

The [GRIT run guide](docs/roadmap-analysis-on-grit.md) gives the dry-run
commands for the five full-paper R stages. The current workflow uses the verified species-map batch and
archived front definitions while the formal data release is pending.

| Stage | Entry point | Products |
| --- | --- | --- |
| Raw velocity persistence | [FSLE](scripts/pipeline/02_compute_fsle_persistence_global.R) | Daily-quartile persistence rasters and AVISO inventory |
| Front and ocean masks | [Front polygons and analysis masks](scripts/pipeline/03_build_front_hotspot_polygons.R) | Velocity, thermal, union, and ocean masks on the common grid |
| Species exposure | [Count raster](scripts/pipeline/06_count_species_exposure.R) | Positive-hours species counts and per-species checks |
| Front comparisons | [Inside and outside area](scripts/pipeline/07_summarize_inside_outside_area.R) | Global and latitude-band tables with ocean-only denominators |
| Manuscript figure | [Figure 1](scripts/pipeline/09_plot_main_figure.R) | Robinson map from the same exposure and front classifications |

The [Brief Report baseline](docs/brief_report_baseline.md) records the archived
inputs and results. See the [full-paper data handoff](docs/full_paper_data_handoff.md)
for the release contract.

## Submission Scope

This repository is structured for manuscript review, coauthor inspection, and
future archival. It is not a full raw-data vault.

Important exclusions:

- Peter Miller thermal front climatology source data are **not redistributed**
  here.
- Very large raw inputs and bulky intermediate products are **not tracked**
  here, even where Git LFS might technically be possible.
- Selected historical scripts are preserved under `archive/`. Exploratory code
  and examples remain in the original working repository.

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

### Large raw and intermediate files intentionally excluded

Examples from the source working repository that remain excluded include:

- `data/gfw_data_by_flag_and_gear_v20250820.parquet` (~9.3G)
- `data/iucn_marine_clean_v02.rds` (~7.3G)
- `data/fronts_dynamical/dt_global_allsat_madt_fsle_2019-04.tif` (~2.5G)
- several AquaX SDM files >50M
- many species-specific intermediate `.rds` products

These are excluded by design. See:

- `docs/data_sources.md`
- `docs/reproducibility_notes.md`
- `data/raw/README.md`

## How To Use This Repository

Use the [GRIT run guide](docs/roadmap-analysis-on-grit.md) from the repository
root. The launchers take explicit input and output paths. On GRIT, each new
analysis writes a separate directory under the shared run root.

## Documentation Index

- [Brief Report baseline](docs/brief_report_baseline.md)
- [Full paper data handoff](docs/full_paper_data_handoff.md)
- `docs/workflow_overview.md`: plain-language workflow summary
- `docs/script_inventory.md`: retained script inventory and rationale
- `docs/data_sources.md`: source, owner, access, and exclusion notes
- `docs/reproducibility_notes.md`: what is reproducible directly vs externally
- `docs/known_issues_and_assumptions.md`: inherited caveats and cleanup notes
- `docs/manuscript_crosswalk.md`: manuscript-to-repository linkage

## Code and Data Availability Statement Draft

The curated R workflow, plotting scripts, and reproducibility documentation for
this study are available in this repository. Some raw inputs and large
intermediate products are not redistributed here because of third-party access
restrictions, file size, or both. In particular, thermal front climatology
source data belong to Peter Miller and require permission for access. Large raw
and intermediate raster products are documented in the repository but excluded
from version control. Reproduction therefore depends on obtaining the external
source datasets described in `docs/data_sources.md`.

## License

Code and documentation are released under the MIT License. Data products may
be subject to their original provider terms and restrictions.
