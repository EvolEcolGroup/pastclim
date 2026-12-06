# pastclim: handover

Updated 2026-12-06 (laptopX1), after PR #105 was merged and the fixed
Krapp2021 biome file was published on Zenodo.
For the next session: read this and `summary.md` first. History is in
`progress.md`; designs and reports are listed in `README.md`.

## Branches

| branch | purpose | base | pushed | merged |
|---|---|---|---|---|
| `dev` | active development branch (`2.2.0.9018`, `bfd4f22`, PRs #102, #103, #104, #106 and #105 merged) | `main` | yes | — |
| `krapp_biome_na` | PR #107: the Krapp2021 biome file v2.3.0 in the dataset list (`58b5b3d`, version `2.2.0.9019`); worktree `/media/andrea/annex/tmp/claude/pastclim/wt_krapp` on laptopX1 | `dev` `bfd4f22` | yes | no (PR #107) |
| `chelsa-vrt-speed` | PR #105, squash-merged (`bfd4f22`); worktrees removed; delete the branch once Andrea agrees | `dev` | yes | yes (#105) |
| `speedreview2` | PR #106, squash-merged (`a949648`); worktree removed; delete the branch once Andrea agrees | `dev` | yes | yes (#106) |
| `dataset_list` | hosts `dataset_list_included.csv` for `update_dataset_list()` (still at list v1.2.2, older than CRAN's 1.3.9) — **keep**; leave alone until a release (Andrea, 2026-12-06) | — | yes | — |
| `region_slice` | Michela's crop-before-mask change (already cherry-picked in PR #97) | `dev` | yes | cherry-picked (#97) |
| `chelsa_links` | Michela's `chelsa01` URL test (returns 404 on both Switch hosts; TraCE21k stays on `chelsav1`) | `dev` | yes | obsolete (do not merge) |

The hashes in `code_review_2026-12.md` are those of the commits of PRs #102
and #106 (listed on their pages on GitHub).

## Next tasks

The next steps of `summary.md`, in the same order and with the same labels.

### 1. **P2** [review] Merge PR #107 (Krapp2021 biome v2.3.0)

- **Branch:** `krapp_biome_na` (worktree
  `/media/andrea/annex/tmp/claude/pastclim/wt_krapp`, check worktree
  `chk_krapp`, on laptopX1).
- **State:** 3 commits on `dev` `bfd4f22`: the dataset list (biome row of
  Krapp2021 → `Krapp2021_biome_v2.3.0.nc` in Zenodo record 24906555,
  `dataset_list_v` 2.3.1, `R/sysdata.rda`, repackaging script, NEWS,
  tests), the bump to `2.2.0.9019`, and v2.3.0 in `?Krapp2021`'s
  changelog. 1992 tests pass; independent check:
  `/media/andrea/annex/tmp/claude/pastclim/verify_krapp/RESULTS.txt`.
- **Do:** check CI and CodeRabbit; answer or fix comments (one commit each,
  checked by an independent agent; the bump stays `2.2.0.9019`);
  squash-merge on Andrea's approval. Then mark the biome finding resolved in
  `code_review_2026-12.md`, and delete `krapp_fix/`, `wt_krapp` and
  `chk_krapp`.
- **Done when:** merged.

### 2. **P2** [decide] Delete stale remote branches?

- **Do:** ask Andrea whether to delete `origin/region_slice` (cherry-picked
  in PR #97), `origin/chelsa_links` (404 URLs), `origin/extract_benchmark`
  (an old copy of `dev`), `origin/codereview` (merged in #92),
  `origin/speedreview2` (merged in #106) and `origin/chelsa-vrt-speed`
  (merged in #105), and the local branches of the merged ones. Keep
  `origin/dataset_list`.
- **Check:** `git ls-remote --heads origin`.
- **Done when:** deleted or explicitly kept.

### 3. **P3** [claude] Fix the 4 minor CodeRabbit comments of PR #105's third review

- **The comments** (review of 2026-12-06 21:54, answered as left for a
  follow-up):
  - `R/region_series.R` (`crop_vrt_parallel()`): the workers' disk-backed
    crops are copied into `tempdir()`; use terra's
    `terraOptions(print = FALSE)$tempdir` instead, and `spat`-prefixed file
    names so that `terra::tmpFiles(current = TRUE, remove = TRUE)` can
    remove them;
  - `R/vrt_set_meta.R` (`build_vrt_from_template()`): overview sizes use
    floor division (`rx %/% ov_factor`), GDAL uses ceiling division, so a
    source whose size is not divisible loses its last row or column; the
    CHELSA 2.1 grids (43200 x 20880) divide exactly at factors 2–16, so
    pastclim's datasets are not affected;
  - `R/vsi_utils.R` (`validate_n_cores()`): reject values above
    `.Machine$integer.max` before `as.integer()`, which turns them into
    `NA`.
- **Do:** a branch from `dev`, one commit per fix with a test that fails
  before, an independent check, a version bump; PR.
- **Done when:** merged.

### 4. **P3** [decide] File the terra report on `NAflag<-`?

- **Report:** `dev_notes/terra_naflag_copy.md`: title, body with a
  rendered reprex (terra only), session info, and a fix tested in a
  session (`x@pntr <- x@pntr$deepcopy()` in `NAflag<-`). Reproduces with
  terra 1.9-60 and 1.9-64 (master); no existing issue (searched
  2026-12-06).
- **Do:** if Andrea agrees, Andrea files it on rspatial/terra (or asks
  Claude to, with `gh issue create`); note the issue number in the report.
- **Done when:** filed, or Andrea decides not to.

### 5. **P3** [andrea] Revoke the Zenodo token

- **Do:** revoke it at https://zenodo.org/account/settings/applications/
  and delete `~/.config/zenodo/token` on laptopX1, unless more uploads are
  planned.
- **Done when:** revoked.

### 6. **P3** [decide] Prepare the next CRAN release (2.3.0) from `dev`?

- **Branch:** `dev` → `main` via release PR (load `submit-to-cran` skill only
  when Andrea explicitly asks).
- **Do:** once the Krapp2021 fix is in, run the
  `submit-to-cran` checklist (R CMD check `--as-cran`, spelling, URLs,
  win/mac-builder, R-hub). The fixed biome file reaches CRAN users with it.
- **Done when:** Package passes all CRAN pre-submission checks.

## Desktop queue

None currently queued.

## Backlog

- terra bug, not reported: `NAflag<-` changes every copy of a raster
  (`b <- a; NAflag(b) <- 12` sets it on `a` too), because it does not
  `deepcopy()`, unlike `scoff<-` (terra 1.9-60 and 1.9-64). Report ready to
  file, with a reprex and a tested fix: `dev_notes/terra_naflag_copy.md`
  (Andrea decides whether to file it).
- terra bug, already fixed: `extract()` on a multi-band file whose bands
  have different scales/offsets applies the first band's to every band
  (found by the check agent with terra 1.9-60); reported as
  rspatial/terra#2242 and fixed on master (closed 2026-11-24, after the
  CRAN release). pastclim's VRTs give all bands the same scale.
- Serial extraction from a local 24-band VRT of tiled GeoTIFFs took 117 s
  for 20000 locations, against 26 s with `n_cores = 2`: much more than two
  cores explain. Possibly GDAL's block cache (64 MB) thrashing, as cells in
  random order are read in all 24 bands; reading the serial path of VRTs in
  groups of bands (as the parallel workers do) might speed up CHELSA.
  Scripts: `/media/andrea/annex/tmp/claude/pastclim/verify105_cr/bench/`.
- PR #105's PSOCK path (Windows) was only simulated on Linux
  (`makePSOCKcluster`); never run on Windows.
- `directions`: PR #106 was merged as is, so an invalid `directions` gives
  terra's error whenever `nn_interpol` or `buffer` is used, even if no
  location needs neighbours (the recommended option); a NEWS item could
  say so.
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
- Note on local lint: `lintr::lint_package()` reports `object_usage_linter`
  lints for functions that the pastclim installed in the library used by
  lintr lacks; lint with the branch installed (`R_LIBS=<lib>`); CI (which
  installs the local package) reports none.
