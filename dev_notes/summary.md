# pastclim: summary

Updated 2026-12-06 (laptopX1), after `speedreview2` was opened as PR #106. One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## pastclim: dramanica/claude_jobs#29

Dataset URL fixes, October 2026 code review resolution, pure-R/`terra` performance optimizations, CHELSA 2.1 COG migration, regional custom netCDF caching (`make_custom_nc()`), and a December 2026 speed review.

**Status.** The follow-up to the December 2026 speed review is open as PR #106 (`speedreview2` into `dev`, version `2.2.0.9017`), with 1637 tests passing locally, outputs identical to `dev`, and five independent agent checks done. Headline: `location_slice()` of 100 global locations over Krapp2021 2313 s → 6.4 s, and of 2000 locations over Barreto2023 145 s → 5.8 s (laptop, indicative). It waits for Andrea's review and one decision (`directions`); see `dev_notes/handover.md` and the last section of `dev_notes/code_review_2026-12.md`.

The branch reads the layers of a NetCDF series in windows sized to the file: windows of up to 128 consecutive layers for files chunked by single time steps (Krapp2021, Beyer2020), which avoids GDAL decompressing every layer again for every cell when the cells span the globe (the 39-minute case), and one window per chunk for files chunked over many time steps (Barreto2023: 715 steps). Custom datasets, which `region_series()` opens with `terra::sds()` since PR #103, are read by the chunks of their file too. Sources that are not NetCDF files (the CHELSA VRTs) keep `dev`'s single call. It also reads the neighbours of `nn_interpol` with the locations (1.5x for series), reads the `biome` categories from one layer (about 3 s less), and lets `location_series()` take integer cell numbers. Krapp2021 slices of 2000 locations take 10.6 s instead of 19.2 s, with half the memory.

`dev` has PR #102 (the speed review), PR #103 (`make_custom_nc()`, co-authored with Michela Leonardi) and PR #104 (`terra (>= 1.9-1)`) merged, and `0` open GitHub issues. `make_custom_nc()` took 910 s to write two `Barreto2023` variables cropped to Europe (one laptop run, not profiled).

**Next steps**
- [ ] **P2** [review] Review and merge PR #106 (`speedreview2`); decide whether an invalid `directions` should error whenever `nn_interpol`/`buffer` is used (recommended: keep the error, add a NEWS item) or only when a location needs neighbours: done when merged into `dev`.
- [ ] **P2** [decide] Delete stale remote branches `region_slice` and `chelsa_links` (and `extract_benchmark`, `codereview`, then `speedreview2` once merged)? Options: delete them, or keep for Michela to inspect. Recommended: delete them (keep `dataset_list`).
- [ ] **P3** [decide] Set an `NAflag` for the sea cells (-2147483648) of the Krapp2021 biome file, or ignore non-category values in the modal biome? They make many coastal locations `NA` with `nn_interpol`/`buffer` (also on `dev`). Recommended: set `NAflag` in `region_series()`.
- [ ] **P3** [decide] Prepare a CRAN release from `dev`? Options: release after PR #106, or wait for more changes.

**Done**
- Barreto2023 regression of the layer windows fixed and `speedreview2` finished (merged with `dev`, benchmarked, checked): PR #106 opened, 2026-12-06.
- Add `make_custom_nc()` and the `region_series()` custom netCDF fast path (co-authored with Michela Leonardi): PR #103 (`7e18419`), 2026-12-06.
- Require `terra (>= 1.9-1)` (Andrea's decision): PR #104 (`9018ce8`), 2026-12-06.
- December 2026 speed review, with CodeRabbit's review addressed: PR #102 (`a784023`), 2026-12-06.
