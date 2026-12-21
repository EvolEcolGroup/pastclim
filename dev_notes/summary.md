# pastclim: summary

Updated 2026-12-21 (laptopX1gen14), after the 2.3.0 release. One section: the package's issue in dramanica/claude_jobs, with the
single list of its tasks. Its first paragraph, status and next steps are
copied into the issue (`scripts/sync_issue.py`).

## pastclim: dramanica/claude_jobs#29

Dataset URL fixes, October 2026 code review resolution, pure-R/`terra` performance optimizations, CHELSA 2.1 COG migration, regional custom netCDF caching (`make_custom_nc()`), a December 2026 speed review, new Beyer2020 files (uncut and cut), and a k-d tree IDW for delta downscaling (PR #115).

**Status.** pastclim 2.3.0 is released (`main` at `42b67b0d`, GitHub release `v2.3.0`, PRs #120–#125 merged), and `dev` is merged with `main` and bumped to `2.3.0.9000`. The `dataset_list` branch still needs updating to list v2.3.3 for `update_dataset_list()`, and the Beyer2020 vegetation rerun (BIOME4) awaits Andrea's decision. See `dev_notes/beyer2020_repackage.md` and `dev_notes/handover.md`.

The Beyer2020 work: `data-raw/to_update/repackage_beyer2020 rewrite.R` (May 2023, never run since) makes "uncut" files (ice sheets and internal seas kept, for downscaling) next to the usual land-only ones. Run on 2026-12-11 (8 min), it needed three fixes: figshare's download urls now return a bot check (use `ndownloader.figshare.com` and check the MD5), `region_slice()` needs `bio_variables =`, and `cdo` is only in a conda env. Every climate variable is identical to the figshare data and to v1.2.2 (0 differences). The 2020 "water bodies" are 168,756 cell-timesteps of exposed shelf with no simulated vegetation (99.5% are sea today), not lakes; the 2021 file fills them, but changes `npp` in about 766,000 further cell-timesteps, mostly between 30°S and 30°N, without explanation. The `pastclim_downscale_Beyer` project uses the uncut monthly temperature and precipitation, which the rerun will not change.

`main` (`2.3.0`, `42b67b0d`) and `dev` (`2.3.0.9000`) include PRs #102–#112, #115 and #117–#125 (the speed review and its follow-up, `make_custom_nc()` with Michela Leonardi, the CodeRabbit fixes, `crop_vrt_parallel()` fixes, rebuilt CHELSA VRTs, servers that are down, CI speed-ups, HTTP status of downloads, custom files that open only the requested variables, graceful download errors, CRAN fixes, examples on all exported functions, and Example dataset rechunking), with `0` open GitHub issues. Krapp2021's biome file v2.3.0 declares the sea as missing (NEWS).

**Next steps**
- [ ] **P2** [decide] How should the vegetation model (BIOME4) be rerun for Beyer2020, on the full land mask including the exposed shelf? Options: ask Robert Beyer to rerun it, or for his set-up (recommended: he made both runs, and only he knows what the 2021 run changed in the tropics); run BIOME4 ourselves on the Beyer climate. Blocks the new Beyer2020 files.
- [ ] **P2** [claude] Update the `dataset_list` branch to list v2.3.3 (left alone until the 2.3.0 release so 2.2.0 users did not get broken VRTs; `dev_notes/cran_checks_2026-12-18.md`): done when `dataset_list` serves v2.3.3.
- [ ] **P3** [claude] Follow-ups of the download errors: make `download_etopo()` catch transfers the server cuts short without an error (check that terra opens the file, or resume), raise local curl errors (e.g. a full disk) unchanged, and check the VRT of each parallel job of `make_custom_nc()` after a failure (CodeRabbit on PR #119): done when each case gives the right error.
- [ ] **P3** [claude] After the rerun, fix `repackage_beyer2020 rewrite.R` (vegetation from the rerun, figshare urls with MD5 check, `bio_variables =`, topography), then regenerate the uncut and cut files on manica01 and check them with `dev_notes/beyer2020_repackage/compare_beyer2020.R`: done when they pass the checks of `beyer2020_repackage.md`.
- [ ] **P3** [claude] Check the WorldClim url tests now that `geodata.ucdavis.edu` answers again (HTTP 200, 2026-12-11): done when they pass.
- [ ] **P3** [cleanup] Remove PR #109's worktree `wt_cvp` and scratch libraries on laptopX1, the merged branches `server_down` and `ci_speedup`, and the old HYDE branches (`hyde-zenodo`, `fix_hyde`, `hyde_fix`, already in `dev` via PR #94), with Andrea's OK: done when removed.
- [ ] **P3** [andrea] Revoke the Zenodo token (`~/.config/zenodo/token` on laptopX1) unless more uploads are planned (the new Beyer2020 files will need one): done when revoked and the file deleted.

**Done**
- Release 2.3.0: PRs #120–#125 merged, `main` at `42b67b0d`, GitHub release `v2.3.0` published, `main` merged into `dev`, `dev` bumped to `2.3.0.9000`, `cran_submission` deleted, 2026-12-21.
