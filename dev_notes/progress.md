# pastclim: progress log

<!-- Add new entries at the top of progress.md, under its title. Never rewrite old entries. -->

## 2026-12-21 (laptopX1gen14): 2.3.0 released, main merged into dev, dev bumped to 2.3.0.9000

- **Done (Andrea's request):** after PRs #120–#125 released 2.3.0 on `main` (`42b67b0d`), published GitHub release `v2.3.0` on `main`, fast-forwarded `dev` to `main`, bumped `dev` to `2.3.0.9000` (with `# pastclim (development version)` in `NEWS.md`), removed local `CRAN-SUBMISSION`, and deleted `cran_submission` (local and origin).
- **Still open for release follow-up:** `dataset_list` branch is still at v1.2.2 and can now be updated to v2.3.3 (`cran_checks_2026-12-18.md`).
- **Notes changed:** `handover.md`, `summary.md`, `claude_jobs#29`.

## 2026-12-13 (manica01, from laptopX1gen14): merged branches removed

- **Done (Andrea's OK):** removed the branches of PRs #115, #117, #118 and #119 (local and origin; each matched origin, and the PRs are merged) and their worktrees `pastclim_fast_idw`, `pastclim_custom_one_var` and `pastclim_graceful` on manica01, and this session's scratch in `~/project_temp/claude/pastclim/`. The other merged branches and the laptopX1 leftovers stay in the clean-up task.
- **Notes changed:** `handover.md`, `summary.md`.

## 2026-12-12 (manica01, from laptopX1gen14): PR #119 merged (servers that do not respond)

- **Done:** a subagent wrote PR #119 (branch `graceful_downloads`, rebuilt on `dev` after #117): `download_failure()` explains every failed download or read of remote files (class `pastclim_server_down`, field `host`), `url_status()`/`check_urls()` replace `urls_are_valid()`, and the live-server tests skip when a server does not respond. Review: real curl 503/404 messages and no file left after failures checked live; full suite with every server made unreachable (proxy `127.0.0.1:9`): 17 tests skipped, 0 failures. Review fixes: one NEWS item (`709713c2`), curl >= 6.0.0 for `curl_parse_url()` (`1e16d374`), `url_is_valid()` and httr removed (`59a01cc4`). CI green; squash-merged as `4e91f73c` (`2.2.0.9027`).
- **Decisions (Andrea):** push the three fixes and merge if all checks pass. CodeRabbit's two comments (local curl errors reported as a server down; only the first parallel job's VRT checked) are left for a follow-up (handover task 2).
- **Notes changed:** `summary.md`, `handover.md`.

## 2026-12-12 (manica01, from laptopX1gen14): PRs #118 and #117 merged

- **Done:** PR #118 squash-merged as `cf2fdd00` (`2.2.0.9025`); PR #117 got `dev` merged in (`2.2.0.9026`), two CodeRabbit fixes to `check_downloads()` (`80abfada`: keep files the server never answered, status 0, as curl never writes to them; `ada04665`: remove error pages of incomplete resumed downloads), full test suite passing, CI green, squash-merged as `2b1f9160`; issue #116 closed.
- **Decisions (Andrea):** merge both (with admin rights, as earlier PRs); a subagent makes all downloads fail gracefully and the live-server tests skip when a server is down (branch `graceful_downloads`, PR to come).
- **Used by:** the Timmerman 3 Ma run (pastclim `cf2fdd00` with terra 1.9-65), started 18:09.
- **Notes changed:** `summary.md`, `handover.md`.

## 2026-12-12 (manica01, from laptopX1gen14): custom files open only the requested variables (PR #118)

- **Why:** the Timmerman 3 Ma downscaling ran at 4.5 min per job: `region_slice()` on the 24-variable, 3001-step custom file spent 277 s in `terra::sds()` opening every variable (terra 1.9-50 converts dates far in the past slowly; rspatial/terra#2250, fixed in 1.9-65).
- **Done:** branch `custom_one_var`, PR #118 (`c9bd7cb6`, bump `cd065563`): each requested variable opened with `terra::rast(subds = )`. One variable: 277 s to 23 s (terra 1.9-50); two variables: 6.6 s to 0.54 s (terra 1.9-65); identical results; full test suite passes.
- **PR #117:** CI failed on a `multi_download` mock without `status_code`/`destfile` (`test_download_paleoclim.R`); fixed in `8b8439d1`, full suite passes locally.
- **Decision (Andrea):** merge #118, then restart the Timmerman run with it and terra 1.9-65.
- **Notes changed:** `summary.md`, `handover.md`.

## 2026-12-12 (manica01, from laptopX1gen14): download status checks (PR #117)

- **Why:** NOAA answered the ETOPO 1-minute file with HTTP 503; `download_etopo()` saved the 412-byte error page as `etopo2022_1m_v1.nc` and called the download successful (`curl::multi_download()` reports success whatever the status), which stopped the Timmerman downscaling rerun.
- **Done:** issue #116; branch `download_status`, PR #117 into `dev` (`19bb352e` fix and tests, `d54378cb` version `2.2.0.9025`): new internal `check_downloads()` for ETOPO, PaleoClim and CHELSA downloads (200, or 206/416 when resuming), which removes bad files but keeps a resumable partial one. The new tests fail without the fix.
- **Open:** a transfer closed early without an error (NOAA sends no Content-Length) still passes; noted in the handover as a possible follow-up.
- **Notes changed:** `summary.md`, `handover.md`.

## 2026-12-12 (manica01, from laptopX1gen14): PR #115 merged

- **Done:** CodeRabbit's two comments fixed (`4c2de56e`: weights rescaled by the nearest distance, so large powers do not overflow; `daf7ec95`: the gstat path takes the predictions whatever the gstat `id`), each with a test; CI green; squash-merged into `dev` as `98301e41` (`2.2.0.9024`), with admin rights as for PRs #105–#112.
- **Decisions:** merge once CI was green with no open CodeRabbit comment (Andrea).
- **Used by:** `pastclim_downscale_Beyer` (5-minute Beyer 2020 file) and the rerun of `pastclim_downscale_armstrong` (installed from GitHub at `98301e41`).
- **Notes changed:** `summary.md`, `handover.md`.

## 2026-12-11 (manica01, from laptopX1gen14): k-d tree IDW for delta downscaling (branch `fast_idw`)

- **Asked (Andrea):** make the delta downscaling faster, as it is used a lot (it came up in `pastclim_downscale_Beyer`, which recreates `Beyer2020_bioclim_vars_5min.nc` for Zenodo).
- **Done:** `idw_interp()` finds the nearest cells with `FNN::get.knnx()` instead of gstat, and uses every cell tied with the `nmax`-th; `method = "gstat"` keeps the old interpolation (new argument of `delta_compute()` and `delta_downscale()`); the gstat path no longer fails on gaps in a single row or column. `FNN` added to Imports (already a dependency of gstat).
- **Where:** branch `fast_idw` from `dev` `9ed16282`: `685de386` (change), `a47cba0a` (`2.2.0.9024`); worktree `~/git/pastclim_fast_idw` on manica01.
- **Result:** a 5-minute delta matrix for Beyer 2020 with WorldClim 2.1 (640,342 gap cells) in 14-17 s instead of over 70 min (gstat, unfinished); full suite 0 failures (3 skips). Ties at the 7th neighbour affect 28% of those cells, so values differ slightly from gstat's there.
- **Decisions:** speed up (Andrea); include ties rather than mimic gstat's arbitrary choice (Claude; Andrea: "the idw difference is fine").
- **Not done:** dependencies not updated before the tests (terra 1.9-50, gstat 2.1-6 installed; another R job was running on manica01).
- **Notes changed:** `handover.md`.

## 2026-12-11 (manica01): Beyer2020 v1.3.1 (uncut and cut) made and checked; vegetation to be rerun

- **Asked (Andrea):** find "Beyer2020uncut" (not on manica01: only `data-raw/to_update/repackage_beyer2020 rewrite.R` makes it), run that script, and check its files against pastclim's.
- **Done:** ran a copy of the script on manica01 (8 min; fixes: `bio_variables =` in `region_slice()`, files fetched from `ndownloader.figshare.com` as figshare's old urls return a bot check, `cdo` from the conda env `cdo`); compared v1.3.1 cut with v1.2.2 (identical to Zenodo's MD5s), uncut with cut, and uncut with the figshare files; analysed the 2020 "water bodies" and the 2021 vegetation. No code committed.
- **Result:** every climate variable identical to v1.2.2 and to figshare (0 differences); the script takes `biome` from the 2021 file but `npp`/`lai` from the 2020 one; the 2020 `biome` 0 is exposed shelf with no simulated vegetation (99.5% sea today, `npp` = 0), and the 2021 run also raises tropical `npp`/`lai` by 20–29%.
- **Decisions:** altitude and rugosity need not be reproduced for this check; rerun the vegetation model instead of using either file's vegetation (both Andrea).
- **Also:** PR #111 (`e05eafe`, 2026-12-08) and PR #112 (`dce77ee`, 2026-12-09, CI only) were merged but missing from these notes; `geodata.ucdavis.edu` answers again.
- **Notes changed:** `beyer2020_repackage.md` and `beyer2020_repackage/` (new), `handover.md`, `summary.md`, `README.md`.

## 2026-12-08 (manica01): PR #111 opened: servers that are down

- **Asked (Andrea):** how other packages handle timeouts. `geodata` 0.6-9 checks the server with a 5 s connection before each download, prints WorldClim's notice (`https://www.worldclim.org/noservice.txt`, which said the geodata server is out of service) and returns `NULL`; it raises `options(timeout)` to 6000 s at load (only for `download.file()`). WorldClimData (GitHub only) re-hosts WorldClim's current zips as GitHub release assets (piggyback), without timeout or retry handling. `curl` (8.0.0) gives up only on connecting (10 s) or below 1 byte/s for 600 s, so pastclim's downloads have no total timeout and R's `timeout` option does not apply: no option added.
- **Done:** on `server_down` (from `dev` `b64b152`): `9d65ff1` `download_or_explain()` (in `url_is_valid.R`) explains servers that cannot be reached, with WorldClim's notice (WorldClim present and future, `download_dataset()`), version `2.2.0.9023`; `b1fd568` `url_is_valid_retry()` skips tests whose server does not answer at all (`skip_if_server_down()`). PR #111 into `dev`.
- **Result:** full suite 0 failures with live url checks (WorldClim's two tests skip in about 20 s each, instead of 23 minutes of failures on CI).
- **Notes changed:** `handover.md`, `summary.md`.

## 2026-12-08 (manica01): PR #110 merged

- **Done:** CodeRabbit's one comment (restart R before the rebuild, as `.onLoad()` keeps the dataset list option) fixed in the NEWS item (`af6e03f`) and in `with_vrt_check()`'s error (`c1aed4e`, Andrea). Squash-merged into `dev` as `4c23866` (`2.2.0.9022`); `stale_vrt` deleted.
- **Result:** R CMD check green on macOS, Windows, Ubuntu oldrel-1 and no-suggests; `test-coverage` failed only on the 32 WorldClim url checks (`geodata.ucdavis.edu` down for days); two Ubuntu jobs still queued; CodeRabbit skipped the two wording commits (review limit).
- **Decisions:** Andrea merged despite the WorldClim failures (admin override), as the server has been down for a couple of days.
- **Notes changed:** `handover.md`, `summary.md`.

## 2026-12-08 (manica01): PR #110 opened: stale VRTs of virtual CHELSA datasets

- **Problem (Andrea):** users with VRTs of virtual CHELSA datasets built by pastclim 2.2.0 had to delete them by hand. Cause: the VRTs point to CHELSA urls that now give 404 (`envicloud/chelsa/chelsa_V1/chelsa_trace`, `envicloud/chelsa/chelsa_V2/GLOBAL`), and `dev` changed the urls but not the VRT names, so `download_dataset()` skipped them, the readers failed in terra ("cannot read values"), and `clean_data_path()` kept them.
- **Done:** on `stale_vrt` (from `dev` `f2c8ad5`, PR #109 merged): `75962c7` renames the VRTs of all 3575 `*_vsi` CHELSA entries to `v1.1.0` (list v2.3.2, `sysdata.rda` regenerated, version `2.2.0.9022`); `178fefc` `with_vrt_check()` (in `vsi_utils.R`): after a failed VRT read, one HEAD on the first `/vsicurl/` source, and a clear error saying how to rebuild (wraps `region_series()` and `location_slice_from_region_series()`); `0ae5a75` live test of the rebuild. PR #110 into `dev`.
- **Result:** each new test fails on its parent; full suite 0 failures with `PASTCLIM_CHECK_URLS=false` (with live checks, only `geodata.ucdavis.edu` timeouts and one transient Zenodo failure for HYDE, which answered 200 afterwards).
- **Decisions:** Andrea chose new names (`v1.1.0`) over checking the urls of existing VRTs; the `dataset_list` branch is left alone until the release (CRAN 2.2.0 code would rebuild dead urls under the new names).
- **Notes changed:** `handover.md`, `summary.md`.

## 2026-12-07 (laptopX1): PR #109: the hang fixed for every forked worker

- **Done:** the independent check confirmed `772446c`–`1cd5db5`, and found the same hang in `make_custom_nc()`'s forked workers (crop, resample), a second trigger (a `GDAL_NUM_THREADS` set by the user) and a wrong trigger in `772446c`'s message. `7c715fc` relaxes the worker-size test to 10 MB (CI installs with `R_KEEP_PKG_SOURCE=yes`: 1.15 MB); `654cdd0` turns off terra's `parallel` in every forked worker of `parallel_lapply()` (the per-worker lines of `crop_vrt_parallel()` removed); `6359789` sets `GDAL_NUM_THREADS` to 1 there. PR #109 retitled and described; CodeRabbit's review requested after its hourly limit.
- **Result:** both new test parts hang on their parents; 2020 tests pass, 0 lints; second independent check confirmed both commits (forked `writeRaster()`, `resample()` and `project()` all hung with a user's `GDAL_NUM_THREADS`).
- **Correction to the previous entry:** GDAL (3.8.4) starts its pool's threads lazily, one per compressed block, up to terra's 16; a fork hangs only once the pool is full (e.g. after a 100 x 200 x 4 GeoTIFF; 100 x 200 x 1 starts 10), not after any GeoTIFF of 100 rows.
- **Notes changed:** `handover.md`, `summary.md`; `.claude/CLAUDE.md` (gotcha corrected).

## 2026-12-07 (laptopX1): PR #108 merged; PR #109 opened: `crop_vrt_parallel()` fixes

- **Done:** Andrea merged PR #108 (`5253b21`, `2.2.0.9020`); removed `wt_cr105`, `verify_cr105/` and the local `cr105_followup` (origin's was deleted at the merge). Checking the two backlog items of `crop_vrt_parallel()` found that forked workers hang for ever when a crop spills to disk after the session has written a GeoTIFF (terra 1.9-60 writes with GDAL's `NUM_THREADS`, and a fork inherits GDAL's pool without its threads; reproduced through `region_series()` on CHELSA 8m `_vsi` with `n_cores = 2`). On `crop_vrt_fixes` (from `dev` `5253b21`): `772446c` workers write without threads (`terraOptions(parallel = FALSE)`); `8cb7260` arguments forced before PSOCK workers are sent; `852a485` a spilled crop is copied only from PSOCK workers (written once when forked); `1cd5db5` `ext` and `crop` no longer sent to PSOCK workers (41.5 MB → 163 kB per worker); `94d819e` bump `2.2.0.9021`. PR #109 opened.
- **Result:** each new test fails (or hangs) on its parent; 2017 tests pass, 0 lints. Sending the 41.5 MB function to 4 PSOCK workers took 2.8 s per call (laptop, indicative).
- **Decisions:** Andrea asked for the backlog items in a new PR; Claude added the hang and the PSOCK payload (same function, unreleased since 2.2.0), so no NEWS item.
- **Notes changed:** `handover.md`, `summary.md`; `.claude/CLAUDE.md` (gotchas of parallel workers).

## 2026-12-07 (laptopX1): PR #108: CodeRabbit's comment fixed

- **Done:** CodeRabbit reviewed PR #108 (triggered after its hourly limit) with one comment, valid: a build of `build_vrt_from_template()` that stopped after the probe left the native-resolution VRT at the destination, which `download_dataset()` then reused. Fixed in `0811f5e` (removed unless the build completes), with a test that fails on `15518aa`; answered on the thread.
- **Result:** independent agent passed it (successful builds byte-identical, including remote CHELSA 8m; validation errors still leave an existing file); 2006 tests pass, 0 lints, CI green.
- **Notes changed:** `handover.md`, `summary.md`.

## 2026-12-07 (laptopX1): PR #108 opened: CodeRabbit's 4 minor comments on PR #105

- **Done:** on `cr105_followup` (from `dev` `8a799c4`), one commit per fix, each with a test that fails on its parent: `validate_n_cores()` rejects values above `.Machine$integer.max` (`653323f`); `build_vrt_from_template()` reads the size of an overview from the first source with the `OVERVIEW_LEVEL` open option (`d84be30`), and a level that cannot be opened errors with GDAL's message (`8f164a4`); `crop_vrt_parallel()` writes crops that spill to disk into terra's `tempdir` (`93b65e7`), named `spat_*.tif` so that `terra::tmpFiles()` finds them (`821bb8a`); version `2.2.0.9020` (`7035574`); test order (`15518aa`). PR #108 opened; replied on the 4 threads of #105.
- **Result:** 2005 tests pass, 0 lints. An independent agent passed every commit: with GDAL 3.8.4 the COG driver rounds odd overview sizes down (255 x 257 → 127 x 128) and `gdaladdo` up (128 x 129), and the new VRTs match GDAL's own overview at all 15 levels tested; CHELSA 2.1 1m–8m VRTs byte-identical to `dev`; fork and simulated PSOCK paths write `spat_*.tif` in terra's `tempdir`. The extra open costs about 0.07 s per VRT build.
- **Decisions:** read the overview size from the source rather than use CodeRabbit's ceiling division, which would have broken COG-driver files (Claude); no NEWS items, as `n_cores` and the overview levels are new since 2.2.0 (Claude); two older issues of `crop_vrt_parallel()` found by the check go to the backlog.
- **Notes changed:** `handover.md`, `summary.md`.

## 2026-12-07 (laptopX1): merged branches deleted; terra report filed; wrap-up

- **Done:** deleted the merged branches `chelsa-vrt-speed` (#105), `speedreview2` (#106) and `krapp_biome_na` (#107) on origin and locally, after checking that each tip was its merged PR's head; `region_slice`, `chelsa_links`, `extract_benchmark` and `codereview` were already gone from origin. Origin now holds `main`, `dev`, `dataset_list` (kept until the release) and `gh-pages`. Andrea filed the terra report as rspatial/terra#2252. Deleted the scratch folders `terra_dev` and `terra_src`.
- **Where:** `dev`.
- **Decisions:** Andrea asked to clean up the branches (the recommended option) and filed the terra issue.
- **Notes changed:** `terra_naflag_copy.md` (issue number), `README.md`, `handover.md`, `summary.md`.

## 2026-12-07 (laptopX1): PR #107 merged: pastclim uses the Krapp2021 biome file v2.3.0

- **Done:** asked CodeRabbit to review PR #107 (its automatic review had been rate limited). Its one minor comment was right: `.onLoad()` keeps an existing `pastclim.dataset_list` option, so a session that reloads pastclim after an older version keeps the old table; the NEWS item now says to restart R before downloading the file again (`759f709`; CodeRabbit agreed and resolved the thread). Squash-merged PR #107 into `dev` (`a51b798`, `2.2.0.9019`), at Andrea's request ("if its comments are fine, merge it"). Marked the biome finding resolved in `code_review_2026-12.md`. Removed the worktrees `wt_krapp` and `chk_krapp` and the scratch folders `krapp_fix` and `verify_krapp`.
- **Where:** `dev`.
- **Result:** CI green on all 5 workflows on `759f709`.
- **Notes changed:** `code_review_2026-12.md`, `handover.md`, `summary.md`.

## 2026-12-06 (laptopX1): PR #107 opened: pastclim uses the Krapp2021 biome file v2.3.0

- **Done:** on `krapp_biome_na` (from `dev` `bfd4f22`): the biome row of Krapp2021 in `dataset_list_included.csv` points at `Krapp2021_biome_v2.3.0.nc` in Zenodo record 24906555 (URL in the `/records/` form: the old `/record/` form answers 301, which `url_is_valid()` rejects), `dataset_list_v` 2.3.0 → 2.3.1, `R/sysdata.rda` regenerated (4 cells change), the repackaging script declares the missing value, NEWS, v2.3.0 in `?Krapp2021`'s changelog, version `2.2.0.9019` (`23ddc9c`, `8d451f1`, `58b5b3d`). PR #107 opened.
- **Result:** 1992 tests pass; the new tests fail on `dev`; downloading through pastclim into an empty data path gets the published file, the sea reads as `NA`, `distance_from_sea()` works; an independent agent check passed all 8 points. CI on `dev` green after the merge of #105.
- **Decisions:** dropped the planned test that would skip without the downloaded file (the tests use a temporary data path, so it would always skip); tested the row and its URL instead (Claude).
- **Notes changed:** `handover.md`, `summary.md`.

## 2026-12-06 (laptopX1): PR #105 merged

- **Done:** squash-merged PR #105 (`chelsa-vrt-speed`) into `dev` (`bfd4f22`, `2.2.0.9018`) at Andrea's request ("if #105 checks pass, then merge it"): all CI checks passed on `97c4cf0`. CodeRabbit's third review (21:54, on code from earlier in the PR) raised 4 minor points, answered on their threads as left for a follow-up PR: parallel crops write to `tempdir()` rather than terra's `tempdir` option, with `file*.tif` names that `terra::tmpFiles()` cannot clean; overview VRT sizes use floor division (GDAL uses ceiling; the CHELSA 2.1 grids divide exactly at all four levels, so pastclim's datasets are not affected); `n_cores` above `.Machine$integer.max` becomes `NA`. Removed the worktrees `wt105` and `chk105`.
- **Where:** `dev`.
- **Decisions:** Andrea asked to merge once the checks passed; Claude merged with the 4 minor comments deferred (none changes the values of pastclim's datasets).
- **Notes changed:** `handover.md`, `summary.md`.

## 2026-12-06 (laptopX1): Krapp2021 biome v2.3.0 published on Zenodo; CodeRabbit's comments on PR #105 fixed

- **Done:** published the fixed biome file as version 2.3.0 of the Krapp2021 Zenodo record: Claude made the draft through the API with Andrea's token (25 files imported, the biome file replaced, version and changelog), and Andrea checked and published it. The record is 24906555 (DOI 10.5281/zenodo.24906555); the old version keeps v1.2.2. Fixed all of CodeRabbit's comments on PR #105, one commit each (`4b7c9f4`..`7a69d42`): 8 inline comments in the first review, 5 in a second review (posted after the push of `dae5d15`) and a nitpick. Also fixed a bug that the check found (`97c4cf0`: rasters from several sources stopped with an error with `n_cores > 1`). Replied to every thread and posted a summary on the PR.
- **Where:** PR #105 `chelsa-vrt-speed` at `97c4cf0` (pushed; the version stays `2.2.0.9018`).
- **Result:** two independent agent passes: every test fails on its parent and passes on its commit (the docs-only commit and the two test-only commits were checked directly); 1988 tests pass, 0 lints, CI green on `97c4cf0`. Parallel VRT extraction (local 24-band VRT, 20000 locations, laptop, indicative): 26.4 s before and 27.4 s after with `n_cores = 2`, within the run-to-run range, and identical values.
- **Decisions:** Andrea asked to fix CodeRabbit's comments; within that, Claude also fixed the second review's comments and the multi-source bug. Andrea published the Zenodo version.
- **Notes changed:** `terra_naflag_copy.md` (new: a report for terra, with a reprex, of `NAflag<-` changing every copy of a raster; asked by Andrea), `handover.md`, `summary.md`.

## 2026-12-06 (laptopX1): PR #106 merged, PR #105 merged with `dev`, Krapp2021 biome file fixed (not yet published)

- **Done:** squash-merged PR #106 (`a949648`, `2.2.0.9017`; CI green; CodeRabbit's one nitpick answered); merged `dev` into PR #105 `chelsa-vrt-speed` (`8e57925`: conflicts in `NEWS.md`, `extract_cell_layer()` and the single pass of `location_slice_from_region_series()`; the parallel VRT path kept before the chunk-aware windows, `n_cores` passed to the single read), a doc fix (`bf9cd8b`) and the bump to `2.2.0.9018` (`dae5d15`), pushed. Built `Krapp2021_biome_v2.3.0.nc`: `missing_value = -2147483648` added to `biome`, data unchanged.
- **Where:** `dev`; PR #105 (open); fixed file in `/media/andrea/annex/tmp/claude/pastclim/krapp_fix/` on laptopX1.
- **Result:** the merge was checked by an independent agent (nothing lost, `n_cores = 1` identical to `dev` in 33 data frames, `n_cores = 2` identical to 1 on a TraCE21k VRT); 1960 tests pass, 0 lints. Krapp2021 biome: 400 European locations with `nn_interpol` 104 → 66 biome `NA`; `distance_from_sea("Krapp2021")` errors with v1.2.2 and works with v2.3.0; land and ice masks hold the same cells.
- **Decisions:** Andrea merged PR #106 as is (the `directions` error stays); Andrea chose to fix the Krapp2021 file and publish a new Zenodo version (file and record version 2.3.0, published by Claude via the API with Andrea's token, after Andrea checks the draft), and to leave the `dataset_list` branch alone until the release.
- **Notes changed:** `handover.md`, `summary.md`.

## 2026-12-06 (laptopX1): `speedreview2` finished: Barreto2023 fixed, merged with `dev`, PR opened

- **Done:** merged `dev` (PR #102 squash, PR #104) into `speedreview2` without rewriting history (`aa85e3d`, merge-tree with base `3e5875a`), and again after PR #103 (`594fc4c`); fixed the Barreto2023 regression of the layer windows (`bd873bd`): files whose NetCDF chunks hold several time steps (Barreto2023: 715) are read one chunk per call, single-step files keep the windows, and non-NetCDF sources (CHELSA VRTs, in memory) go back to `dev`'s single call (new internal `netcdf_time_chunk()`, via `ncdf4`); contiguous variables ignored (`d931212`), NetCDF data with unknown chunks read in windows (`8272bfe`), custom datasets opened with `terra::sds()` read by their file's chunks (`650a392`); version `2.2.0.9017`.
- **Where:** branch `speedreview2` (pushed), PR #106 into `dev` (open).
- **Result:** whole calls, `dev` → tip (laptop, indicative; outputs identical in all 14 workloads): 100 global locations over Krapp2021 2313 s (one run, 131 GB read) → 6.4 s; 2000 locations over Barreto2023 145 s → 5.8 s; Krapp2021 2000-location slice 19.2 → 10.6 s, 612 → 325 MB; Barreto2023 series 2.78 → 2.63 s (10.1 s before the fix). Tests: 1637 expectations, 0 failures at `650a392`; five independent agent checks.
- **Decisions:** speed up Barreto2023 assuming terra >= 1.9-1 (Andrea); keep the dev layout for CHELSA and other non-NetCDF sources, after Andrea asked whether the change affects CHELSA (Claude, within Andrea's instruction); accept the 50 ms that `ncdf4::nc_open()` adds per Beyer2020 call (Claude); still open for Andrea: `directions` errors with `nn_interpol`/`buffer`, and the biome sea value.
- **Notes changed:** `code_review_2026-12.md` (follow-up section, first-round findings marked fixed), `.claude/CLAUDE.md` (Barreto2023 chunks and slow `rast()`), `handover.md`, `summary.md`.

## 2026-12-06 (laptopX1gen14): Add `make_custom_nc()` and custom netcdf fast path in `region_series()` (PR #103)

- **Done:** Integrated Michela Leonardi's regional netCDF cache workflow (`EvolEcolGroup/forager_chestnut`) as exported `make_custom_nc()` (with auto-VRT creation for `*_vsi` datasets, atomic `.tmp.nc` writes, fixed 2D `get_resolution()` memory estimation, true `overwrite = FALSE` append preserving existing variables, `validate_nc()`-compliant variable/global metadata, and optional resampling with nearest-neighbour for `biome`). Updated `region_series()` with a single-open `terra::sds()` fast path for `dataset = "custom"`, single-pass `terra::crop(..., mask = TRUE)`, and `sf`/`sfc` crop support. Added offline `Example` tests and a skipped-on-CRAN/offline tiny-chunk (`6×6` px) CHELSA 2.1 + TraCE21k test.
- **Where:** PR #103 (branch `chelsacustom`, deleted) squash-merged into `dev` (`7e18419`, version `2.2.0.9016`), co-authored with Michela Leonardi (`Co-authored-by:` trailer preserved).
- **Result:** Local `lint_package()` 0 lints, `1472` tests pass (incl. live CHELSA test; skipped on CRAN when `NOT_CRAN` unset), `R CMD check --as-cran` 0 errors / 0 notes; CI green on `lint`, all 5 `R-CMD-check` platforms, `no-suggests`, and `pkgdown` (`test-coverage` had 3 unrelated transient Zenodo failures in `test_filenames_hyde.R`; Andrea chose to merge).
- **Decisions:** Name `make_custom_nc()`, single `path_to_nc` argument with netCDF global attributes (no `.rds` sidecar) and `keep_temp = FALSE` default, auto-create missing VRTs for `*_vsi` datasets, and credit Michela Leonardi as GitHub co-author (Andrea).
- **Notes changed:** `progress.md`, `handover.md`, `summary.md`.

## 2026-12-06 (laptopX1): CodeRabbit review of PR #102, merged (`speedreview`)

- **Done:** pushed `speedreview` as PR #102. CodeRabbit raised 2 points: (1) since `1e6dbcf`, longitude/latitude locations in projected custom datasets were no longer projected to the dataset's CRS (as `terra::extract()` did) and became `NA`: fixed in `1222bfe` with the internal `project_lonlat_coords()`, which also fixes `nn_interpol`/`buffer` for them (wrong on `dev`); an independent agent check led to a doc correction (`bbbaeb9`) and an extended test (`19f6ab4`). (2) Sparse `location_slice()` requests read the whole cells-by-layers block: not a regression with terra >= 1.9-50 (whose `extract(layer=)` does the same); deferred, CodeRabbit agreed.
- **Where:** PR #102 squash-merged into `dev` (`a784023`, version `2.2.0.9014`); branch `speedreview` deleted.
- **Result:** all 12 CI checks green (the `test-coverage` URL checks needed two re-runs: Zenodo, then PaleoClim, were briefly unreachable); CodeRabbit's re-review of the new commits had no comments.
- **Decisions:** Andrea asked to deal with CodeRabbit's comments and merge once clean; within that, Claude fixed the CRS regression in the PR and deferred the sparse-read change (recorded in the report; layer-window reads are being tried on `speedreview2`).
- **Notes changed:** `code_review_2026-12.md` (PR review fixes, terra finding), `handover.md`, `summary.md`.

## 2026-12-06 (laptopX1): Speed review of the whole package (`speedreview`)

- **Done:** profiled the main functions on Beyer2020/Krapp2021 and made 6 speed fixes (point extraction reads each cell once, binary-search time lookup, `df_from_region_series()` binds once, single-pass land/ice masks with `classify()`, `clamp()` in `delta_downscale()`); an independent agent check then led to 3 follow-ups and 2 bug fixes (non-numeric coordinates, locations outside the raster taking cell 1's value with `nn_interpol`/`buffer`).
- **Where:** local branch `speedreview` (not pushed), `1e6dbcf`..`c3824b2` plus report `d300fa3`; version `2.2.0.9014`.
- **Result:** `df_from_region_series()` world Beyer2020 123 s → 13.6 s; `location_series()` Krapp2021 100 locations 8.2 s → 4.3 s, 1.5 → 0.56 GB (laptop, indicative); 1508 tests pass, outputs identical to `dev` except the intended changes.
- **Decisions:** branch name `speedreview`; `df_from_region_series()` rows numbered 1..n; clear error for `NA` dates; non-numeric coordinates error in all cases; fix the cell-1 bug on this branch (Andrea).
- **Notes changed:** `code_review_2026-12.md` (new), `README.md`, `handover.md`, `summary.md`.

## 2026-12-05 (laptopX1gen14): Restrict CI live URL checks to `test-coverage` workflow (#77)

- **Done:** Added `skip_if_not_checking_urls()` in `tests/testthat/helper-url_is_valid_retry.R` and applied it across all seven `test_filenames_*.R` files; enabled `PASTCLIM_CHECK_URLS=true` (and `NOT_CRAN=true`) only in `.github/workflows/test-coverage.yaml`.
- **Where:** `dev` (`99aa7a8`), PR #101 (merged, version `2.2.0.9013`); closed issue #77 (0 open GitHub issues remain on `EvolEcolGroup/pastclim`).
- **Result:** All 11 CI checks green including `codecov/project` and `codecov/patch`; CI URL checks reduced from 7 parallel jobs to 1, and skipped on CRAN.
- **Decisions:** Run live URL checks only in `test-coverage` on CI, while keeping them on by default locally (Andrea).
- **Notes changed:** `progress.md`, `handover.md`, `summary.md`.

## 2026-12-05 (laptopX1gen14): Fix `get_land_mask()` for single-variable downloads (#78)

- **Done:** Updated `get_land_mask()` for `Barreto2023`, `WorldClim`, and `paleoclim` to derive the land mask from any already-downloaded variable (via `choose_land_mask_var()`, preferring `bio01` then non-ratio climate vars) instead of requiring `bio01`, improved missing-variable error messages and `?get_land_mask` docs, and added offline unit tests.
- **Where:** `dev` (`c403419`), PR #100 (merged, version `2.2.0.9012`); closed issue #78.
- **Result:** All 11 CI checks green; `1479` tests pass (`0` fail, `0` warn, `0` lints).
- **Decisions:** Pure-R fix using any downloaded variable (Option 1), without creating a standalone Zenodo landmask NetCDF (Andrea).
- **Notes changed:** `progress.md`, `handover.md`, `summary.md`.

## 2026-12-05 (laptopX1gen14): HYDE/WorldClim fixes, code review, perf pass, and CHELSA02 COG migration

- **Done:** Migrated `HYDE_3.3_baseline` to Zenodo mirror and fixed `Barreto2023` URLs/metadata; fixed WorldClim future sequential downloads (`10m` included), monthly VRT naming, and `clean_data_path()` caches; merged the October 2026 code review plus all open decisions (`Q1`, `Q2`, `Q3`, `Q5`, `Q6`); implemented pure-R/`terra` speedups (incl. cherry-picking `region_slice` crop-before-mask) and migrated CHELSA 2.1 URLs to 512×512 tiled COGs on `chelsa02` with VRT `-273.15` °C offset.
- **Where:** `dev` (`0372095`..`b936c10`), PRs #94, #95, #92, #97, #98, #99 (all merged into `dev`, version `2.2.0.9011`); closed issues #91 and #93.
- **Result:** Full test suite passes (`1470` pass, `0` fail, `0` warn, `0` lints); up to 45–65× faster `bioclim_vars()`, ~50× faster TraCE21k VSI VRT setup, and up to 6.95× faster CHELSA 2.1 `/vsicurl/` crops on `laptopX1gen14` (indicative).
- **Decisions:** Pure R/`terra` only (no C++ rewrites without permission); Q1 `buffer = TRUE` includes focal cell + clarified docs; Q2 random tie-breaking in `mode()`; Q3 fix half-cell extent shift in `bathy_to_spatraster()`; Q5 `time_ce` in `get_ice_mask()`; Q6 remove dead `disagg()` block in `delta_downscale()`; kept `region_slice` and `chelsa_links` remote branches pending cleanup decision (Andrea).
- **Notes changed:** moved `code_review_2026-10.md` to `dev_notes/`; created `README.md`, `progress.md`, `handover.md`, `summary.md`.
