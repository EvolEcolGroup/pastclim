# pastclim: handover

Updated 2026-12-07 (laptopX1), after PR #108 (CodeRabbit's 4 minor
comments on PR #105) was opened.
For the next session: read this and `summary.md` first. History is in
`progress.md`; designs and reports are listed in `README.md`.

## Branches

| branch | purpose | base | pushed | merged |
|---|---|---|---|---|
| `dev` | active development branch (`2.2.0.9019`, `a51b798`, PRs #102, #103, #104, #106, #105 and #107 merged) | `main` | yes | — |
| `cr105_followup` | PR #108: CodeRabbit's 4 minor comments on PR #105 (`0811f5e`, version `2.2.0.9020`); worktree `/media/andrea/annex/tmp/claude/pastclim/wt_cr105` on laptopX1 | `dev` `8a799c4` | yes | no (PR #108) |
| `dataset_list` | hosts `dataset_list_included.csv` for `update_dataset_list()` (still at list v1.2.2, older than CRAN's 1.3.9) — **keep**; leave alone until a release (Andrea, 2026-12-06) | — | yes | — |

The hashes in `code_review_2026-12.md` are those of the commits of PRs #102
and #106 (listed on their pages on GitHub).

## Next tasks

The next steps of `summary.md`, in the same order and with the same labels.

### 1. **P2** [review] Merge PR #108 (CodeRabbit's 4 minor comments on PR #105)

- **Branch:** `cr105_followup` (worktree
  `/media/andrea/annex/tmp/claude/pastclim/wt_cr105` on laptopX1), 8
  commits on `dev` `8a799c4`, tip `0811f5e`, version `2.2.0.9020`.
- **State:** `653323f` `validate_n_cores()` rejects values above the
  integer limit; `d84be30` + `8f164a4` `build_vrt_from_template()` reads
  the overview's size from the source (GDAL 3.8.4: the COG driver rounds
  odd sizes down, `gdaladdo` up, so CodeRabbit's ceiling division would
  have broken COG-driver files), and a missing level errors with GDAL's
  message; `93b65e7` + `821bb8a` `crop_vrt_parallel()` writes spilled crops
  to terra's `tempdir` as `spat_*.tif`; `7035574` bump; `15518aa` test
  order; `0811f5e` a build that stops leaves no partial VRT (CodeRabbit's
  one comment on #108, answered). 2006 tests pass, 0 lints, CI green; an
  independent agent passed every commit (CHELSA 1m–8m VRTs byte-identical
  to `dev`). Replied on the 4 threads of #105. CodeRabbit's review of
  `0811f5e` was rate limited.
- **Do:** check CI and CodeRabbit (answer or fix comments, one commit
  each, checked by an independent agent; the bump stays `2.2.0.9020`);
  squash-merge on Andrea's approval; then remove `wt_cr105`, `lib_cr105`
  and `verify_cr105/`.
- **Done when:** merged.

### 2. **P3** [andrea] Revoke the Zenodo token

- **Do:** revoke it at https://zenodo.org/account/settings/applications/
  and delete `~/.config/zenodo/token` on laptopX1, unless more uploads are
  planned.
- **Done when:** revoked.

### 3. **P3** [decide] Prepare the next CRAN release (2.3.0) from `dev`?

- **Branch:** `dev` → `main` via release PR (load `submit-to-cran` skill only
  when Andrea explicitly asks).
- **Do:** the Krapp2021 fix is in `dev` (PR #107); run the
  `submit-to-cran` checklist (R CMD check `--as-cran`, spelling, URLs,
  win/mac-builder, R-hub). The fixed biome file reaches CRAN users with it; then
  update the `dataset_list` branch too (left alone until the release,
  Andrea, 2026-12-06).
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
- `crop_vrt_parallel()` on PSOCK: `vrt_file` (and the metadata arguments)
  are still unforced promises when `worker_fn` is serialised, so the
  workers get the caller's frame (`region_series()`'s); called directly
  from the global environment with `vrt_file = vrt_file`, the workers fail
  with "object 'vrt_file' not found". Not reachable by users; `force()`
  the arguments (found by the check of PR #108).
- `crop_vrt_parallel()` on fork: a crop that spills to disk is written
  several times (terra's own temporary files in the worker, then the
  `spat_` copy); all are removed by `terra::tmpFiles()` since PR #108.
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
