# pastclim: summary

Updated 2026-12-12 (manica01, from laptopX1gen14), after PR #115 was
merged. One section: the package's issue in dramanica/claude_jobs, with the
single list of its tasks. Its first paragraph, status and next steps are
copied into the issue (`scripts/sync_issue.py`).

## pastclim: dramanica/claude_jobs#29

Dataset URL fixes, October 2026 code review resolution, pure-R/`terra` performance optimizations, CHELSA 2.1 COG migration, regional custom netCDF caching (`make_custom_nc()`), a December 2026 speed review, new Beyer2020 files (uncut and cut), and a k-d tree IDW for delta downscaling (PR #115).

**Status.** PR #115 (k-d tree IDW for delta downscaling: 14–17 s instead of over 70 min per 5-minute delta matrix) is merged into `dev` (`98301e41`, `2.2.0.9024`); `pastclim_downscale_Beyer` and the Armstrong rerun use it. The new Beyer2020 files (v1.3.1, uncut and cut) were made and checked on manica01: their climate is identical to pastclim's v1.2.2, but the 2020 vegetation has an artefact (biome "water bodies" with zero NPP on the exposed shelf) and the 2021 vegetation also raises tropical NPP/LAI by 20–29%, so Andrea wants the vegetation model rerun first. See `dev_notes/beyer2020_repackage.md` and `dev_notes/handover.md`.

The Beyer2020 work: `data-raw/to_update/repackage_beyer2020 rewrite.R` (May 2023, never run since) makes "uncut" files (ice sheets and internal seas kept, for downscaling) next to the usual land-only ones. Run on 2026-12-11 (8 min), it needed three fixes: figshare's download urls now return a bot check (use `ndownloader.figshare.com` and check the MD5), `region_slice()` needs `bio_variables =`, and `cdo` is only in a conda env. Every climate variable is identical to the figshare data and to v1.2.2 (0 differences). The 2020 "water bodies" are 168,756 cell-timesteps of exposed shelf with no simulated vegetation (99.5% are sea today), not lakes; the 2021 file fills them, but changes `npp` in about 766,000 further cell-timesteps, mostly between 30°S and 30°N, without explanation. The `pastclim_downscale_Beyer` project uses the uncut monthly temperature and precipitation, which the rerun will not change.

`dev` (`2.2.0.9027`) has PRs #102–#112, #115 and #117–#119 merged (the speed review and its follow-up, `make_custom_nc()` with Michela Leonardi, the CodeRabbit fixes, `crop_vrt_parallel()` fixes, rebuilt CHELSA VRTs, servers that are down, CI speed-ups, HTTP status of downloads, custom files that open only the requested variables, and every download explaining a server that does not respond, with tests that then skip), and `0` open GitHub issues. Krapp2021's biome file v2.3.0 declares the sea as missing (NEWS).

**Next steps**
- [ ] **P2** [decide] How should the vegetation model (BIOME4) be rerun for Beyer2020, on the full land mask including the exposed shelf? Options: ask Robert Beyer to rerun it, or for his set-up (recommended: he made both runs, and only he knows what the 2021 run changed in the tropics); run BIOME4 ourselves on the Beyer climate. Blocks the new Beyer2020 files.
- [ ] **P3** [claude] Follow-ups of the download errors: make `download_etopo()` catch transfers the server cuts short without an error (check that terra opens the file, or resume), raise local curl errors (e.g. a full disk) unchanged, and check the VRT of each parallel job of `make_custom_nc()` after a failure (CodeRabbit on PR #119): done when each case gives the right error.
- [ ] **P3** [claude] After the rerun, fix `repackage_beyer2020 rewrite.R` (vegetation from the rerun, figshare urls with MD5 check, `bio_variables =`, topography), then regenerate the uncut and cut files on manica01 and check them with `dev_notes/beyer2020_repackage/compare_beyer2020.R`: done when they pass the checks of `beyer2020_repackage.md`.
- [ ] **P3** [claude] Check the WorldClim url tests now that `geodata.ucdavis.edu` answers again (HTTP 200, 2026-12-11): done when they pass.
- [ ] **P3** [cleanup] Remove the branches of PRs #117–#119 (and the worktrees `pastclim_custom_one_var` and `pastclim_graceful`), PR #109's worktree `wt_cvp` and scratch libraries on laptopX1, the merged branches `server_down`, `ci_speedup` and `fast_idw` (local and origin; `fast_idw` has the worktree `~/git/pastclim_fast_idw` on manica01), and the old HYDE branches (`hyde-zenodo`, `fix_hyde`, `hyde_fix`, already in `dev` via PR #94), with Andrea's OK: done when removed.
- [ ] **P3** [andrea] Revoke the Zenodo token (`~/.config/zenodo/token` on laptopX1) unless more uploads are planned (the new Beyer2020 files will need one): done when revoked and the file deleted.
- [ ] **P3** [decide] Prepare a CRAN release (2.3.0) from `dev`? Options: release now that PRs #110 and #111 are merged (recommended: CRAN users' virtual CHELSA datasets are broken until then, and WorldClim's server answers again), or wait for more changes.

**Done**
- PR #119 merged (`4e91f73c`, squash): every download and read of remote files explains a server that does not respond, and the live-server tests skip then; curl >= 6.0.0, no more httr; 2026-12-12.
- PRs #118 (`cf2fdd00`, custom files open only the requested variables) and #117 (`2b1f9160`, HTTP status of downloads, fixes #116) merged (squash), 2026-12-12.
- PR #115 merged (`98301e41`, squash, after CodeRabbit's two comments were fixed), 2026-12-12.
- PR #112 merged (`dce77ee`), 2026-12-09.
- PR #111 merged (`e05eafe`), 2026-12-08.
