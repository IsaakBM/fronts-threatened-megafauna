# Known issues and assumptions

- The current analysis takes explicit paths to the verified working species
  batch. The [formal release pin](full_paper_data_handoff.md) is pending.
- The verified pilot used the archived front polygons. A raw AVISO rebuild uses
  the registered January 1994–August 2022 inventory, with June–December 1998
  missing. The raw rebuild remains separate from the main analysis.
- The default ocean mask uses the medium-resolution Natural Earth geometry
  available in the job's R environment. Reuse the same prepared front and ocean
  masks for comparisons that require identical cell assignments.
- The [historical scripts](../archive/brief_report/README.md) preserve their
  site-specific paths and package assumptions. Their outputs have the historical
  exposure and area conventions documented in the [baseline](brief_report_baseline.md).
