# Full-paper data handoff

## 1. Identify the species batch

The data-prep repository prepares fishing effort and ranges. The analysis
repository reads the completed maps, prepares the front and ocean masks
and produces the manuscript results. The full run
`fronts-analysis-106-f0cd107` used data-prep revision `1249b39` and
analysis revision `f0cd107`. See the [Step 06 settings](../outputs/provenance/fronts-analysis-106-f0cd107/exposure/settings.txt).

| GRIT input | Recorded location |
| --- | --- |
| Species maps and `species_gfw_overlap_manifest.csv` | `/home/sandbox-sparc/fronts-threatened-megafauna-data-prep/outputs/species_gfw_overlap/` |
| Front and ocean masks, land and outlines | `/home/sandbox-sparc/fronts-threatened-megafauna-data/runs/fronts-analysis-pilot-acfe337/fronts/` |
| Completed analysis | `/home/sandbox-sparc/fronts-threatened-megafauna-data/runs/fronts-analysis-106-f0cd107/` |

In data-prep, `--aquax-parquet-all` writes a new batch to
`outputs/species_gfw_overlap_aquax_parquet/`. The reviewed batch used by
Step 06 was in `outputs/species_gfw_overlap/`. The data-prep runner also
uses that destination for its legacy `--all` mode. Check the manifest
before selecting a directory. See `docs/species-gfw-overlap.md` in
`fronts-threatened-megafauna-data-prep` for the preparation and review.

## 2. Check the cohort

The [saved manifest](../outputs/provenance/fronts-analysis-106-f0cd107/exposure/species_manifest.csv)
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

The [Step 06 input inventory](../outputs/provenance/fronts-analysis-106-f0cd107/exposure/input_files.csv)
records the original manifest and all 106 GeoTIFFs. The SHA-256 for
`species_gfw_overlap_manifest.csv` in the data-prep directory is

```text
2222b59065a3cf5a7c92f2b3f0b580bfc9f9825ed1353f6e384e95ad22af9417
```

Step 06 reads the manifest as text and writes a new CSV named
`species_manifest.csv`. Use the [checkout checksums](../outputs/provenance/fronts-analysis-106-f0cd107/SHA256SUMS)
for this saved copy. The [table inputs](../outputs/provenance/fronts-analysis-106-f0cd107/tables/input_files.csv)
and [figure inputs](../outputs/provenance/fronts-analysis-106-f0cd107/figure/input_files.csv)
identify the same exposure and mask rasters. Step 09 also needs the
prepared outlines and land geometry from the pilot directory.

## 4. Distinguish the working batch from a formal release

The [GRIT launchers](roadmap-analysis-on-grit.md) take explicit paths.
The [release configuration](../config/data-release.env) reserves the
release ID and the SHA-256 of `analysis_ready_manifest.csv` for a future
validated release under `ROADMAP_DATA_ROOT/releases/<release-id>/`.
Both values remain empty. The species manifest and the 36-product GFW
inventory serve different purposes from that release manifest.
