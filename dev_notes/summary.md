# pastclim: summary

Updated 2026-12-07 (laptopX1), after PR #108 was merged and PR #109 was opened. One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## pastclim: dramanica/claude_jobs#29

Dataset URL fixes, October 2026 code review resolution, pure-R/`terra` performance optimizations, CHELSA 2.1 COG migration, regional custom netCDF caching (`make_custom_nc()`), and a December 2026 speed review.

**Status.** PR #108 (CodeRabbit's 4 minor comments on PR #105) is merged into `dev` (`5253b21`, `2.2.0.9020`). PR #109 fixes the parallel workers of `n_cores`: on Linux and macOS, forked workers of `region_series()` (CHELSA `_vsi`) and `make_custom_nc()` hung for ever when they wrote to disk after the session had filled GDAL's pool of threads, and on Windows each worker was sent 41.7 MB (about 3 s per call with 4 workers); 2020 tests pass, CI is green, two independent checks passed and CodeRabbit found nothing; it waits for Andrea's review. See `dev_notes/handover.md`.

PR #105 fixes, from CodeRabbit's two reviews: parallel VRT extraction found its bands by matching time steps (wrong bands after `time_bp<-`), ignored `max_values`, lost a caller's `NAflag<-`/`scoff<-`, and sent PSOCK workers the whole frame; the workers and the VRT probe overwrote GDAL options set by the user; `make_custom_nc()` broke positional calls and overrode `strategy = "per_variable"`; the VRT probe needed sf >= 1.0-10. The independent check also found that rasters from several sources stopped with an error with `n_cores > 1`. The parallel path is as fast as before (26.4 s vs 27.4 s for 20000 locations over a local 24-band VRT, laptop, within the run-to-run range).

`dev` has PR #102 (the speed review), PR #103 (`make_custom_nc()`, co-authored with Michela Leonardi), PR #104 (`terra (>= 1.9-1)`), PR #106 (the speed review follow-up: Krapp2021 slices of 100 global locations 2313 s → 6.4 s), PR #105, PR #107 and PR #108 merged, and `0` open GitHub issues. The Krapp2021 biome file v1.2.2 stored the sea as -2147483648 without a declared missing value, so `nn_interpol`/`buffer` gave `NA` for many coastal locations and `distance_from_sea("Krapp2021")` stopped with an error; v2.3.0 declares it missing (data unchanged), and users get it by downloading the file again (NEWS).

**Next steps**
- [ ] **P2** [review] Merge PR #109 (`crop_vrt_fixes`: forked workers no longer hang when they write after GDAL's pool of threads is full, in `region_series()` and `make_custom_nc()`; arguments forced and `ext`/`crop` not sent to PSOCK workers; spilled crops written once; 2020 tests pass): done when merged.
- [ ] **P3** [andrea] Revoke the Zenodo token (`~/.config/zenodo/token` on laptopX1) now that v2.3.0 is published, unless more uploads are planned: done when revoked and the file deleted.
- [ ] **P3** [decide] Prepare a CRAN release (2.3.0) from `dev`? Options: release once PR #109 is merged (recommended: it fixes a hang of the new `n_cores`; PR #105 and the Krapp2021 fix are in), or wait for more changes.

**Done**
- PR #108 merged (`5253b21`), its worktree and branch removed, 2026-12-07.
