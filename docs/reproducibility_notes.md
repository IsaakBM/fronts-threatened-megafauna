# Reproducibility notes

The [GRIT run guide](roadmap-analysis-on-grit.md) describes the complete R
workflow. Each stage records the analysis revision, input inventory, scientific
settings, and software versions. The masks, exposure, tables, and figure stages
also record input SHA-256 hashes. The AVISO rebuild records stack names, sizes,
and daily-layer counts.

The tracked polygons are the reference inputs for the main analysis. The
archived Q3 raster supports rebuilding the velocity mask. Rebuilding raw FSLE
or Peter Miller's thermal polygon requires the upstream data listed in
[Data sources](data_sources.md). Running exposure requires the verified maps
and species manifest described in the [data handoff](full_paper_data_handoff.md).
Controlled and oversized upstream inputs live in shared storage.

The [Brief Report baseline](brief_report_baseline.md) records the historical
revisions and checksums for comparisons with the full paper. The historical
count raster, table, workbook, and figures remain at their recorded locations.
