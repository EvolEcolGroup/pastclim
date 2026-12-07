# pastclim: summary

Updated 2026-12-07 (laptopX1), after PR #108 (CodeRabbit's 4 minor comments on PR #105) was opened. One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## pastclim: dramanica/claude_jobs#29

Dataset URL fixes, October 2026 code review resolution, pure-R/`terra` performance optimizations, CHELSA 2.1 COG migration, regional custom netCDF caching (`make_custom_nc()`), and a December 2026 speed review.

**Status.** PR #107 is merged into `dev` (`a51b798`, `2.2.0.9019`, CI green): pastclim now uses the fixed Krapp2021 biome file, published as version 2.3.0 of the Zenodo record (record 24906555), after PR #105 (CHELSA VRT speed-ups, `n_cores`, CHELSA 2.1 at 1m/2m/4m/8m). PR #108 fixes the 4 minor CodeRabbit comments left on PR #105, and CodeRabbit's one comment on #108 itself (2006 tests pass, CI green, independent check passed); it waits for Andrea's review. See `dev_notes/handover.md`.

PR #105 fixes, from CodeRabbit's two reviews: parallel VRT extraction found its bands by matching time steps (wrong bands after `time_bp<-`), ignored `max_values`, lost a caller's `NAflag<-`/`scoff<-`, and sent PSOCK workers the whole frame; the workers and the VRT probe overwrote GDAL options set by the user; `make_custom_nc()` broke positional calls and overrode `strategy = "per_variable"`; the VRT probe needed sf >= 1.0-10. The independent check also found that rasters from several sources stopped with an error with `n_cores > 1`. The parallel path is as fast as before (26.4 s vs 27.4 s for 20000 locations over a local 24-band VRT, laptop, within the run-to-run range).

`dev` has PR #102 (the speed review), PR #103 (`make_custom_nc()`, co-authored with Michela Leonardi), PR #104 (`terra (>= 1.9-1)`), PR #106 (the speed review follow-up: Krapp2021 slices of 100 global locations 2313 s → 6.4 s), PR #105 and PR #107 merged, and `0` open GitHub issues. The Krapp2021 biome file v1.2.2 stored the sea as -2147483648 without a declared missing value, so `nn_interpol`/`buffer` gave `NA` for many coastal locations and `distance_from_sea("Krapp2021")` stopped with an error; v2.3.0 declares it missing (data unchanged), and users get it by downloading the file again (NEWS).

**Next steps**
- [ ] **P2** [review] Merge PR #108 (`cr105_followup`: overview sizes read from the source, spilled parallel crops in terra's `tempdir` as `spat_*.tif`, `n_cores` above the integer limit rejected, no partial VRT left on failure; 2006 tests pass, CI green, independent check passed): done when merged.
- [ ] **P3** [andrea] Revoke the Zenodo token (`~/.config/zenodo/token` on laptopX1) now that v2.3.0 is published, unless more uploads are planned: done when revoked and the file deleted.
- [ ] **P3** [decide] Prepare a CRAN release (2.3.0) from `dev`? Options: release now (PR #105 and the Krapp2021 fix are in), or wait for more changes.

**Done**
- Merged branches `chelsa-vrt-speed`, `speedreview2` and `krapp_biome_na` deleted (origin and local; the older stale branches were already gone), 2026-12-07.
- terra report filed by Andrea as rspatial/terra#2252, 2026-12-06.
- PR #107 merged (`a51b798`; CodeRabbit's one comment fixed in `759f709`), 2026-12-07.
- PR #105 merged (`bfd4f22`), 2026-12-06.
