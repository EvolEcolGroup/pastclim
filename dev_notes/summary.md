# pastclim: summary

Updated 2026-12-06 (laptopX1), after CodeRabbit's comments on PR #105 were fixed and the Krapp2021 biome file was published on Zenodo. One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## pastclim: dramanica/claude_jobs#29

Dataset URL fixes, October 2026 code review resolution, pure-R/`terra` performance optimizations, CHELSA 2.1 COG migration, regional custom netCDF caching (`make_custom_nc()`), and a December 2026 speed review.

**Status.** PR #105 (CHELSA VRT speed-ups, `n_cores`, CHELSA 2.1 at 1m/2m/4m/8m) is merged into `dev` (`bfd4f22`, `2.2.0.9018`, CI green), with 4 minor CodeRabbit comments left for a follow-up. PR #107 points pastclim at the fixed Krapp2021 biome file, published as version 2.3.0 of the Zenodo record (record 24906555); it waits for Andrea's review. See `dev_notes/handover.md`.

PR #105 fixes, from CodeRabbit's two reviews: parallel VRT extraction found its bands by matching time steps (wrong bands after `time_bp<-`), ignored `max_values`, lost a caller's `NAflag<-`/`scoff<-`, and sent PSOCK workers the whole frame; the workers and the VRT probe overwrote GDAL options set by the user; `make_custom_nc()` broke positional calls and overrode `strategy = "per_variable"`; the VRT probe needed sf >= 1.0-10. The independent check also found that rasters from several sources stopped with an error with `n_cores > 1`. The parallel path is as fast as before (26.4 s vs 27.4 s for 20000 locations over a local 24-band VRT, laptop, within the run-to-run range).

`dev` has PR #102 (the speed review), PR #103 (`make_custom_nc()`, co-authored with Michela Leonardi), PR #104 (`terra (>= 1.9-1)`), PR #106 (the speed review follow-up: Krapp2021 slices of 100 global locations 2313 s → 6.4 s) and PR #105 merged, and `0` open GitHub issues. The Krapp2021 biome file v1.2.2 stores the sea as -2147483648 without a declared missing value, so `nn_interpol`/`buffer` give `NA` for many coastal locations and `distance_from_sea("Krapp2021")` stops with an error; v2.3.0 declares it missing (data unchanged).

**Next steps**
- [ ] **P2** [review] Merge PR #107 (`krapp_biome_na`: the Krapp2021 biome file v2.3.0, with the sea declared missing; 1992 tests pass, independent check passed) once CI and CodeRabbit are clean: done when merged.
- [ ] **P2** [decide] Delete stale remote branches `region_slice`, `chelsa_links`, `extract_benchmark`, `codereview` and the merged `speedreview2` and `chelsa-vrt-speed`? Options: delete them, or keep for Michela to inspect. Recommended: delete them (keep `dataset_list`).
- [ ] **P3** [claude] Fix the 4 minor CodeRabbit comments of PR #105's third review (temporary folder and file names of parallel crops, ceiling division for overview sizes, `n_cores` above the integer limit) in a follow-up PR: done when merged.
- [ ] **P3** [decide] File the terra report `dev_notes/terra_naflag_copy.md` (`NAflag<-` changes every copy of a raster; reprex and tested fix included) on rspatial/terra? Recommended: file it.
- [ ] **P3** [andrea] Revoke the Zenodo token (`~/.config/zenodo/token` on laptopX1) now that v2.3.0 is published, unless more uploads are planned: done when revoked and the file deleted.
- [ ] **P3** [decide] Prepare a CRAN release (2.3.0) from `dev`? Options: release after PR #105 and the Krapp2021 fix, or wait for more changes.

**Done**
- PR #105 merged (`bfd4f22`), 2026-12-06.
- CodeRabbit's comments on PR #105 fixed, one commit each, plus the multi-source bug (`97c4cf0`, pushed), 2026-12-06.
- Krapp2021 biome v2.3.0 published on Zenodo (record 24906555, DOI 10.5281/zenodo.24906555; Andrea published the draft), 2026-12-06.
