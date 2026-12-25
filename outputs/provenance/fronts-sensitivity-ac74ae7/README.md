# GRIT sensitivity run for the full paper

The [nine tables](../../tables/sensitivity/fronts-sensitivity-ac74ae7/) and
the four pairs of input inventories and settings are byte copies from
`/home/sandbox-sparc/fronts-threatened-megafauna-data/runs/fronts-sensitivity-ac74ae7`.
The [checksums](SHA256SUMS) use paths from the analysis repository root.
The copies under the ignored download directory are unnecessary for these checks.

| Step | GRIT job | Records | Output rows |
| --- | ---: | --- | --- |
| 10 | 1369851 | [Thresholds](thresholds/) | 1,320 exact counts and 1,290 cumulative thresholds |
| 11 | 1369862 | [Species sensitivity](species-sensitivity/) | 60 full, 6,360 individual and 840 group comparisons |
| 12 | 1369853 | [Species ranges](species-fronts/) | 318 range comparisons and 18 group summaries |
| 13 | 1369857 | [Table S3](table-s3/) | 30 weighted thresholds and 18 regional omissions |

The analysis revision was `ac74ae770c9a023e1c90fd21b80de189aa311565`.
Data preparation was at `8d5cae82133234363e95368ff3c809a14a31d87b`.
The first Step 11 submission (1369852) failed before writing any products.
Only the completed retry contributed results. The workers used the private
Ubuntu 24 environment on GRIT with R 4.3.3 and GDAL 3.8.4. Each settings
file includes its session information.

The original masks came from `fronts-analysis-pilot-acfe337`. The
[reference run](../fronts-analysis-106-f0cd107/) supplies the exposure
counts, individual map hashes and Step 07 tables. Step 13 also records
the Step 10 distribution and input inventory. For Table S3 use the
[GRIT estimates](../../tables/sensitivity/fronts-sensitivity-ac74ae7/table-s3/).
The independent [local omissions](../../tables/robustness/leave_one_region_out.csv)
agree on all 18 ratios. Area totals differ by less than 0.0000001 km²
between the two exports.

From the analysis checkout, run

```sh
shasum -a 256 -c outputs/provenance/fronts-sensitivity-ac74ae7/SHA256SUMS
Rscript --vanilla tests/check_sensitivity_results.R
```

To repeat the analyses in a new directory, follow the [Steps 10 and 11
guide](../../../docs/sensitivity-on-grit.md) and the [Steps 12 and 13
guide](../../../docs/supplement-analyses.md).
