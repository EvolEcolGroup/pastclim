# pastclim: handover

Updated 2026-12-06 (laptopX1), after PR #102 was merged. For the next session: read this and
`summary.md` first. History is in `progress.md`; designs and reports are listed
in `README.md`.

## Branches

| branch | purpose | base | pushed | merged |
|---|---|---|---|---|
| `dev` | active development branch (`2.2.0.9014`, `6b2c3c1`, PR #102 merged) | `main` | yes | — |
| `terra_requirement` | require `terra (>= 1.9-1)`, version `2.2.0.9015` (PR #104) | `dev` `6b2c3c1` | yes | — |
| `speedreview2` | follow-up to the speed review: how many layers `extract_cell_layer()` reads per call (windows of at most 128 consecutive layers), locations and neighbours read in one pass, integer cell numbers in `location_series()` (13 commits, tip `73e727e`) | `speedreview` `3e5875a` (before the squash merge) | **no** (local; worktree `/media/andrea/annex/tmp/claude/pastclim/wt` on laptopX1) | — |
| `dataset_list` | hosts updated `dataset_list_included.csv` for `update_dataset_list()` — **keep** | — | yes | — |
| `region_slice` | Michela's crop-before-mask change (already cherry-picked in PR #97) | `dev` | yes | cherry-picked (#97) |
| `chelsa_links` | Michela's `chelsa01` URL test (returns 404 on both Switch hosts; TraCE21k stays on `chelsav1`) | `dev` | yes | obsolete (do not merge) |

PR #102 was squash-merged: the commit hashes in `code_review_2026-12.md`
are those of the PR's commits (listed on the PR's page on GitHub; locally,
`1e6dbcf`..`3e5875a` are still ancestors of `speedreview2`).

## Next tasks

The next steps of `summary.md`, in the same order and with the same labels.

### 1. **P2** [claude] Finish `speedreview2`: fix its Barreto2023 regression, then open a PR into `dev`

- **Branch:** `speedreview2` (local only, on laptopX1; worktree
  `/media/andrea/annex/tmp/claude/pastclim/wt`), 13 commits on the
  pre-merge `speedreview` tip `3e5875a`, made on 2026-12-06 before PR #102
  was merged.
- **What it has** (laptop, indicative, outputs identical to its base):
  - `c18df76`, `395803d`, `de10533`: `extract_cell_layer()` reads aligned
    windows of at most 128 consecutive layers, sized by a cost model
    (`layer_chunk_size()`: a fixed cost per call plus the span of each window
    times its blocks, from `terra::fileBlocksize()`). GDAL reads a cell in
    every layer from the first to the last of a call, and past about 350
    layers decompresses each NetCDF chunk again for every cell: 100 global
    locations over Krapp2021 took 171 s on `dev`.
  - `787376b`: locations and their neighbours are read in one pass with
    `nn_interpol` (the second pass cost as much as the first).
  - `af21058`: the `biome` categories are read from the first layer only
    (`levels()` of all 800 layers of Krapp2021 took 1.4 s, twice per call).
  - `221732f`, `786b346`: `location_series()` accepts integer cell numbers
    but still rejects a numeric matrix; `2d3c905`, `467a7be`: a hang and a
    mapping bug in the new code, with tests; `73e727e`: a
    `.claude/CLAUDE.md` with these notes.
  - Gains: `location_slice()` of 2000 locations over Krapp2021 19.0 s →
    about 8–12 s, peak memory 613 → 325 MB; Beyer2020 2.3 → 1.6 s;
    `location_series()` unchanged (within 2%).
- **Open problem: the windows regress on Barreto2023** (5001 layers,
  NetCDF chunks of 715 time steps × 22 × 52 cells, deflate 9). Extraction
  only, `af21058` → tip: a 20-location series 2.35 s → 9.32 s (0.13 →
  0.71 GB), 100 global locations 2.11 → 3.81 s, 2000-location slice 3.93 →
  9.28 s. The cost model assumes chunks of one layer (as Krapp2021); with
  715-step chunks, every window of 128 layers decompresses whole chunks.
  Options noted: make the cost aware of the time chunk (read it with
  `ncdf4`), sort cells by block, or cap windows by bytes rather than
  layers. Krapp2021 and Beyer2020 gains must stay.
- **Also slow, outside pastclim:** opening a Barreto2023 variable takes
  40–60 s in `terra::rast()`, which loops over every year back to 1970 for
  each layer's date; Andrea's PR rspatial/terra#2249 fixes it (0.24 s).
  Time Barreto2023 extraction with the series opened once.
- **Drafts from that session** (in
  `/media/andrea/annex/tmp/claude/claude-1000/s/721385872451/scratchpad/`):
  `verify2_brief.md` (brief for the independent check), `report_followup.md`
  (a follow-up section for `code_review_2026-12.md`, with placeholders)
  and `edit_report.py`.
- **Do:** move the commits onto `dev` (e.g. a new branch from `dev` and
  `git cherry-pick 3e5875a..speedreview2`; a test merge conflicts only in
  `NEWS.md` and `tests/testthat/test_location_slice_from_region_series.R`,
  where both sides add at the same place: keep both). Fix the Barreto2023
  regression in new commits; benchmark Barreto2023, Krapp2021 and Beyer2020
  against `dev` following the `benchmarking` skill (outputs identical); run
  the independent check, the full tests, lint, examples and vignettes;
  write the follow-up report; bump the version (`2.2.0.9016` if PR #104 is
  merged first) and open the PR.
- **Done when:** merged with gains on Krapp2021 and Beyer2020 and no
  regression on Barreto2023, or the attempt is recorded.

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
- terra bug, not reported: negative years written to a GeoTIFF come back
  as year 0 (CRAN and master, December 2026).
- Note on CI: the live URL checks in `test-coverage` fail when a data host
  is briefly down (Zenodo and PaleoClim on 2026-12-06); check the host, then
  re-run the failed job (`gh run rerun <id> --failed`).
- Note on local lint: `lintr::lint_package()` reports 5
  `object_usage_linter` lints in `download_chelsa*.R` when an older pastclim
  is installed in the user library; CI (which installs the local package)
  reports none.
