# pastclim: summary

Updated 2026-12-08 (manica01), after PR #109 was merged and PR #110 was opened. One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## pastclim: dramanica/claude_jobs#29

Dataset URL fixes, October 2026 code review resolution, pure-R/`terra` performance optimizations, CHELSA 2.1 COG migration, regional custom netCDF caching (`make_custom_nc()`), and a December 2026 speed review.

**Status.** PR #109 (forked workers of `n_cores` no longer hang) is merged into `dev` (`f2c8ad5`, `2.2.0.9021`). PR #110 fixes the VRTs of virtual CHELSA datasets built by pastclim 2.2.0, which point to CHELSA urls that now give 404 and which users had to delete by hand: they now have new names (`v1.1.0`), so `download_dataset()` rebuilds them and `clean_data_path()` removes the old ones, and a read whose remote files cannot be reached explains how to rebuild them; the full suite passes (desktop) and it waits for Andrea's review. See `dev_notes/handover.md`.

PR #105 fixes, from CodeRabbit's two reviews: parallel VRT extraction found its bands by matching time steps (wrong bands after `time_bp<-`), ignored `max_values`, lost a caller's `NAflag<-`/`scoff<-`, and sent PSOCK workers the whole frame; the workers and the VRT probe overwrote GDAL options set by the user; `make_custom_nc()` broke positional calls and overrode `strategy = "per_variable"`; the VRT probe needed sf >= 1.0-10. The independent check also found that rasters from several sources stopped with an error with `n_cores > 1`. The parallel path is as fast as before (26.4 s vs 27.4 s for 20000 locations over a local 24-band VRT, laptop, within the run-to-run range).

`dev` has PR #102 (the speed review), PR #103 (`make_custom_nc()`, co-authored with Michela Leonardi), PR #104 (`terra (>= 1.9-1)`), PR #106 (the speed review follow-up: Krapp2021 slices of 100 global locations 2313 s → 6.4 s), PR #105, PR #107 and PR #108 merged, and `0` open GitHub issues. The Krapp2021 biome file v1.2.2 stored the sea as -2147483648 without a declared missing value, so `nn_interpol`/`buffer` gave `NA` for many coastal locations and `distance_from_sea("Krapp2021")` stopped with an error; v2.3.0 declares it missing (data unchanged), and users get it by downloading the file again (NEWS).

**Next steps**
- [ ] **P2** [review] Merge PR #110 (`stale_vrt`: VRTs of virtual CHELSA datasets renamed `v1.1.0` so stale ones from 2.2.0 are rebuilt and cleaned; clearer error for unreachable remote files): done when merged.
- [ ] **P3** [cleanup] Remove PR #109's worktree `wt_cvp` and scratch libraries on laptopX1, and the old HYDE branches (`hyde-zenodo`, `fix_hyde`, `hyde_fix`, already in `dev` via PR #94) with Andrea's OK: done when removed.
- [ ] **P3** [andrea] Revoke the Zenodo token (`~/.config/zenodo/token` on laptopX1) now that v2.3.0 is published, unless more uploads are planned: done when revoked and the file deleted.
- [ ] **P3** [decide] Prepare a CRAN release (2.3.0) from `dev`? Options: release once PR #110 is merged (recommended: CRAN users' virtual CHELSA datasets are broken until then), or wait for more changes.

**Done**
- PR #109 merged (`f2c8ad5`), 2026-12-07.
