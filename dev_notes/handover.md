# pastclim: handover

Updated 2026-12-06 (laptopX1). For the next session: read this and
`summary.md` first. History is in `progress.md`; designs and reports are listed
in `README.md`.

## Branches

| branch | purpose | base | pushed | merged |
|---|---|---|---|---|
| `dev` | active development branch (`2.2.0.9013`, `a6d21e8`) | `main` | yes | — |
| `speedreview` | December 2026 speed review: 11 fix commits, report, version `2.2.0.9014` (last fix `c3824b2`) | `dev` `a6d21e8` | **no** (local; worktree `/media/andrea/annex/tmp/claude/pastclim/wt` on laptopX1) | — |
| `dataset_list` | hosts updated `dataset_list_included.csv` for `update_dataset_list()` — **keep** | — | yes | — |
| `region_slice` | Michela's crop-before-mask change (already cherry-picked in PR #97) | `dev` | yes | cherry-picked (#97) |
| `chelsa_links` | Michela's `chelsa01` URL test (returns 404 on both Switch hosts; TraCE21k stays on `chelsav1`) | `dev` | yes | obsolete (do not merge) |

## Next tasks

The next steps of `summary.md`, in the same order and with the same labels.

### 1. **P1** [review] Review `speedreview`, then push it and open a PR into `dev`

- **Branch:** `speedreview` (local only, on laptopX1).
- **Read first:** `dev_notes/code_review_2026-12.md` (checklist, behaviour
  changes, numbers).
- **Do:** Andrea ticks the commits in the report; after Andrea's go-ahead,
  push (`git push -u origin speedreview`) and open a PR into `dev` with the
  report as its description. The version bump (`2.2.0.9014`) is already on
  the branch (`e6e9d2d`): do not bump again in this PR. `dev` requires one
  approving review; CLI merges after the go-ahead use
  `gh pr merge <n> --squash --delete-branch --admin`.
- **Check:** CI green on all platforms; `lintr::lint_package()` clean on CI.
- **Done when:** the PR is merged into `dev`, and the worktree
  `/media/andrea/annex/tmp/claude/pastclim/wt` is removed
  (`git worktree remove`).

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

### 3. **P3** [decide] Prepare next CRAN release from `dev`?

- **Branch:** `dev` → `main` via release PR (load `submit-to-cran` skill only
  when Andrea explicitly asks).
- **Read first:** `NEWS.md`, `DESCRIPTION`.
- **Do:** Once `speedreview` is merged and Andrea confirms `dev` is ready, run
  the `submit-to-cran` checklist (R CMD check `--as-cran`, spelling, URLs,
  win/mac-builder, R-hub).
- **Done when:** Package passes all CRAN pre-submission checks.

### 4. **P3** [claude] Speed up `location_slice()` over many time steps

- **Branch:** new, from `dev` after `speedreview` is merged.
- **Read first:** `dev_notes/code_review_2026-12.md`, "Findings not fixed".
- **Do:** in `extract_cell_layer()`, read layer by layer (one
  `terra::extract()` per layer, about 10 ms each) when there are few cells
  per layer, and the cells-by-layers matrix otherwise; benchmark 2000
  locations over Krapp2021 (21 s now) following the `benchmarking` skill.
- **Done when:** a gain above 5% with identical outputs, or recorded as
  tried.

## Desktop queue

None currently queued.

## Backlog

- `location_series()` rejects integer cell numbers (`inherits(x,
  "numeric")`); `is.numeric(x)` would accept them, as
  `location_slice_from_region_series()` does.
- `region_series()` for `biome` spends most of its time in terra's per-layer
  `levels<-`/`coltab<-` (2.4 of 3.3 s for Krapp2021); terra-bound.
- Optional: confirm the indicative laptop numbers of PR #97, PR #98 and
  `speedreview` on the quiet desktop (`manica01`) if publishable timings are
  ever needed; the full `get_land_mask("Krapp2021")` with the new code was
  never timed (the laptop ran low on memory).
- Note on `gh` CLI: use `gh api repos/EvolEcolGroup/pastclim/issues/...`
  rather than `gh issue view` (which fails on deprecated GraphQL
  `projectCards`).
- Note on local lint: `lintr::lint_package()` reports 5
  `object_usage_linter` lints in `download_chelsa*.R` when an older pastclim
  is installed in the user library; CI (which installs the local package)
  reports none.
