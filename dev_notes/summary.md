# pastclim: summary

Updated 2026-12-06 (laptopX1), after PR #106 was merged and PR #105 was merged with `dev`. One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## pastclim: dramanica/claude_jobs#29

Dataset URL fixes, October 2026 code review resolution, pure-R/`terra` performance optimizations, CHELSA 2.1 COG migration, regional custom netCDF caching (`make_custom_nc()`), and a December 2026 speed review.

**Status.** PR #106 (follow-up to the December 2026 speed review) is merged into `dev` (`a949648`, `2.2.0.9017`): `location_slice()` of 100 global locations over Krapp2021 2313 s → 6.4 s, and of 2000 locations over Barreto2023 145 s → 5.8 s (laptop, indicative). PR #105 (`chelsa-vrt-speed`: CHELSA VRT speed-ups, `n_cores`, coarser CHELSA resolutions) is merged with `dev` (`8e57925`, checked by an independent agent, 1960 tests pass, `2.2.0.9018`) and waits for a decision on CodeRabbit's 8 unanswered comments. The Krapp2021 biome file is being fixed: the new file (`Krapp2021_biome_v2.3.0.nc`) is built and checked, and waits for Andrea's Zenodo token to publish a new version of the record; see `dev_notes/handover.md`.

PR #106 reads the layers of a NetCDF series in windows sized to the file: windows of up to 128 consecutive layers for files chunked by single time steps (Krapp2021, Beyer2020), which avoids GDAL decompressing every layer again for every cell when the cells span the globe (the 39-minute case), and one window per chunk for files chunked over many time steps (Barreto2023: 715 steps). Custom datasets, which `region_series()` opens with `terra::sds()` since PR #103, are read by the chunks of their file too. Sources that are not NetCDF files (the CHELSA VRTs) keep `dev`'s single call. It also reads the neighbours of `nn_interpol` with the locations (1.5x for series), reads the `biome` categories from one layer (about 3 s less), and lets `location_series()` take integer cell numbers. Krapp2021 slices of 2000 locations take 10.6 s instead of 19.2 s, with half the memory.

`dev` has PR #102 (the speed review), PR #103 (`make_custom_nc()`, co-authored with Michela Leonardi), PR #104 (`terra (>= 1.9-1)`) and PR #106 merged, and `0` open GitHub issues. In the Krapp2021 biome file (v1.2.2) the sea cells are -2147483648 without a declared missing value: terra reads them as numbers, so `nn_interpol`/`buffer` give `NA` for many coastal locations and `distance_from_sea("Krapp2021")` stops with an error; the fixed file declares them missing (data unchanged). `make_custom_nc()` took 910 s to write two `Barreto2023` variables cropped to Europe (one laptop run, not profiled).

**Next steps**
- [ ] **P2** [andrea] Create a Zenodo token (scopes `deposit:write`, `deposit:actions`) in `~/.config/zenodo/token` (`chmod 600`), so that Claude can publish the fixed Krapp2021 biome file as version 2.3.0 of the record (draft first, published after Andrea checks it): blocks the next item.
- [ ] **P2** [claude] Point pastclim at the new biome file (dataset list, `sysdata.rda`, NEWS, repackaging script, a test) on a branch from `dev` after PR #105, and open the PR: done when merged (plan: `~/.claude/plans/sunny-exploring-puddle.md` on laptopX1).
- [ ] **P2** [decide] Fix CodeRabbit's 8 comments on PR #105 before merging it? Three look real (wrong bands if `time_bp<-` relabels a VRT; no `max_values` bound in the parallel path; `sf::gdal_utils(config_options)` needs sf >= 1.0-10). Recommended: fix them, one commit each, checked by an independent agent.
- [ ] **P2** [decide] Delete stale remote branches `region_slice`, `chelsa_links`, `extract_benchmark`, `codereview` and the merged `speedreview2`? Options: delete them, or keep for Michela to inspect. Recommended: delete them (keep `dataset_list`).
- [ ] **P3** [decide] Prepare a CRAN release (2.3.0) from `dev`? Options: release after PR #105 and the Krapp2021 fix, or wait for more changes.

**Done**
- Follow-up to the speed review (`speedreview2`): PR #106 merged (`a949648`), 2026-12-06; merged as is, so an invalid `directions` errors whenever `nn_interpol`/`buffer` is used.
- Krapp2021 biome: fix the file and publish a new Zenodo version 2.3.0, rather than work around it in `region_series()`; leave the `dataset_list` branch alone (Andrea's decisions), 2026-12-06.
- Add `make_custom_nc()` and the `region_series()` custom netCDF fast path (co-authored with Michela Leonardi): PR #103 (`7e18419`), 2026-12-06.
- Require `terra (>= 1.9-1)` (Andrea's decision): PR #104 (`9018ce8`), 2026-12-06.
