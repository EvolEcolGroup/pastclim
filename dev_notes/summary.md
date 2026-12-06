# pastclim: summary

Updated 2026-12-06 (laptopX1), after CodeRabbit's comments on PR #105 were fixed and the Krapp2021 biome file was published on Zenodo. One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## pastclim: dramanica/claude_jobs#29

Dataset URL fixes, October 2026 code review resolution, pure-R/`terra` performance optimizations, CHELSA 2.1 COG migration, regional custom netCDF caching (`make_custom_nc()`), and a December 2026 speed review.

**Status.** PR #105 (`chelsa-vrt-speed`: CHELSA VRT speed-ups, `n_cores`, coarser CHELSA resolutions) has all of CodeRabbit's comments fixed (`97c4cf0`, checked by two independent agent passes, 1988 tests pass, CI green) and waits for Andrea's merge. The fixed Krapp2021 biome file is published as version 2.3.0 of the Zenodo record (record 24906555); pointing pastclim at it is the next PR, after #105. See `dev_notes/handover.md`.

PR #105 fixes, from CodeRabbit's two reviews: parallel VRT extraction found its bands by matching time steps (wrong bands after `time_bp<-`), ignored `max_values`, lost a caller's `NAflag<-`/`scoff<-`, and sent PSOCK workers the whole frame; the workers and the VRT probe overwrote GDAL options set by the user; `make_custom_nc()` broke positional calls and overrode `strategy = "per_variable"`; the VRT probe needed sf >= 1.0-10. The independent check also found that rasters from several sources stopped with an error with `n_cores > 1`. The parallel path is as fast as before (26.4 s vs 27.4 s for 20000 locations over a local 24-band VRT, laptop, within the run-to-run range).

`dev` has PR #102 (the speed review), PR #103 (`make_custom_nc()`, co-authored with Michela Leonardi), PR #104 (`terra (>= 1.9-1)`) and PR #106 (the speed review follow-up: Krapp2021 slices of 100 global locations 2313 s → 6.4 s) merged, and `0` open GitHub issues. The Krapp2021 biome file v1.2.2 stores the sea as -2147483648 without a declared missing value, so `nn_interpol`/`buffer` give `NA` for many coastal locations and `distance_from_sea("Krapp2021")` stops with an error; v2.3.0 declares it missing (data unchanged).

**Next steps**
- [ ] **P2** [review] Merge PR #105 (`chelsa-vrt-speed`; CI green on `97c4cf0`, all CodeRabbit threads answered): blocks the next item.
- [ ] **P2** [claude] Point pastclim at the new biome file (Zenodo record 24906555: dataset list, `sysdata.rda`, NEWS, repackaging script, a test) on a branch from `dev` after PR #105, and open the PR: done when merged (plan: `~/.claude/plans/sunny-exploring-puddle.md` on laptopX1).
- [ ] **P2** [decide] Delete stale remote branches `region_slice`, `chelsa_links`, `extract_benchmark`, `codereview` and the merged `speedreview2`? Options: delete them, or keep for Michela to inspect. Recommended: delete them (keep `dataset_list`).
- [ ] **P3** [decide] File the terra report `dev_notes/terra_naflag_copy.md` (`NAflag<-` changes every copy of a raster; reprex and tested fix included) on rspatial/terra? Recommended: file it.
- [ ] **P3** [andrea] Revoke the Zenodo token (`~/.config/zenodo/token` on laptopX1) now that v2.3.0 is published, unless more uploads are planned: done when revoked and the file deleted.
- [ ] **P3** [decide] Prepare a CRAN release (2.3.0) from `dev`? Options: release after PR #105 and the Krapp2021 fix, or wait for more changes.

**Done**
- CodeRabbit's comments on PR #105 fixed, one commit each, plus the multi-source bug (`97c4cf0`, pushed), 2026-12-06.
- Krapp2021 biome v2.3.0 published on Zenodo (record 24906555, DOI 10.5281/zenodo.24906555; Andrea published the draft), 2026-12-06.
