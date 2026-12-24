# Ocean Fronts Roadmap analysis on GRIT

Run the launchers from the analysis checkout. Each launcher previews its inputs, output path, and Slurm command by default. Set `DRY_RUN=0` for an authorized submission. Give each stage a new output directory under the shared run root. Workers use job scratch for R and terra intermediates and publish completed outputs together. Set `ROADMAP_SLURM_EXCLUDE=hpc-06.grit.ucsb.edu` to exclude that node.

## Run paths

The [completed full run](full_paper_data_handoff.md) used the front and
ocean masks from the three-species pilot. For a new run using the same
inputs, set the paths below and preview Steps 06, 07 and 09. Choose an
unused run name if you repeat a revision. The preview prints the command
before the submission checks for a clean checkout and a new destination.

```bash
run_root=/home/sandbox-sparc/fronts-threatened-megafauna-data/runs
run_dir="$run_root/fronts-analysis-106-$(git rev-parse --short HEAD)"
front_dir="$run_root/fronts-analysis-pilot-acfe337/fronts"
overlap_dir=/home/sandbox-sparc/fronts-threatened-megafauna-data-prep/outputs/species_gfw_overlap
```

Steps 02 and 03 describe separate rebuilds. If you prepare new masks in
Step 03, set `front_dir="$run_dir/fronts"` for Steps 07 and 09. Keep the
same mask directory for both stages.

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

Use `--all` for the 106 completed maps. The runner defaults to `--pilot`
if the option is omitted. For the pilot, select a separate destination
and use the same full species directory. The controls are Fiji Petrel,
Craveri’s Murrelet and Longhead Eagle Ray. The two-species pilots in
data-prep serve a different purpose.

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
positive ocean cells. The summary and Figure 1 use the same cutoff. For the recorded full run, Q75 was 23 and the highest class contained 24–43 species.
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

## Manuscript copies in the checkout

The [run records and subsequent local calculations](reproducibility_notes.md) are organized under
[`outputs/`](../outputs/README.md) by product type. GRIT commands still target
a fresh run directory in shared storage. Use the main figure and table folders
for the full paper and `outputs/brief_report/` for historical comparisons.

## Runtime and records

For direct local use, call the R entry points with an existing empty output directory followed by the same input arguments. The R stages use terra, sf, and digest. FSLE uses future and future.apply, the default land source uses rnaturalearth and rnaturalearthdata, and the figure uses ggplot2 and R’s Cairo PNG device. Install the packages in the R environment used on GRIT before submitting. The stages log scientific settings, input paths, and software versions. The raw AVISO stage inventories file sizes and daily-layer counts. The other stages also hash input payloads. Run products belong outside the Git checkout.
