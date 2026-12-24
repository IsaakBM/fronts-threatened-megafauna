# Manuscript crosswalk

*Ocean Fronts Concentrate Fishing Pressure on Threatened Megafauna*

| Methods or result | Source |
| --- | --- |
| GFW aggregation and species-specific gear overlap | [Data-prep handoff](full_paper_data_handoff.md) |
| Species included, pending ranges and assigned gears | [All 107 workbook rows](../outputs/provenance/fronts-analysis-106-f0cd107/exposure/species_manifest.csv) and [106 mapped species](../outputs/tables/qc/species_exposure_qc.csv) |
| Daily global FSLE quartile persistence | [Step 02](../scripts/pipeline/02_compute_fsle_persistence_global.R) and [FSLE functions](../R/fsle_quartiles_global_hpc.R) |
| Thermal and velocity fronts on the analysis grid | [Step 03](../scripts/pipeline/03_build_front_hotspot_polygons.R) and [front polygon functions](../R/front_hotspot_polygons.R) |
| Positive-hours exposure counts | [Step 06](../scripts/pipeline/06_count_species_exposure.R) |
| Global and latitude-band inside/outside statistics | [Step 07](../scripts/pipeline/07_summarize_inside_outside_area.R) |
| Any exposure and mean richness inside and outside fronts | [Paired comparisons](../outputs/tables/main/inside_outside_exposure_ratio_summary.csv) |
| High-exposure area inside and outside fronts | [High-exposure summary](../outputs/tables/main/high_exposure_inside_outside_by_lat_band.csv) |
| Figure 1 | [Step 09](../scripts/pipeline/09_plot_main_figure.R) |

The local [main figure](../outputs/figures/main/figure_1.png) and
[main tables](../outputs/tables/main/) are the 106-species full-paper results.
The [Brief Report comparison assets](brief_report_baseline.md) have their own
directory. Complete GRIT runs retain their stage directories as described in the
[run guide](roadmap-analysis-on-grit.md).

## What the exposure count measures

A species contributes one to the count in a 0.05° cell when its mapped
range overlaps positive cumulative fishing hours from its assigned gears.
The period is 2016–2025. The maps describe potential spatial exposure.
They do not measure observed bycatch, mortality or encounter probability.

## Global comparisons

Use the `union` and `global` rows for the combined fronts. The
[Figure 1 breaks](../outputs/provenance/fronts-analysis-106-f0cd107/figure/settings.txt)
are 1, 15, 18, 23 and 43. Each positive ocean cell contributes once to
the quartiles. Counts equal to 23 stay below the highest class.

| Measure | Inside fronts | Outside fronts | Inside / outside |
| --- | ---: | ---: | ---: |
| Share of ocean area with 24–43 exposed species | 15.99% | 10.00% | 1.60 |
| Share of ocean area with at least one exposed species | 47.08% | 56.08% | 0.84 |
| Area-weighted mean exposed species across all ocean cells | 9.83 | 10.38 | 0.95 |

The proportion of ocean area in the highest exposure class was 59.87%
greater inside persistent fronts. The share with any exposure and the
mean species count were both lower inside. The three comparisons use
the full ocean area within each zone and describe different features of
the distribution. See the [calculation from the saved tables](reproducibility_notes.md).

A separate comparison asks where the high-exposure area occurs.
Persistent fronts covered 27.25% of all analyzed ocean area and contained
37.45% of all high-exposure area. These percentages use global totals
as their denominators. The comparisons are descriptive and do not
establish a common response across species.
