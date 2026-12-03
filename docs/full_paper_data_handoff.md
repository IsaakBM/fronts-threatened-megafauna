# Full paper data handoff

The full paper uses a versioned release from the sibling `fronts-threatened-megafauna-data-prep` repository. The legacy [Brief Report baseline](brief_report_baseline.md) is the reference for comparing results.

`.Renviron.example` documents the local data and GRIT paths. The portable release pin in [config/data-release.env](../config/data-release.env) will identify the selected release and the SHA-256 of its `analysis_ready_manifest.csv`. Those values are pending the first validated release.

The analysis will resolve the manifest at `ROADMAP_DATA_ROOT/releases/<release-id>/analysis_ready_manifest.csv`. Manifest rows identify products by `product_id`, with release-relative paths, source versions, date bounds, gear, grid, bytes, and SHA-256. Before a run, verify the manifest checksum and the required product paths and identities. Record the analysis commit and data release with outputs.

The first planned handoff is the GFW `v20261019` per-gear pilot for the 2016–2023 and 2016–2025 windows. GRIT will host the reusable products and intensive jobs. Local copies can stage selected fixtures and results from the same release.
