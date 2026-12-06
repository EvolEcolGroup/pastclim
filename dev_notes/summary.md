# pastclim: summary

Updated 2026-12-06 (laptopX1), after PR #102 was merged. One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## pastclim: dramanica/claude_jobs#29

Dataset URL fixes, October 2026 code review resolution, pure-R/`terra` performance optimizations, CHELSA 2.1 COG migration, and a December 2026 speed review.

**Status.** The December 2026 speed review is merged into `dev` as PR #102 (`a784023`, `2.2.0.9014`), with all 12 CI checks green and CodeRabbit's comments resolved. Headline: `df_from_region_series()` over a world-wide Beyer2020 series 123 s → 13.6 s (laptop, indicative). A follow-up on reading many time steps is on the local branch `speedreview2` (laptopX1); see `dev_notes/handover.md` and `dev_notes/code_review_2026-12.md`.

The review profiled the main functions on Beyer2020 (72 steps) and Krapp2021 (800 steps). Point extraction now reads each cell once, for the time steps needed only (`location_series()` 1.9x faster with a third of the memory), the closest time step is found by binary search (25x), `df_from_region_series()` binds once (9x), the land and ice masks take one `classify()` pass, and `delta_downscale()` clamps in one pass. Independent agent checks found a regression in the `delta_downscale()` limits and an older bug (locations outside a cropped raster took the value of its first cell with `nn_interpol`/`buffer`), both fixed. CodeRabbit found that longitude/latitude locations in projected custom datasets were no longer projected (fixed in `1222bfe`, which also fixes `nn_interpol`/`buffer` for them); its point on sparse reads was deferred (not a regression with terra >= 1.9-50).

`dev` has the eight PRs of the 2026-12-05 session (#92, #94, #95, #97, #98, #99, #100, #101) and PR #102 merged with green CI, and `0` open GitHub issues.

**Next steps**
- [ ] **P2** [claude] Finish `speedreview2` (layer-window reads in `extract_cell_layer()`, 13 local commits on the pre-merge branch): move it onto `dev`, benchmark on Krapp2021 and Barreto2023 against `dev` (2000 locations over many steps: 21 s), and open a PR: done when a gain above 5% with identical outputs is merged, or recorded as tried.
- [ ] **P2** [decide] Delete stale remote branches `region_slice` and `chelsa_links` (and `extract_benchmark`, `codereview`)? Options: delete them, or keep for Michela to inspect. Recommended: delete them (keep `dataset_list`).
- [ ] **P3** [decide] Require `terra (>= 1.9-1)`? On 1.8-93 to 1.9-0, longitude/latitude-named columns holding projected values on a projected custom dataset stop with a cryptic error (as before PR #102). Options: raise the requirement, wrap `terra::vect()` in `tryCatch()`, or leave it. Recommended: raise it at the next release.
- [ ] **P3** [decide] Prepare a CRAN release from `dev`? Options: release after `speedreview2`, release now, or wait for more changes.

**Done**
- December 2026 speed review, with CodeRabbit's review addressed: PR #102 (`a784023`), 2026-12-06.
- Restrict CI live URL validity tests to `test-coverage` workflow and skip on CRAN (closes #77): PR #101 (`99aa7a8`), 2026-12-05.
