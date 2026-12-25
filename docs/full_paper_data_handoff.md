# Full-paper data handoff

## 1. Identify the species batch

The data-prep repository prepares fishing effort and ranges. The analysis
repository reads the completed maps, prepares the front and ocean masks
and produces the manuscript results. The full run
`fronts-analysis-106-1237b03` used data-prep revision `1024f78` and
analysis revision `1237b03`. See the [Step 06 settings](../outputs/provenance/fronts-analysis-106-1237b03/exposure/settings.txt).

| GRIT input | Recorded location |
| --- | --- |
| Species maps and `species_gfw_overlap_manifest.csv` | `/home/sandbox-sparc/fronts-threatened-megafauna-data-prep/outputs/species_gfw_overlap/` |
| Front and ocean masks, land and outlines | `/home/sandbox-sparc/fronts-threatened-megafauna-data/runs/fronts-analysis-pilot-acfe337/fronts/` |
| Completed analysis | `/home/sandbox-sparc/fronts-threatened-megafauna-data/runs/fronts-analysis-106-1237b03/` |

Step 06 read the run’s `overlap/` directory. The data-prep directory above
holds the same 106 GeoTIFFs and manifest after verification. AquaX cells
require `Current > 0`. The BirdLife polygons and gear assignments are
unchanged. See `docs/species-gfw-overlap.md` in the data-prep checkout
for the native-grid review.

## 2. Check the cohort

The [saved manifest](../outputs/provenance/fronts-analysis-106-1237b03/exposure/species_manifest.csv)
keeps all 107 workbook rows. The [species QC table](../outputs/tables/qc/species_exposure_qc.csv)
covers the 106 completed maps on the native grid before the ocean mask.

| Range source | Completed maps | Positive recorded effort | Zero positive effort | Pending range |
| --- | ---: | ---: | ---: | ---: |
| AquaX | 66 | 65 | 1 | 1 |
| BirdLife | 40 | 37 | 3 | 0 |
| Total | 106 | 102 | 4 | 1 |

The Australian Sea Lion (*Neophoca cinerea*) is the pending species.
Craveri’s Murrelet, Rough-faced Shag, Galapagos Penguin and Galápagos
Fur Seal all have maps. Their assigned gears have no positive recorded
hours within those ranges for GFW `v20261019`, January 2016 through
December 2025. All four remain in the analysis.

## 3. Match files to the run

The native review matched all 106 maps to the source ranges and 383
species–gear assignments. Exact zeros in 29 AquaX models removed
9,199,175 species–cell combinations, including 3,722,118 with positive
effort across 27 species. These counts precede the ocean mask. A grid
cell can contribute to several species. The [fixed-cutoff comparison](exposure_thresholds.md)
separates this change from the new Figure 1 cutoff.

The [Step 06 input inventory](../outputs/provenance/fronts-analysis-106-1237b03/exposure/input_files.csv)
records the original manifest and all 106 GeoTIFFs. The SHA-256 for
`species_gfw_overlap_manifest.csv` in the data-prep directory is

```text
0b3b3f7e399e4415ece144e249632c834721e8997c99304e2ffab776ff3fc580
```

Step 06 reads the manifest as text and writes a new CSV named
`species_manifest.csv`. Use the [checkout checksums](../outputs/provenance/fronts-analysis-106-1237b03/SHA256SUMS)
for this saved copy. The [table inputs](../outputs/provenance/fronts-analysis-106-1237b03/tables/input_files.csv)
and [figure inputs](../outputs/provenance/fronts-analysis-106-1237b03/figure/input_files.csv)
identify the same exposure and mask rasters. Step 09 also needs the
prepared outlines and land geometry from the pilot directory.

## 4. Distinguish the working batch from a formal release

The [GRIT launchers](roadmap-analysis-on-grit.md) take explicit paths.
The [release configuration](../config/data-release.env) reserves the
release ID and the SHA-256 of `analysis_ready_manifest.csv` for a future
validated release under `ROADMAP_DATA_ROOT/releases/<release-id>/`.
Both values remain empty. The species manifest and the 36-product GFW
inventory serve different purposes from that release manifest.
