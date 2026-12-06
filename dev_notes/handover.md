# pastclim: handover

Updated 2026-12-06 (laptopX1), after `speedreview2` was opened as PR #106.
For the next session: read this and `summary.md` first. History is in
`progress.md`; designs and reports are listed in `README.md`.

## Branches

| branch | purpose | base | pushed | merged |
|---|---|---|---|---|
| `dev` | active development branch (`2.2.0.9016`, `3d96d53`, PRs #102, #103 and #104 merged) | `main` | yes | — |
| `speedreview2` | follow-up to the speed review: windows of layers in `extract_cell_layer()`, chunk-aware reads of `Barreto2023`, neighbours in one pass, `biome` levels from one layer, integer cells in `location_series()`; version `2.2.0.9017` | `dev` `3d96d53` (merged in `aa85e3d` and `594fc4c`) | yes | no (PR #106) |
| `dataset_list` | hosts updated `dataset_list_included.csv` for `update_dataset_list()` — **keep** | — | yes | — |
| `region_slice` | Michela's crop-before-mask change (already cherry-picked in PR #97) | `dev` | yes | cherry-picked (#97) |
| `chelsa_links` | Michela's `chelsa01` URL test (returns 404 on both Switch hosts; TraCE21k stays on `chelsav1`) | `dev` | yes | obsolete (do not merge) |

`speedreview2` started from the pre-squash tip of PR #102 (`3e5875a`); `dev`
was merged into it (`aa85e3d`, with `git merge-tree --merge-base=3e5875a`),
so its PR shows only its own changes; `dev` was merged again after PR #103
(`594fc4c`). Squash-merge it like the others. The hashes in the first
sections of `code_review_2026-12.md` are those of PR #102's commits
(listed on its page on GitHub; locally, `1e6dbcf`..`3e5875a` are
ancestors of `speedreview2`).

## Next tasks

The next steps of `summary.md`, in the same order and with the same labels.

### 1. **P2** [review] Review and merge PR #106 (`speedreview2`), and decide on `directions`

- **Branch:** `speedreview2` (pushed; local worktree
  `/media/andrea/annex/tmp/claude/pastclim/wt` on laptopX1).
- **Read first:** the last section of `dev_notes/code_review_2026-12.md`
  ("Follow-up: branch `speedreview2`"), which is also the PR's description.
- **Decision needed:** since `787376b` reads the neighbours of all locations
  up front, an invalid `directions` gives terra's error whenever
  `nn_interpol` or `buffer` is used, even if no location needs neighbours.
  Keep the error (recommended; then add a NEWS item) or check `directions`
  only when a location needs neighbours?
- **Do:** wait for CI and CodeRabbit; answer its comments (fix in new
  commits, one per fix, each checked by an independent agent); merge with
  `gh api -X PUT repos/EvolEcolGroup/pastclim/pulls/<n>/merge -f
  merge_method=squash` once Andrea approves. Any extra commit that changes
  the built package keeps the single bump (`2.2.0.9017`).
- **Check:** `TMPDIR=/media/andrea/annex/tmp/claude/pastclim/rtmp
  NOT_CRAN=true Rscript -e 'devtools::test()'` (1637 expectations at
  `650a392`).
- **Done when:** merged into `dev`, with the `directions` decision recorded.

### 2. **P2** [decide] Delete stale remote branches `region_slice` and `chelsa_links`?

- **Branch:** remote branches on `origin`.
- **Do:** Ask Andrea whether to delete `origin/region_slice` (already
  cherry-picked in PR #97) and `origin/chelsa_links` (404 `chelsa01` URLs).
  Keep `origin/dataset_list` (used by `update_dataset_list()`). The stale
  `origin/extract_benchmark` (an old copy of `dev`, no commits of its own)
  and `origin/codereview` (merged in #92) could go too. Delete
  `speedreview2` after PR #106 is merged.
- **Check:** `git ls-remote --heads origin`.
- **Done when:** Stale branches are deleted or explicitly kept.

### 3. **P3** [decide] Set an `NAflag` for the sea cells of the `Krapp2021` biome file?

- **Read first:** "Findings not fixed" in the last section of
  `code_review_2026-12.md`.
- **Do:** the sea cells hold -2147483648, not `NA`, so they count in the
  modal biome of `nn_interpol`/`buffer` (many coastal locations come out
  `NA`). Options: set `NAflag` when `region_series()` opens `biome`, or
  ignore values that are not categories in the mode. Same on `dev`.
- **Done when:** decided, and fixed on a branch from `dev` with a test.

### 4. **P3** [decide] Prepare next CRAN release from `dev`?

- **Branch:** `dev` → `main` via release PR (load `submit-to-cran` skill only
  when Andrea explicitly asks).
- **Do:** Once Andrea confirms `dev` is ready (after PR #106), run the
  `submit-to-cran` checklist (R CMD check `--as-cran`, spelling, URLs,
  win/mac-builder, R-hub).
- **Done when:** Package passes all CRAN pre-submission checks.

## Desktop queue

None currently queued.

## Backlog

- terra bug, not reported: `terra::extract()` stops with "length of
  'dimnames' [2] not equal to array extent" on a raster mixing layers on
  file and in memory (or a GeoTIFF), when a call spans both (terra 1.9-50,
  1.9-60). Not reachable through `region_series()`.
- terra: opening a `Barreto2023` variable takes 40–60 s in `rast()` (a loop
  over dates); Andrea's rspatial/terra#2249 fixes it. A patched terra
  1.9-60 is in `/media/andrea/annex/tmp/claude/pastclim/terra_patch/lib` on
  laptopX1 (delete it once the PR is released).
- The custom example file `example_climate_v1.3.0.nc` has a biome table
  with columns `ID` and `biome_-20000`, so `location_slice(...,
  bio_variables = c("BIO1", "biome"), dataset = "custom")` fails.
- `make_custom_nc()` (PR #103) took 910 s to write `bio01` and `bio12` of
  `Barreto2023` cropped to Europe (laptop, one run, patched terra); not
  profiled.
- `netcdf_time_chunk()` opens the file with `ncdf4` once per variable and
  call (18 ms for Beyer2020's 22-variable file); could be cached per file.
- `region_series()` for `biome` spends most of its time in terra's per-layer
  `levels<-`/`coltab<-` (2.4 of 3.3 s for Krapp2021); terra-bound.
- Optional: confirm the indicative laptop numbers of PR #97, PR #98,
  `speedreview` and `speedreview2` on the quiet desktop (`manica01`) if
  publishable timings are ever needed; the full
  `get_land_mask("Krapp2021")` with the new code was never timed.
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
