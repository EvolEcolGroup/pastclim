# pastclim: handover

Updated 2026-12-08 (manica01), after PR #110 (stale VRTs of virtual CHELSA
datasets) was opened; PR #109 was merged into `dev` (`f2c8ad5`).
For the next session: read this and `summary.md` first. History is in
`progress.md`; designs and reports are listed in `README.md`.

## Branches

| branch | purpose | base | pushed | merged |
|---|---|---|---|---|
| `dev` | active development branch (`2.2.0.9021`, `f2c8ad5`, PRs #102–#109 merged) | `main` | yes | — |
| `stale_vrt` | PR #110: VRTs of virtual CHELSA datasets renamed `v1.1.0` (list v2.3.2), `with_vrt_check()` for unreachable remote files; version `2.2.0.9022`; tip `0ae5a75` + notes | `dev` `f2c8ad5` | yes | no (PR #110) |
| `dataset_list` | hosts `dataset_list_included.csv` for `update_dataset_list()` (still at list v1.2.2, older than CRAN's 1.3.9) — **keep**; leave alone until a release (Andrea, 2026-12-06) | — | yes | — |
| `hyde-zenodo`, `fix_hyde` (local and origin), `hyde_fix` (origin) | old HYDE fixes; `git cherry dev hyde-zenodo` shows its commit is already in `dev` (PR #94) | — | yes | equivalent |

The hashes in `code_review_2026-12.md` are those of the commits of PRs #102
and #106 (listed on their pages on GitHub).

## Next tasks

The next steps of `summary.md`, in the same order and with the same labels.

### 1. **P2** [review] Merge PR #110 (stale VRTs of virtual CHELSA datasets)

- **Branch:** `stale_vrt` (checkout `~/git/pastclim` on manica01), 3 code
  commits on `dev` `f2c8ad5`: `75962c7` renames the VRTs of all 3575
  `*_vsi` CHELSA entries of `data-raw/data_files/dataset_list_included.csv`
  to `_v1.1.0` (version 1.1.0, list v2.3.2; `R/sysdata.rda` regenerated
  with `data-raw/make_data/make_internal_datasets.R`; bump `2.2.0.9022`);
  `178fefc` `with_vrt_check()` in `R/vsi_utils.R`, used in
  `region_series()` and `location_slice_from_region_series()`; `0ae5a75`
  live test of the rebuild in `test_download_dataset.R`.
- **Why:** VRTs built by pastclim 2.2.0 point to CHELSA urls that give 404
  (`envicloud/...`); with unchanged names they were never rebuilt and users
  had to delete them by hand.
- **State:** each new test fails on its parent; full suite 0 failures
  with `PASTCLIM_CHECK_URLS=false` (manica01); live tests of the three
  changed test files pass. CI and CodeRabbit not yet seen.
- **Do:** watch CI and CodeRabbit; answer or fix any comment (one commit
  each); squash-merge on Andrea's approval; delete the branch.
- **Done when:** merged.

### 2. **P3** [cleanup] Remove the leftovers of PR #109 and the old HYDE branches

- **Do:** on laptopX1, remove the worktree
  `/media/andrea/annex/tmp/claude/pastclim/wt_cvp`, the scratch libraries
  `lib_cvp`, `lib_cr105` and `verify_cvp/` (if still there), and the local
  `crop_vrt_fixes`; delete `hyde-zenodo`, `fix_hyde` and `hyde_fix` (local
  and origin) after checking with `git cherry dev <branch>` that nothing is
  left in them, with Andrea's OK.
- **Done when:** removed.

### 3. **P3** [andrea] Revoke the Zenodo token

- **Do:** revoke it at https://zenodo.org/account/settings/applications/
  and delete `~/.config/zenodo/token` on laptopX1, unless more uploads are
  planned.
- **Done when:** revoked.

### 4. **P3** [decide] Prepare the next CRAN release (2.3.0) from `dev`?

- **Branch:** `dev` → `main` via release PR (load `submit-to-cran` skill only
  when Andrea explicitly asks).
- **Do:** after PR #110 (CRAN users' CHELSA `_vsi` VRTs are broken until
  then); run the `submit-to-cran` checklist (R CMD check `--as-cran`,
  spelling, URLs, win/mac-builder, R-hub). Then update the `dataset_list`
  branch too (left alone until the release, Andrea, 2026-12-06: CRAN 2.2.0
  code given the new names would rebuild VRTs with the dead urls).
- **Done when:** Package passes all CRAN pre-submission checks.

## Desktop queue

None currently queued.

## Backlog

- terra bug, reported by Andrea as rspatial/terra#2252 (open): `NAflag<-`
  changes every copy of a raster (`b <- a; NAflag(b) <- 12` sets it on `a`
  too), because it does not `deepcopy()`, unlike `scoff<-` (terra 1.9-60
  and 1.9-64). Report, reprex and tested fix:
  `dev_notes/terra_naflag_copy.md`. Nothing to change in pastclim, which
  never sets `NAflag`.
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
- `parallel_lapply()` starts a new PSOCK cluster at every call (Windows):
  loading the packages in 4 fresh workers took about 3.9 s per call on
  laptopX1 (seen by the check of PR #109); a cluster kept for the session
  would avoid it.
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
- Note on URL checks: on 2026-12-08 `geodata.ucdavis.edu` (WorldClim
  future) timed out for the whole run on manica01.
- Note on CI: the live URL checks in `test-coverage` fail when a data host
  is briefly down (Zenodo and PaleoClim on 2026-12-06); check the host, then
  re-run the failed job (`gh run rerun <id> --failed`).
- Note on local lint: `lintr::lint_package()` reports `object_usage_linter`
  lints for functions that the pastclim installed in the library used by
  lintr lacks; lint with the branch installed (`R_LIBS=<lib>`); CI (which
  installs the local package) reports none.
