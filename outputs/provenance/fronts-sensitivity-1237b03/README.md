# GRIT sensitivity run for the full paper

The [nine tables](../../tables/sensitivity/fronts-sensitivity-1237b03/) and
the four pairs of input inventories and settings are byte copies from
`/home/sandbox-sparc/fronts-threatened-megafauna-data/runs/fronts-analysis-106-1237b03`.
The [checksums](SHA256SUMS) use paths from the analysis repository root.
The copies under the ignored download directory are unnecessary for these checks.

| Step | GRIT job | Records | Output rows |
| --- | ---: | --- | --- |
| 10 | 1370608 | [Thresholds](thresholds/) | 1,320 exact counts and 1,290 cumulative thresholds |
| 11 | 1370609 | [Species sensitivity](species-sensitivity/) | 60 full, 6,360 individual and 840 group comparisons |
| 12 | 1370610 | [Species ranges](species-fronts/) | 318 range comparisons and 18 group summaries |
| 13 | 1370611 | [Table S3](table-s3/) | 30 weighted thresholds and 18 regional omissions |

The analysis revision was `1237b03d11ebb11a37966cbc5d31604f7da262a1`.
Data preparation used `1024f78694062d60b753f407bf8f2296c806748d`.
All four jobs used the [same exposure run](../fronts-analysis-106-1237b03/)
and the saved masks from `fronts-analysis-pilot-acfe337`. Each settings
file includes its session information. Step 11 also saved the historical
≥24 comparison on GRIT. The primary fixed comparison uses ≥22.

From the analysis checkout, run

```sh
shasum -a 256 -c outputs/provenance/fronts-sensitivity-1237b03/SHA256SUMS
Rscript --vanilla tests/check_sensitivity_results.R
```

To repeat the analyses in a new directory, follow the [Steps 10 and 11
guide](../../../docs/sensitivity-on-grit.md) and the [Steps 12 and 13
guide](../../../docs/supplement-analyses.md).
