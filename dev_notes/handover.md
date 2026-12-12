# pastclim: handover

Updated 2026-12-12 (manica01, from laptopX1gen14), after PR #115 was merged;
`dev` is at `98301e41` (`2.2.0.9024`). For the next session: read this and `summary.md` first. History is
in `progress.md`; designs and reports are listed in `README.md`.

## Branches

| branch | purpose | base | pushed | merged |
|---|---|---|---|---|
| `dev` | active development branch (`2.2.0.9024`, `98301e41`, PRs #102–#112 and #115 merged) | `main` | yes | — |
| `fast_idw` (local and origin; worktree `~/git/pastclim_fast_idw` on manica01) | k-d tree IDW in `idw_interp()` for `delta_compute()`/`delta_downscale()` (PR #115) | `dev` (`9ed16282`) | yes | yes (squash, `98301e41`): delete with Andrea's OK |
| `download_status` (local and origin) | check the HTTP status of downloads, remove error pages (#116, PR #117, `2.2.0.9025`) | `dev` (`360fe90f`) | yes | no: waiting for review |
| `custom_one_var` (local and origin; worktree `~/git/pastclim_custom_one_var` on manica01) | `region_series()` opens only the requested variables of a custom file (PR #118, `2.2.0.9025`) | `dev` (`8123e117`) | yes | no: waiting for review |
| `server_down`, `ci_speedup` (local and origin) | PRs #111 and #112 | `dev` | yes | yes (squash): delete with Andrea's OK |
| `dataset_list` | hosts `dataset_list_included.csv` for `update_dataset_list()` (still at list v1.2.2, older than CRAN's 1.3.9) — **keep**; leave alone until a release (Andrea, 2026-12-06) | — | yes | — |
| `hyde-zenodo`, `fix_hyde` (local and origin), `hyde_fix` (origin) | old HYDE fixes; `git cherry dev hyde-zenodo` shows its commit is already in `dev` (PR #94) | — | yes | equivalent |

Older branches not listed here (`barreto_zenodo`, `codereview`,
`extract_benchmark`, `chelsa_links`, `region_slice`, `revert-56-master`) were
not reviewed this session. The hashes in `code_review_2026-12.md` are those
of the commits of PRs #102 and #106 (listed on their pages on GitHub).

## Next tasks

The next steps of `summary.md`, in the same order and with the same labels.

### 1. **P1** [review] Review and merge PR #118, then restart the Timmerman run

- **Branch:** `custom_one_var` (pushed), from `dev` `8123e117`.
- **Context:** the custom-file path of `region_series()` (PR #103) opened every
  variable with `terra::sds()`; with terra 1.9-50 each opening converts the
  dates of all 3001 steps slowly (rspatial/terra#2250, fixed in terra 1.9-65,
  not on CRAN yet). The Timmerman 3 Ma run spent 277 s of each 4.5-minute
  job there (about a week for 72,024 jobs). The PR opens only the requested
  variables: 23 s with terra 1.9-50, 0.3 s with 1.9-65; identical results.
- **Then (Andrea's plan, 2026-12-12):** merge (bump to `2.2.0.9026` if PR #117
  merges first), install `dev` into the Timmerman run's library, and restart
  the run with terra 1.9-65 (`pastclim_downscale_Beyer` handover, task 3).
- **Done when:** merged and the run restarted.

### 2. **P2** [review] Review and merge PR #117 (download status checks, #116)

- **Branch:** `download_status` (pushed), from `dev` `360fe90f`.
- **Context:** `curl::multi_download()` reports success whatever the HTTP
  status, so `download_etopo()` saved NOAA's 503 page as the ETOPO file on
  2026-12-12 (the Timmerman rerun stopped on it). New internal
  `check_downloads()` (`R/url_is_valid.R`) for ETOPO, PaleoClim and CHELSA
  downloads; tests fail without the fix; version `2.2.0.9025`.
- **Not covered:** a transfer the server closes early without an error. NOAA
  sends no Content-Length, so curl takes 204 Mb of the 469 Mb ETOPO file as
  complete (seen on 2026-12-12). A follow-up could check that terra opens the
  file in `download_etopo()`, or resume the download; the Timmerman pipeline
  resumes it itself (`pastclim_downscale_timmerman23` `f29f720`).
- **Done when:** CI is green and Andrea merges it.

### 3. **P2** [decide] How to rerun the vegetation model for Beyer2020

- **Read first:** `dev_notes/beyer2020_repackage.md` (sections on the water
  bodies, the 2021 vegetation and the open questions), and the maps in
  `dev_notes/beyer2020_repackage/`.
- **Context:** the 2020 figshare file's `biome` 0 ("water bodies") marks
  exposed shelf with no simulated vegetation (`npp` = `lai` = 0); the 2021
  file (`LateQuaternary_MonthlyNPP.nc`) fills them but also raises tropical
  `npp`/`lai` by 20–29% without explanation. Andrea decided (2026-12-11) to
  rerun the vegetation model rather than use either file.
- **Do:** Andrea decides who reruns BIOME4 and how (Robert Beyer, or us with
  his set-up), on the full land mask of every time step, exposed shelf
  included; outputs needed: `biome`, `npp`, `lai` and monthly `npp`, on the
  same 0.5° grid and 72 time steps. Ask also about the LAI scale (values up
  to about 650).
- **Done when:** the rerun's files exist, or there is a plan with a date.

### 4. **P3** [claude] Fix the repackage script and regenerate the Beyer2020 files (after task 1)

- **Branch:** create one from `dev` (e.g. `beyer2020_v1.3`).
- **Read first:** `dev_notes/beyer2020_repackage.md` ("What has to change"),
  `data-raw/to_update/repackage_beyer2020 rewrite.R`,
  `dev_notes/beyer2020_repackage/repackage_run.diff`.
- **Do:** take `biome`, `npp`, `lai`, `mo_npp` from the rerun; download from
  `https://ndownloader.figshare.com/files/<id>` and check the MD5s; write
  `bio_variables = "biome"` in `region_slice()`; add the topography
  (`extract_topography_for_beyer2020_rewrite.R`); settle the open questions
  (Sea of Azov, LAI units, uncut contents) with Andrea. Run on manica01 in
  `~/project_temp/claude/pastclim/` with
  `PATH="$PATH:$HOME/miniconda3/envs/cdo/bin"` (about 8 minutes, one core),
  detached (`nohup`, `DONE` marker).
- **Check:** `Rscript dev_notes/beyer2020_repackage/compare_beyer2020.R <work dir> ~/.local/share/R/pastclim`
  (climate identical to v1.2.2 and to the figshare data; uncut equal to cut
  where the cut has data), plus the vegetation against the rerun's files.
- **Then:** publishing (Zenodo, the dataset list, the `Beyer2020`
  documentation, NEWS) is a separate step for Andrea to decide.
- **Done when:** the new files pass the checks and the script changes are in
  a PR.

### 5. **P3** [claude] Check the WorldClim url tests

- **Branch:** `dev`.
- **Do:** `geodata.ucdavis.edu` answers again (HTTP 200 on 2026-12-11), so
  run the url tests of WorldClim present and future
  (`PASTCLIM_CHECK_URLS=true`, `tests/testthat/test_url_is_valid.R` and the
  WorldClim download tests); they skipped while the server was down
  (PR #111).
- **Done when:** they pass, or a failure is reported.

### 6. **P3** [cleanup] Remove leftovers and merged branches

- **Do:** on laptopX1, remove the worktree
  `/media/andrea/annex/tmp/claude/pastclim/wt_cvp`, the scratch libraries
  `lib_cvp`, `lib_cr105` and `verify_cvp/` (if still there), and the local
  `crop_vrt_fixes`; delete `server_down` and `ci_speedup` (merged as PRs
  #111 and #112) and `fast_idw` (PR #115, with its worktree
  `~/git/pastclim_fast_idw` on manica01: `git worktree remove`), and
  `hyde-zenodo`, `fix_hyde` and `hyde_fix` (local and
  origin) after checking with `git cherry dev <branch>` that nothing is left
  in them, with Andrea's OK.
- **Done when:** removed.

### 7. **P3** [andrea] Revoke the Zenodo token

- **Do:** revoke it at https://zenodo.org/account/settings/applications/
  and delete `~/.config/zenodo/token` on laptopX1, unless more uploads are
  planned (the new Beyer2020 files will need one).
- **Done when:** revoked.

### 8. **P3** [decide] Prepare the next CRAN release (2.3.0) from `dev`?

- **Branch:** `dev` → `main` via release PR (load `submit-to-cran` skill only
  when Andrea explicitly asks).
- **Do:** now that PRs #110 and #111 are merged (CRAN users' CHELSA `_vsi`
  VRTs are broken until the release); run the `submit-to-cran` checklist
  (R CMD check `--as-cran`, spelling, URLs, win/mac-builder, R-hub). Then
  update the `dataset_list` branch too (left alone until the release,
  Andrea, 2026-12-06: CRAN 2.2.0 code given the new names would rebuild VRTs
  with the dead urls).
- **Done when:** Package passes all CRAN pre-submission checks.

## Desktop queue

None currently queued.

## Backlog

- The Beyer2020 v1.3.1 files of 2026-12-11 and the figshare files were
  deleted from manica01 after the check (rebuild: about 10 min); the
  `pastclim_downscale_Beyer` project keeps a copy of the uncut monthly file
  in its `data/raw/downloads/model/`. The run's scripts and logs are in
  `~/project_temp/claude/pastclim/scripts/` (124 kB).
- Beyer2020 `lai` metadata: pastclim says "gC per m^2", the 2021 file
  m²/m², and the values (mean 145, max about 650) look like LAI x 100.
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
