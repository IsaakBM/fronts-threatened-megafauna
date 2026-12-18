# Manuscript crosswalk

*Ocean Fronts Concentrate Fishing Pressure on Threatened Megafauna*

| Methods or result | Source |
| --- | --- |
| GFW aggregation and species-specific gear overlap | [Data-prep handoff](full_paper_data_handoff.md) |
| Daily global FSLE quartile persistence | [Step 02](../scripts/pipeline/02_compute_fsle_persistence_global.R) and [FSLE functions](../R/fsle_quartiles_global_hpc.R) |
| Thermal and velocity fronts on the analysis grid | [Step 03](../scripts/pipeline/03_build_front_hotspot_polygons.R) and [front polygon functions](../R/front_hotspot_polygons.R) |
| Positive-hours exposure counts | [Step 06](../scripts/pipeline/06_count_species_exposure.R) |
| Global and latitude-band inside/outside statistics | [Step 07](../scripts/pipeline/07_summarize_inside_outside_area.R) |
| High-exposure area inside and outside fronts | [High-exposure summary](../outputs/tables/main/high_exposure_inside_outside_by_lat_band.csv) |
| Figure 1 | [Step 09](../scripts/pipeline/09_plot_main_figure.R) |

The local [main figure](../outputs/figures/main/figure_1.png) and
[main tables](../outputs/tables/main/) are the 106-species full-paper results.
The [Brief Report comparison assets](brief_report_baseline.md) have their own
directory. Complete GRIT runs retain their stage directories as described in the
[run guide](roadmap-analysis-on-grit.md).

## Main high-exposure result

Persistent fronts covered 27.25% of the analyzed ocean area and contained
37.45% of the high-exposure area. Cells in the highest exposure class
(24–43 species) covered 15.99% of ocean area inside fronts and 10.00% outside,
an inside-to-outside ratio of 1.60. The highest class uses the Figure 1
75th-percentile cutoff among positive-exposure ocean cells. The area shares
use all ocean area within the respective front zones.

The [overall exposure table](../outputs/tables/main/area_stats_inside_outside_by_lat_band.csv)
also reports the share of ocean area with any exposed species and the
area-weighted mean count across all ocean cells.
