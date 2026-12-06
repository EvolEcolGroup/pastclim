# pastclim: summary

Updated 2026-12-06 (laptopX1gen14), after PR #103 was merged. One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## pastclim: dramanica/claude_jobs#29

Dataset URL fixes, October 2026 code review resolution, pure-R/`terra` performance optimizations, CHELSA 2.1 COG migration, regional custom netCDF caching (`make_custom_nc()`), and a December 2026 speed review.

**Status.** `dev` (`2.2.0.9016`, `7e18419`) has PR #102 (December 2026 speed review), PR #104 (`terra >= 1.9-1`), and PR #103 (`make_custom_nc()` and `region_series()` custom netCDF fast path, co-authored with Michela Leonardi) merged, with `0` open GitHub issues. Headline: `df_from_region_series()` over a world-wide Beyer2020 series 123 s → 13.6 s (laptop, indicative). A follow-up on reading many time steps is on the local branch `speedreview2` (laptopX1); see `dev_notes/handover.md` and `dev_notes/code_review_2026-12.md`.

The review profiled the main functions on Beyer2020 (72 steps) and Krapp2021 (800 steps). Point extraction now reads each cell once, for the time steps needed only (`location_series()` 1.9x faster with a third of the memory), the closest time step is found by binary search (25x), `df_from_region_series()` binds once (9x), the land and ice masks take one `classify()` pass, and `delta_downscale()` clamps in one pass. Independent agent checks found a regression in the `delta_downscale()` limits and an older bug (locations outside a cropped raster took the value of its first cell with `nn_interpol`/`buffer`), both fixed. CodeRabbit found that longitude/latitude locations in projected custom datasets were no longer projected (fixed in `1222bfe`, which also fixes `nn_interpol`/`buffer` for them); its point on sparse reads was deferred (not a regression with terra >= 1.9-50).

`dev` has the eight PRs of the 2026-12-05 session (#92, #94, #95, #97, #98, #99, #100, #101) plus PRs #102, #104, and #103 merged, and `0` open GitHub issues.

**Next steps**
- [ ] **P2** [claude] Finish `speedreview2` (13 local commits: layer windows in `extract_cell_layer()`, neighbours in one pass, `biome` levels from one layer; `location_slice()` over Krapp2021 19 → 8–12 s): fix its regression on Barreto2023 (up to 4x slower than before the windows), move it onto `dev`, benchmark and open a PR: done when merged without regressions, or recorded as tried.
- [ ] **P2** [decide] Delete stale remote branches `region_slice` and `chelsa_links` (and `extract_benchmark`, `codereview`)? Options: delete them, or keep for Michela to inspect. Recommended: delete them (keep `dataset_list`).
- [ ] **P3** [decide] Prepare a CRAN release from `dev`? Options: release after `speedreview2`, release now, or wait for more changes.

**Done**
- Add `make_custom_nc()` and `region_series()` custom netCDF fast path / single-pass crop+mask (co-authored with Michela Leonardi): PR #103 (`7e18419`), 2026-12-06.
- Require `terra (>= 1.9-1)` (Andrea's decision): PR #104 (`9018ce8`), 2026-12-06.
- December 2026 speed review, with CodeRabbit's review addressed: PR #102 (`a784023`), 2026-12-06.
- Restrict CI live URL validity tests to `test-coverage` workflow and skip on CRAN (closes #77): PR #101 (`99aa7a8`), 2026-12-05.
