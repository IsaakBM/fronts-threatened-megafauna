# Known issues and assumptions

- The current analysis takes explicit paths to the verified working species
  batch. The [formal release pin](full_paper_data_handoff.md) is pending.
- The [species manifest](../outputs/provenance/fronts-analysis-106-1237b03/exposure/species_manifest.csv)
  records the range sources and gear assignments used for the paper. The
  original IUCN assessment snapshot remains to be documented. The Australian
  Sea Lion has no range model in this batch.
- AquaX ranges include positive `Current` scores only. Exact zeros and
  missing scores fall outside the range.
  Positive recorded hours define exposure. A zero within range can mean
  recorded zero hours or no record for the assigned gears. These data
  describe potential spatial exposure and cannot establish biological
  absence, observed bycatch or mortality.
- The threshold is global and computed from positive ocean cells. The
  percentage comparisons use ocean area within each zone. An aggregate
  comparison cannot establish that every species follows the same pattern.
- The verified pilot used the archived front polygons. A raw AVISO rebuild uses
  the registered January 1994–August 2022 inventory, with June–December 1998
  missing. The raw rebuild remains separate from the main analysis.
- The default ocean mask uses the medium-resolution Natural Earth geometry
  available in the job's R environment. Reuse the same prepared front and ocean
  masks for comparisons that require identical cell assignments.
- The [historical scripts](../archive/brief_report/README.md) preserve their
  site-specific paths and package assumptions. Their outputs have the historical
  exposure and area conventions documented in the [baseline](brief_report_baseline.md).
