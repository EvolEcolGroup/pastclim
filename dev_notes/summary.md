# pastclim: summary

Updated 2026-12-06 (laptopX1). One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## pastclim: dramanica/claude_jobs#29

Dataset URL fixes, October 2026 code review resolution, pure-R/`terra` performance optimizations, CHELSA 2.1 COG migration, and a December 2026 speed review.

**Status.** The speed review is on the local branch `speedreview` (`2.2.0.9014`, not pushed): 11 fix commits on `dev` `a6d21e8`, 1508 tests passing, outputs identical to `dev` except four behaviour changes decided by Andrea. Headline: `df_from_region_series()` over a world-wide Beyer2020 series 123 s → 13.6 s (laptop, indicative). See `dev_notes/handover.md` and `dev_notes/code_review_2026-12.md`.

The review profiled the main functions on Beyer2020 (72 steps) and Krapp2021 (800 steps). Point extraction now reads each cell once, for the time steps needed only (`location_series()` 1.9x faster with a third of the memory), the closest time step is found by binary search (25x), `df_from_region_series()` binds once (9x), the land and ice masks take one `classify()` pass, and `delta_downscale()` clamps in one pass. An independent agent check found a regression in the `delta_downscale()` limits (fixed) and an older bug (locations outside a cropped raster took the value of its first cell with `nn_interpol`/`buffer`; fixed). Behaviour changes: rows of `df_from_region_series()` numbered 1..n, a clear error for `NA` dates, an error for non-numeric coordinates also with `buffer = TRUE`, and the cell-1 fix.

`dev` (`2.2.0.9013`) has all eight PRs of the previous session (#94, #95, #92, #97, #98, #99, #100, #101) merged with green CI, and `0` open GitHub issues.

**Next steps**
- [ ] **P1** [review] Review `speedreview` (checklist in `dev_notes/code_review_2026-12.md`), then push it and open a PR into `dev`: 11 fixes, version already bumped to `2.2.0.9014`.
- [ ] **P2** [decide] Delete stale remote branches `region_slice` and `chelsa_links` (and `extract_benchmark`, `codereview`)? Options: delete them, or keep for Michela to inspect. Recommended: delete them (keep `dataset_list`).
- [ ] **P3** [decide] Prepare a CRAN release from `dev` once `speedreview` is merged? Options: release then via `submit-to-cran`, or wait for more changes.
- [ ] **P3** [claude] Try layer-by-layer reads in `extract_cell_layer()` for `location_slice()` over many time steps (21 s for 2000 locations over Krapp2021): done when a gain above 5% with identical outputs, or recorded as tried.

**Done**
- December 2026 speed review on local branch `speedreview` (`1e6dbcf`..`c3824b2`, report `d300fa3`), 2026-12-06.
- Restrict CI live URL validity tests to `test-coverage` workflow and skip on CRAN (closes #77): PR #101 (`99aa7a8`), 2026-12-05.
- Derive `get_land_mask()` from any downloaded variable for `Barreto2023`/`WorldClim`/`paleoclim` (closes #78): PR #100 (`c403419`), 2026-12-05.
