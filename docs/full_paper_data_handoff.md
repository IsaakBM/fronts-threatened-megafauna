# Full-paper data handoff

The analysis consumes the verified working batch from the sibling data-prep
checkout on GRIT. The species manifest identifies 107 species, of which 106 have
completed maps. Australian Sea Lion is pending. The maps cover GFW
`v20261019` from January 2016 through December 2025.

| Input | Location |
| --- | --- |
| Species maps and species manifest | `/home/sandbox-sparc/fronts-threatened-megafauna-data-prep/outputs/species_gfw_overlap/` |
| Velocity and thermal reference polygons | The paths recorded in the [Brief Report baseline](brief_report_baseline.md) |
| Shared analysis runs | `/home/sandbox-sparc/fronts-threatened-megafauna-data/runs/` |

The verified pilot used data-prep checkout revision `1249b39` and a species
manifest with SHA-256
`2222b59065a3cf5a7c92f2b3f0b580bfc9f9825ed1353f6e384e95ad22af9417`.
The analysis stages record input hashes and run settings.

The formal data release is pending. [The release configuration](../config/data-release.env)
reserves the release ID and the SHA-256 of `analysis_ready_manifest.csv` for a
future validated release under `ROADMAP_DATA_ROOT/releases/<release-id>/`.
The current [GRIT launchers](roadmap-analysis-on-grit.md) take explicit paths.
