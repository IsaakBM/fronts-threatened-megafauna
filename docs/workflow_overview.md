# Workflow overview

Data-prep supplies species-specific fishing-effort GeoTIFFs and their manifest.
The analysis checkout turns these maps and the verified front polygons into
exposure counts, area summaries, and Figure 1.

1. **02 — FSLE persistence.** Optional rebuild from historical AVISO stacks.
2. **03 — Front masks.** Prepare velocity, thermal, union, and ocean masks on
   the 0.05° grid. For the verified configuration, use the archived velocity
   and Miller thermal polygons.
3. **06 — Species exposure.** Count species whose assigned-gear fishing hours
   are positive. The front-mask and exposure stages can run independently.
4. **07 — Area summaries.** Combine exposure counts and masks to produce global
   and latitude-band comparisons with ocean-only denominators.
5. **09 — Figure 1.** Draw the same exposure and front classification used by the
   summaries, with display-only projection and simplification.

See the [GRIT run guide](roadmap-analysis-on-grit.md) for launch commands and
the [Brief Report baseline](brief_report_baseline.md) for historical results.
