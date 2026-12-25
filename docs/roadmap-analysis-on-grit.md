# Ocean Fronts Roadmap analysis on GRIT

Run the launchers from the analysis checkout. Each launcher previews its inputs, output path, and Slurm command by default. Set `DRY_RUN=0` for an authorized submission. Give each stage a new output directory under the shared run root. Workers use job scratch for R and terra intermediates and publish completed outputs together. Set `ROADMAP_SLURM_EXCLUDE=hpc-06.grit.ucsb.edu` to exclude that node.

## Run paths

For the AquaX correction, reuse the [recorded front masks](full_paper_data_handoff.md)
and the original GFW rasters. Skip Steps 02 and 03. Use one fresh directory
outside both repositories. Keep the same exported variables in every shell.
The launchers below preview jobs. Direct R commands perform the indicated
work and require the preceding outputs on a compute node.

```bash
analysis="$PWD"
prep=/home/sandbox-sparc/fronts-threatened-megafauna-data-prep
run_root=/home/sandbox-sparc/fronts-threatened-megafauna-data/runs
run_dir="$run_root/fronts-analysis-106-$(git rev-parse --short HEAD)"
front_dir="$run_root/fronts-analysis-pilot-acfe337/fronts"
overlap_dir="$run_dir/overlap"
export ROADMAP_RUN_DIR="$run_dir" ROADMAP_AQUAX_RANGE_RULE=positive
export ROADMAP_SCRATCH_ROOT="$run_root"
export ROADMAP_ATLAS_SHORELINE="$prep/data/basemaps/gshhg/GSHHS_c_L1.shp"
(cd "$prep" && DRY_RUN=1 bash scripts/runners/run_species_gfw_overlap.sh --aquax-parquet-all)
```

After the full batch, verify all species against the native ranges and
assigned gears, then rebuild the atlas from those same maps.

```bash
(cd "$prep" && Rscript --vanilla scripts/pipeline/check_species_gfw_overlap.R \
  "$overlap_dir" "$run_dir/review" --all)
(cd "$prep" && DRY_RUN=1 bash scripts/runners/run_species_gfw_atlas.sh --all)
```

With `ROADMAP_RUN_DIR` unset, the downstream readers use the archived
input inventories. A selected run requires its own stage checksums.
For historical comparisons, retain the original maps until verification.

## Step 02. Velocity persistence

```bash
DRY_RUN=1 bash scripts/runners/run_02_compute_fsle_persistence_global.sh \
  "$run_dir/fsle" /home/sandbox-sparc/AVISO_monthly_rs
```

This optional raw rebuild uses the January 1994–August 2022 inventory, with June–December 1998 registered as missing. Use two explicit `YYYY-MM` arguments for a shorter check. The worker inventories input stacks and counts daily layers. It preserves the historical denominator and missing-cell handling. Step 03 can use the archived Q3 raster or velocity polygon directly.

## Step 03. Front and ocean masks

```bash
DRY_RUN=1 bash scripts/runners/run_03_build_front_hotspot_polygons.sh "$run_dir/fronts" \
  outputs/fronts/velocity/polygons/fsle_quartiles_1994_2022_Q3_pct_cut50.rds \
  outputs/fronts/thermal/polygons/thermal_front_persistence_q75_data_median39.rds \
  naturalearth --verify-archive
```

The velocity input may also be the Q3 persistence TIFF. The thermal input may be Peter Miller’s local `median39` NetCDF when available. The thermal recipe uses values above the 75th percentile of positive persistence and a 20-cell minimum patch with eight-neighbor connectivity on the native grid. The supplied NetCDF identifies SIED processing of merged microwave and infrared SST and a climatology history with inputs from 2003–2022. `--verify-archive` requires both gridded front masks to match the archived polygons cell for cell.

Use `naturalearth` for the archived medium-resolution land source or supply an explicit coastline polygon file. The output includes the exact land geometry used by the run. Fronts use cell-center assignment. The land mask uses touched cells, matching the archived land exclusion.

## Step 06. Species exposure

```bash
DRY_RUN=1 bash scripts/runners/run_06_count_species_exposure.sh \
  "$run_dir/exposure" "$overlap_dir" --all
```

Step 06 defaults to all 106 completed maps. It checks the range rule,
identities, gears and pending species against the original manifest.
The original untagged input is accepted only outside the corrected run
with its recorded SHA-256 and `ROADMAP_AQUAX_RANGE_RULE=nonmissing`.

The stage reports positive, zero-effort in-range, and outside-range cells by species. The selected cohort uses GFW `v20261019` for January 2016–December 2025. The run records the species manifest and raster checksums and the input checkout revision when available.

## Step 07. Area summaries

```bash
DRY_RUN=1 bash scripts/runners/run_07_summarize_inside_outside_area.sh \
  "$run_dir/tables" "$front_dir" "$run_dir/exposure"
```

The file `area_stats_inside_outside_by_lat_band.csv` contains one row per front definition, zone, and latitude band. It reports ocean area, exposed area, species-area totals, exposed-area proportions, and area-weighted mean exposed species. The combined mask defines the primary comparison. Velocity and thermal layers support the individual comparisons.

The companion `inside_outside_exposure_ratio_summary.csv` pairs the inside and
outside rows for both exposure measures. It reports inside divided by outside and
the relative percentage difference, calculated as 100 × (ratio − 1). A ratio of
1.5 indicates 50% higher inside. Ratios and relative differences are blank when
the outside value is zero or missing. Use the `union` and `global` row for the main
global comparison.

`high_exposure_inside_outside_by_lat_band.csv` reports the share of each
zone's ocean area above the global 75th-percentile exposure count among
positive ocean cells. The summary and Figure 1 use the same cutoff. For the recorded full run, Q75 was 21 and the highest class contained 22–43 species.
The high-exposure table also reports the share of total high-exposure area
inside fronts alongside the share of ocean area inside fronts.

## Step 09. Figure 1

```bash
DRY_RUN=1 bash scripts/runners/run_09_plot_main_figure.sh \
  "$run_dir/figure" "$front_dir" "$run_dir/exposure"
```

The 14 × 7 inch PNG uses the same classification as the tables and follows the
archived Figure 1 styling. It uses a full-globe Robinson projection, the exact
inside and outside palettes, and separate blue thermal and red velocity outlines.
Both richness legends share breaks calculated from the run’s positive ocean cells.
Outline simplification applies to the display.

For a simplified full-globe backup, append `--simplified` to the Stage 09
command and use a separate output directory. This writes
`figure_1_simplified.png` with lighter grid lines and no coordinate labels.
The geographic extent, class breaks, palettes and legends stay the same.

For the June manuscript's cropped view, append `--crop-poles` and use a
separate output directory. This writes `figure_1_cropped.png` with a view
from 60°S to 75°N. The cutoff and legend classes still use the global grid,
and the area tables use the full ocean domain.

## Steps 10–13 and publication files

After Steps 06 and 07, regenerate the workbook handoffs and latitude
summaries. Publication metadata also requires the full native review.

```bash
(cd "$prep" && Rscript --vanilla scripts/pipeline/prepare_sensitivity_species.R \
  "$run_dir/sensitivity_inputs" "$analysis")
(cd "$prep" && Rscript --vanilla scripts/pipeline/prepare_publication_inputs.R \
  "$run_dir/publication_inputs" "$analysis")
Rscript --vanilla scripts/pipeline/compare_exposure_by_latitude.R "$run_dir/robustness"
```

Steps 10, 11 and 12 can run independently. Wait for Step 10 before Step 13.

```bash
DRY_RUN=1 bash scripts/runners/run_10_exposure_thresholds.sh \
  "$run_dir/thresholds" "$front_dir" "$run_dir/exposure"
DRY_RUN=1 bash scripts/runners/run_11_species_sensitivity.sh \
  "$run_dir/species-sensitivity" "$front_dir" "$run_dir/exposure" "$overlap_dir" "$run_dir/sensitivity_inputs"
DRY_RUN=1 bash scripts/runners/run_12_species_front_exposure.sh \
  "$run_dir/species-fronts" "$front_dir" "$run_dir/exposure" "$overlap_dir" "$run_dir/sensitivity_inputs"
DRY_RUN=1 bash scripts/runners/run_13_table_s3_sensitivity.sh "$run_dir/table-s3" "$run_dir/thresholds"
```

The completed run stores the original-versus-corrected comparison in
`fronts-analysis-106-1237b03/comparison/`. The tables report corrected
minus original. The loss raster counts removed positive records. Step 11
retains ≥24 for comparison with the original cutoff.

The historical comparison requires the original 106 maps and the original
tables. For that one comparison, use an export of revision `1237b03`
and point `original_maps` at the original batch. The current data-prep
directory holds the corrected maps. Routine reruns can use the full
native review to check excluded cells directly against the sources.

```bash
baseline=$(mktemp -d)
git archive 1237b03 | tar -x -C "$baseline"
(cd "$baseline" && Rscript --vanilla scripts/pipeline/compare_range_rules.R \
  "${original_maps:?set the original map directory}" "$run_dir/comparison")
```

Generate the remaining products from this run, retaining the existing
file names. Inspect the comparison before replacing the corresponding
publication files and their inventories in place. The archived Brief
Report is independent of this update.

```bash
Rscript --vanilla scripts/pipeline/plot_figure_s1.R "$run_dir/figure_s1" "$front_dir"
Rscript --vanilla scripts/pipeline/plot_figure_s3.R "$run_dir/figure_s3" "$overlap_dir" "$front_dir"
for id in 2 s2 s4 s5; do
  Rscript --vanilla "scripts/pipeline/plot_figure_$id.R" "$run_dir/figure_$id"
done
for id in s1 s2 s3; do
  Rscript --vanilla "scripts/pipeline/prepare_table_$id.R" "$run_dir/table_$id"
done
Rscript --vanilla scripts/pipeline/prepare_table_s3_groups.R "$run_dir/table_s3_groups.csv"
```

## Runtime and records

For direct local use, call the R entry points with an existing empty output directory followed by the same input arguments. The R stages use terra, sf, and digest. FSLE uses future and future.apply, the default land source uses rnaturalearth and rnaturalearthdata, and the figure uses ggplot2 and R’s Cairo PNG device. Install the packages in the R environment used on GRIT before submitting. The stages log scientific settings, input paths, and software versions. The raw AVISO stage inventories file sizes and daily-layer counts. The other stages also hash input payloads. Run products belong outside the Git checkout.
