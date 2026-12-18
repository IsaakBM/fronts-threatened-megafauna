# Bioregional front persistence trial

This archived experiment calculated velocity-front persistence relative to
Longhurst provinces. The full-paper workflow uses global daily quartiles.

- [Trial R entry point](02b_compute_fsle_persistence_by_province.R) and
  [historical Slurm worker](02b_compute_fsle_persistence_by_province.slurm.sh)
- [Province-relative persistence](R/fsle_quartiles_provinces_hpc.R) and
  [Longhurst grid alignment](R/longhurst_fsle_grid.R)
- [Historical Longhurst boundary products](../../outputs/boundaries/longhurst/)

The trial retains its historical external data paths and uses legacy setup
helpers from the [Brief Report archive](../brief_report/README.md).
