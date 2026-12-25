# Manuscript crosswalk

*Ocean Fronts Concentrate Fishing Pressure on Threatened Megafauna*

| Methods or result | Source |
| --- | --- |
| GFW aggregation and species-specific gear overlap | [Data-prep handoff](full_paper_data_handoff.md) |
| Species included, pending ranges and assigned gears | [All 107 workbook rows](../outputs/provenance/fronts-analysis-106-1237b03/exposure/species_manifest.csv) and [106 mapped species](../outputs/tables/qc/species_exposure_qc.csv) |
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

## Figure 1 legend

**Fig. 1. Global distribution of threatened marine megafauna exposed to
fishing inside and outside persistent ocean fronts.** Colours show the
number of species whose mapped ranges overlapped positive fishing
effort from their assigned gears during 2016–2025 in each 0.05° ocean
cell. The analysis included 106 species. Yellow to red indicates counts
inside thermal or velocity fronts, including their overlap. Light to
dark grey indicates the same classes outside both front types. White
ocean cells had no exposed species. Blue and red outlines indicate
persistent thermal and velocity fronts, respectively. The highest
class comprises 22–43 exposed species, above the global 75th percentile
of positive cell counts. The map uses the Robinson projection centred
on 0° longitude.

## What the exposure count measures

A species contributes one to the count in a 0.05° cell when its mapped
range overlaps positive cumulative fishing hours from its assigned gears.
AquaX ranges use positive `Current` scores. BirdLife ranges use the
retained polygons. The period is 2016–2025. The maps describe potential spatial exposure.
They do not measure observed bycatch, mortality or encounter probability.

## Global comparisons

Lead with the full distribution in [Figure 2A](figure-2.md). Globally,
a smaller share of ocean area inside persistent fronts had at least
one exposed species (47.08% inside and 56.08% outside). The ordering
reversed as the minimum count increased. The inside share was lower
at every minimum from 1 to 17 and higher at every minimum from 18 to
42. Only two cells reached the maximum of 43, both outside fronts.

Use the highest class in Figure 1 as a reference for the latitude and
front comparisons in Figure 2B and C. The [Figure 1 breaks](../outputs/provenance/fronts-analysis-106-1237b03/figure/settings.txt)
are 1, 14, 17, 21 and 43. Each positive ocean cell contributes once to
the quartiles. Counts equal to 21 stay below the highest class.

| Measure | Inside fronts | Outside fronts | Inside / outside |
| --- | ---: | ---: | ---: |
| Share of ocean area with at least one exposed species | 47.08% | 56.08% | 0.84 |
| Area-weighted mean exposed species across all ocean cells | 9.66 | 10.03 | 0.96 |
| Share of ocean area with 22–43 exposed species | 17.97% | 11.67% | 1.54 |

For the reference class, the inside percentage was 1.54 times the
outside percentage. All three comparisons use the full ocean area
within each zone. See the [calculation from the saved tables](reproducibility_notes.md)
and the neighbouring thresholds in [Table S3](table-s3.md).

A separate comparison asks where the high-exposure area occurs.
Persistent fronts covered 27.25% of all analyzed ocean area and contained
36.57% of all high-exposure area. These percentages use global totals
as their denominators. The comparisons are descriptive and do not
establish a common response across species.

## Figures, tables and supporting data

The [publication input guide](publication-inputs.md) identifies each source
by the name returned by [paper_inputs()](../R/paper_inputs.R). The
[sensitivity run](../outputs/provenance/fronts-sensitivity-1237b03/) adds
four analyses to the original 106-species results. Figure 1 is complete.
The remaining entries describe the planned publication materials.

| Item | Question or content | Verified input |
| --- | --- | --- |
| Figure 1 | Where do high counts of exposed species occur? | [Full-globe map](../outputs/figures/main/figure_1.png) and [Step 09 inputs](../outputs/provenance/fronts-analysis-106-1237b03/figure/input_files.csv) |
| Figure 2 | How does exposure vary with the count threshold, latitude and front definition? | `thresholds`, `regions`, `high` |
| Figure S1 | Where do thermal and velocity fronts overlap? | Step 09 mask and outline inventory on GRIT, `overlap` for area checks |
| Figure S2 | Which gears were assigned to each mapped species? | `labels`, `gears` |
| Figure S3 | What do the six regional examples show at finer scales? | `labels`, `examples`, `sources` and the regional review in data-prep |
| Figure S4 | How do individual species, groups and regions influence the ratio? | `full`, `omissions`, `groups`, `regional_omissions` |
| Figure S5 | How does exposure differ within individual ranges? | `pairs`, `taxa` for combined fronts, `labels` for display |
| Table S1 | Which species, sources and gears were included? | `labels`, `qc`, including the pending range from the workbook |
| Table S2 | What are the numerators, denominators and contrasts for all 30 comparisons? | `area`, `ratios`, `high`, `regions` |
| Table S3 | How sensitive is the result to thresholds, geography and cohort membership? | `thresholds`, `weighted`, `weights`, `standardization` and the four Figure S4 inputs |
| Atlas S1 | Where did assigned gears record fishing effort in the mapped ranges? | Original 11-page atlas in data-prep, `sources`, `labels`, `qc` |
| Dataset S1 | Species information and comparison denominators | `labels`, `gears`, `qc`, `pairs`, `taxa` |
| Dataset S2 | Complete aggregate comparisons and sensitivity results | Table S2 and S3 inputs, `exact`, `overlap` |

The 22-species contrast persisted in each of the 106 single omissions
(1.512–1.736) and six regional omissions (1.442–1.791). The weighted
upper quartile also retained 22 as the first qualifying count. Omitting
sharks and rays left a maximum count of 18, so the fixed-threshold ratio
is undefined. The cohort-specific calculation uses a different cutoff.

For combined fronts, 103 species had mapped ocean range on both sides.
The share of range with positive assigned effort was higher inside for
27, higher outside for 73 and equal for three. Three more species lacked
range on one side. These comparisons use the mapped area of each species
on each side. The 1.54 aggregate ratio uses all ocean area on each side.
