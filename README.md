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

The repository is intentionally curated from the larger working repository
`gfw_roadmap`. It keeps the core analytical workflow needed for the paper while
excluding exploratory code, legacy scripts, oversized raw inputs, and
non-redistributable source data.

## Purpose

The workflow quantifies where threatened marine megafauna are exposed to
fishing gear and evaluates how that exposure is associated with persistent
thermal and velocity ocean fronts at the global scale.

At a high level, the workflow:

1. Aggregates Global Fishing Watch fishing effort by grid cell and gear.
2. Builds global persistence products for velocity fronts from FSLE.
3. Derives hotspot polygons for velocity and thermal front persistence.
4. Masks fishing effort by threatened megafauna range maps.
5. Counts species exposed to fishing gear per grid cell.
6. Produces summary tables and paper figures comparing exposure inside and
   outside high front persistence areas.

## Submission Scope

This repository is structured for manuscript review, coauthor inspection, and
future archival. It is not a full raw-data vault.

Important exclusions:

- Peter Miller thermal front climatology source data are **not redistributed**
  here.
- Very large raw inputs and bulky intermediate products are **not tracked**
  here, even where Git LFS might technically be possible.
- Legacy, reprex, and exploratory figure-generation scripts from the original
  working repository are intentionally excluded.

## Repository Layout

```text
fronts-threatened-megafauna/
  README.md
  fronts-threatened-megafauna.Rproj
  LICENSE
  .gitignore
  R/                              # Reusable functions curated from gfw_roadmap
  scripts/
    analysis/                     # Thin numbered analysis entrypoints
    slurm/                        # SLURM / cluster runners
  archive/
    bioregional_front_persistence/ # Trial branch not retained in final paper workflow
  data/
    raw/                          # Metadata, placeholders, and access notes only
    processed/                    # Small derived products or documented placeholders
  outputs/
    figures/
      main/
      supplement/
    tables/
      main/
      supplement/
  docs/                           # Reproducibility and provenance documentation
  manuscript/                     # Manuscript metadata and repo crosswalk only
```

The working manuscript `.docx` is intentionally not included. See
`manuscript/README.md` for manuscript linkage notes.

## Core Workflow Included Here

The scripts below were retained because they map to the paper’s main
analytical flow and outputs.

| Step | Script | Main role |
| ---: | --- | --- |
| 1 | `scripts/analysis/01_aggregate_fishing_effort.R` | Aggregate fishing hours by grid cell and gear. |
| 2 | `scripts/analysis/02_compute_fsle_persistence_global.R` | Build global FSLE persistence rasters. |
| 3 | `scripts/analysis/03_build_front_hotspot_polygons.R` | Generate thermal and velocity front hotspot polygons. |
| 4 | `scripts/analysis/04_build_birdlife_fishing_overlap.R` | Build BirdLife-based fishing exposure rasters. |
| 5 | `scripts/analysis/05_build_aquax_fishing_overlap.R` | Build AquaX SDM-based fishing exposure rasters. |
| 6 | `scripts/analysis/06_count_species_exposure.R` | Count exposed species per grid cell across BirdLife and SDM outputs. |
| 7 | `scripts/analysis/07_summarize_inside_outside_area.R` | Produce area-based inside/outside summaries. |
| 8 | `scripts/analysis/08_summarize_latitude_bands.R` | Produce latitude-band summary tables. |
| 9 | `scripts/analysis/09_plot_main_figure.R` | Generate the paper’s main global inside/outside figure. |

For detailed per-file notes, see `docs/script_inventory.md`.

## Data Availability and Restrictions

### Included manuscript-linked derived products

This compendium includes a small set of final manuscript assets and key derived products needed to interpret or reproduce the paper workflow, including:

- final main figures under `outputs/figures/main/`
- final summary tables under `outputs/tables/main/`
- canonical front-polygon products under `outputs/fsle_front_polygons/` and `outputs/thermal_front_polygons/`
- global FSLE persistence rasters under `outputs/fsle_quartiles_global/`
- key species-exposure derivatives such as `outputs/count_per_pixel_birdlife_plus_sdms.tif`
- small metadata files under `data/raw/metadata/`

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
- multiple FSLE-derived rasters in the 80–93M range
- several AquaX SDM files >50M
- many species-specific intermediate `.rds` products

These are excluded by design. See:

- `docs/data_sources.md`
- `docs/reproducibility_notes.md`
- `data/raw/README.md`

## How To Use This Repository

Open `fronts-threatened-megafauna.Rproj` in RStudio and review the scripts in
numeric order. The analysis is designed around project-root execution.

Important: some inherited scripts still contain HPC assumptions and external-data dependencies. These are documented in `docs/known_issues_and_assumptions.md`.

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
