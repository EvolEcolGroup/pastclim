# pastclim: handover

Updated 2026-12-06 (laptopX1), after PR #102 was merged. For the next session: read this and
`summary.md` first. History is in `progress.md`; designs and reports are listed
in `README.md`.

## Branches

| branch | purpose | base | pushed | merged |
|---|---|---|---|---|
| `dev` | active development branch (`2.2.0.9014`, `a784023`, PR #102 merged) | `main` | yes | — |
| `speedreview2` | follow-up to the speed review: how many layers `extract_cell_layer()` reads per call (windows of at most 128 consecutive layers), locations and neighbours read in one pass, integer cell numbers in `location_series()` (13 commits, tip `73e727e`) | `speedreview` `3e5875a` (before the squash merge) | **no** (local; worktree `/media/andrea/annex/tmp/claude/pastclim/wt` on laptopX1) | — |
| `dataset_list` | hosts updated `dataset_list_included.csv` for `update_dataset_list()` — **keep** | — | yes | — |
| `region_slice` | Michela's crop-before-mask change (already cherry-picked in PR #97) | `dev` | yes | cherry-picked (#97) |
| `chelsa_links` | Michela's `chelsa01` URL test (returns 404 on both Switch hosts; TraCE21k stays on `chelsav1`) | `dev` | yes | obsolete (do not merge) |

PR #102 was squash-merged: the commit hashes in `code_review_2026-12.md`
are those of the PR's commits (listed on the PR's page on GitHub; locally,
`1e6dbcf`..`3e5875a` are still ancestors of `speedreview2`).

## Next tasks

The next steps of `summary.md`, in the same order and with the same labels.

### 1. **P2** [claude] Finish `speedreview2` and open a PR into `dev`

- **Branch:** `speedreview2` (local only, on laptopX1; worktree
  `/media/andrea/annex/tmp/claude/pastclim/wt`). Started in the session
  before PR #102 was merged; it has no report or handover of its own yet.
- **Read first:** `dev_notes/code_review_2026-12.md`, "Findings not fixed"
  ("Extraction over many time steps"); the commit messages of
  `speedreview2` (`git log 3e5875a..speedreview2`); the r-coding skill's
  terra note (GDAL decompressing layers again past ~350 layers per call).
- **Do:** move its 13 commits onto `dev` (`a784023`), e.g. a new branch from
  `dev` and `git cherry-pick 3e5875a..speedreview2`; a test merge gives
  conflicts only in `NEWS.md` and
  `tests/testthat/test_location_slice_from_region_series.R` (both sides add
  at the same place; keep both), while the R code merges cleanly with
  `1222bfe` (`project_lonlat_coords()`). Then benchmark against `dev` on
  Krapp2021 and Barreto2023 (2000 locations over many time steps: 21 s on
  `dev`) following the `benchmarking` skill, check outputs are identical,
  bump the version to `2.2.0.9015`, and open the PR.
- **Done when:** a gain above 5% with identical outputs is merged, or the
  attempt is recorded as tried.

### 2. **P2** [decide] Delete stale remote branches `region_slice` and `chelsa_links`?

- **Branch:** remote branches on `origin`.
- **Read first:** `dev_notes/progress.md`.
- **Do:** Ask Andrea whether to delete `origin/region_slice` (already
  cherry-picked in PR #97) and `origin/chelsa_links` (404 `chelsa01` URLs).
  Keep `origin/dataset_list` (used by `update_dataset_list()`). The stale
  `origin/extract_benchmark` (an old copy of `dev`, no commits of its own)
  and `origin/codereview` (merged in #92) could go too.
- **Check:** `git ls-remote --heads origin`.
- **Done when:** Stale branches are deleted or explicitly kept.

### 3. **P3** [decide] Require `terra (>= 1.9-1)`?

- **Branch:** `dev`.
- **Read first:** `dev_notes/code_review_2026-12.md`, "Findings not fixed",
  "terra versions".
- **Do:** On terra 1.8-93 to 1.9-0, a projected custom dataset with
  coordinate columns named longitude/latitude but holding projected values
  makes `project_lonlat_coords()` stop with "Expecting a single string
  value" (`dev` before PR #102 failed the same way). Options: raise the
  requirement in `DESCRIPTION` to `terra (>= 1.9-1)`, or wrap
  `terra::vect()` in `tryCatch()`, or leave it (rare input, old terra).
  Recommended: raise the requirement at the next release.
- **Done when:** decided, and done if needed.

### 4. **P3** [decide] Prepare next CRAN release from `dev`?

- **Branch:** `dev` → `main` via release PR (load `submit-to-cran` skill only
  when Andrea explicitly asks).
- **Read first:** `NEWS.md`, `DESCRIPTION`.
- **Do:** Once Andrea confirms `dev` is ready (after `speedreview2`, or
  without it), run the `submit-to-cran` checklist (R CMD check `--as-cran`,
  spelling, URLs, win/mac-builder, R-hub).
- **Done when:** Package passes all CRAN pre-submission checks.

## Desktop queue

None currently queued.

## Backlog

- `location_series()` rejects integer cell numbers (`inherits(x,
  "numeric")`); fixed on `speedreview2` (`221732f`), not yet on `dev`.
- `region_series()` for `biome` spends most of its time in terra's per-layer
  `levels<-`/`coltab<-` (2.4 of 3.3 s for Krapp2021); terra-bound.
- Optional: confirm the indicative laptop numbers of PR #97, PR #98 and
  `speedreview` on the quiet desktop (`manica01`) if publishable timings are
  ever needed; the full `get_land_mask("Krapp2021")` with the new code was
  never timed (the laptop ran low on memory).
- Note on `gh` CLI: use `gh api repos/EvolEcolGroup/pastclim/issues/...`
  rather than `gh issue view`, and `gh api` for PR edits and merges
  (`gh pr edit` fails on the deprecated GraphQL `projectCards`); e.g.
  `gh api -X PUT repos/EvolEcolGroup/pastclim/pulls/<n>/merge -f
  merge_method=squash` (admin: bypasses the required review).
- Note on CI: the live URL checks in `test-coverage` fail when a data host
  is briefly down (Zenodo and PaleoClim on 2026-12-06); check the host, then
  re-run the failed job (`gh run rerun <id> --failed`).
- Note on local lint: `lintr::lint_package()` reports 5
  `object_usage_linter` lints in `download_chelsa*.R` when an older pastclim
  is installed in the user library; CI (which installs the local package)
  reports none.
