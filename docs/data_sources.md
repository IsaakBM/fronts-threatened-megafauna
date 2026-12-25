# Data sources and access

## Species and fishing effort

The [full-paper handoff](full_paper_data_handoff.md) identifies the actual
maps read by Step 06. The preparation records are in
`fronts-threatened-megafauna-data-prep`. Its `manifests/source_inventory.csv`
lists the original deliveries and `docs/species-gfw-overlap.md` describes
how the maps were made.

| Source | Use in the full paper |
| --- | --- |
| Roadmap workbook | The corrected 14 December 2026 workbook supplies 107 species and their gear assignments. The IUCN assessment snapshot supporting the original screening still needs to be documented. |
| Global Fishing Watch | The `v20261019` delivery covers 1 January 2016 through 31 December 2025. Data-prep sums native 0.01° bins by gear and assigns bin centers to a 0.05° WGS84 grid. |
| AquaX | The December 2026 Parquet models cover 66 of 67 AquaX species. The data-prep crosswalk resolves two AphiaID differences. The manifest retains both workbook and model IDs. |
| BirdLife International | The 40 seabirds labeled `IUCN` in the workbook use BirdLife polygons for the IUCN Red List. Their source is the `all_species` layer of `BOTW_2025.gpkg`. |

The raw GFW Parquet, normalized workbook, model files, GeoPackages and
individual species GeoTIFFs are held outside this repository. The
[species manifest](../outputs/provenance/fronts-analysis-106-1237b03/exposure/species_manifest.csv)
identifies the range input and assigned gears for each species.

## Fronts and ocean area

| Source | Input for the reference analysis | Inputs for a rebuild |
| --- | --- | --- |
| Velocity fronts | [Upper-quartile FSLE persistence above 50%](../outputs/fronts/velocity/polygons/fsle_quartiles_1994_2022_Q3_pct_cut50.rds) | [Archived Q3 raster](../outputs/fronts/velocity/persistence/fsle_quartiles_1994_2022_Q3_pct.tif) or monthly AVISO stacks from January 1994 to August 2022, with June–December 1998 missing |
| Thermal fronts | [Miller thermal persistence polygon](../outputs/fronts/thermal/polygons/thermal_front_persistence_q75_data_median39.rds) | Peter Miller’s `median39` persistence NetCDF, derived from merged microwave and infrared SST with a 2003–2022 input history |
| Land | The pilot’s saved ocean mask and land geometry | Medium-resolution Natural Earth country polygons or the saved `land.rds` |

Step 03 aligns the polygons to the GFW grid. The exact masks used by
Steps 07 and 09 remain with the [pilot run on GRIT](full_paper_data_handoff.md).
The GSHHG coastline in the data-prep atlas serves a separate display purpose.

## Earlier products

The [Brief Report baseline](brief_report_baseline.md) identifies the
earlier GFW `v20250820` delivery and the original AquaX files. The
[Brief Report outputs](../outputs/brief_report/) preserve the historical
figure, workbook, table and exposure products. The [Longhurst files](../outputs/boundaries/longhurst/)
belong to the separate [bioregional trial](../archive/bioregional_front_persistence/README.md).
The [raw metadata](../data/raw/metadata/) provide historical context.
Use the saved full-paper manifest for the current species list.

## Access and archival records

For each external dataset, record the original filename, provider,
version, contact, access terms, storage location, checksum, scripts
that use the file and instructions for rebuilding the derived products.

Thermal front climatology source files are excluded from this repository.
Access requires permission from Peter Miller (PIM@pml.ac.uk).
For other omitted data, large intermediates or working products, contact
Isaac Brito-Morales (ibrito@conservation.org).
