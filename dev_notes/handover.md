# pastclim: handover

Updated 2026-12-06 (laptopX1), after CodeRabbit's comments on PR #105 were
fixed and pushed, and the fixed Krapp2021 biome file was published on Zenodo.
For the next session: read this and `summary.md` first. History is in
`progress.md`; designs and reports are listed in `README.md`.

## Branches

| branch | purpose | base | pushed | merged |
|---|---|---|---|---|
| `dev` | active development branch (`2.2.0.9017`, `a949648`, PRs #102, #103, #104 and #106 merged) | `main` | yes | — |
| `chelsa-vrt-speed` | PR #105: GDAL VSI options for CHELSA VRTs, `n_cores` parallel reads, CHELSA 2.1 `1m`/`2m`/`4m`/`8m` VSI datasets; `dev` merged in, version `2.2.0.9018`, CodeRabbit's comments fixed (`97c4cf0`) | `dev` `a949648` | yes | no (PR #105) |
| `speedreview2` | PR #106, squash-merged (`a949648`); local worktree removed; delete the branch once Andrea agrees | `dev` | yes | yes (#106) |
| `dataset_list` | hosts `dataset_list_included.csv` for `update_dataset_list()` (still at list v1.2.2, older than CRAN's 1.3.9) — **keep**; leave alone until a release (Andrea, 2026-12-06) | — | yes | — |
| `region_slice` | Michela's crop-before-mask change (already cherry-picked in PR #97) | `dev` | yes | cherry-picked (#97) |
| `chelsa_links` | Michela's `chelsa01` URL test (returns 404 on both Switch hosts; TraCE21k stays on `chelsav1`) | `dev` | yes | obsolete (do not merge) |

The hashes in `code_review_2026-12.md` are those of the commits of PRs #102
and #106 (listed on their pages on GitHub).

## Next tasks

The next steps of `summary.md`, in the same order and with the same labels.

### 1. **P2** [review] Merge PR #105

- **Branch:** `chelsa-vrt-speed` (worktree
  `/media/andrea/annex/tmp/claude/pastclim/wt105` on laptopX1; check
  worktree `chk105` there too).
- **State:** the 12 fix commits (`4b7c9f4`..`97c4cf0`) answer CodeRabbit's
  two reviews (13 inline comments and a nitpick, each answered on its
  thread, plus a summary comment); checked by two independent agent passes
  (reports: `/media/andrea/annex/tmp/claude/pastclim/verify105_cr/RESULTS.txt`
  and `RESULTS2.txt` on laptopX1); 1988 tests pass, 0 lints.
- **Do:** CI is green on `97c4cf0` (all 5 workflows); check for new
  CodeRabbit comments on the push; answer or fix new comments (one commit each, checked by an independent agent, the bump stays
  `2.2.0.9018`); squash-merge on Andrea's approval
  (`gh api -X PUT repos/EvolEcolGroup/pastclim/pulls/105/merge -f
  merge_method=squash`).
- **Done when:** PR #105 is merged.

### 2. **P2** [claude] Point pastclim at the new Krapp2021 biome file

- **Plan:** `~/.claude/plans/sunny-exploring-puddle.md` on laptopX1 (step
  4; steps 1–3 are done).
- **The new file:** `Krapp2021_biome_v2.3.0.nc` (md5
  `794a7d08fff2733629e0aff25b5f8e38`), in Zenodo record 24906555 (DOI
  10.5281/zenodo.24906555, version 2.3.0, the latest of concept 7065054):
  `https://zenodo.org/record/24906555/files/Krapp2021_biome_v2.3.0.nc?download=1`.
  It adds `missing_value = -2147483648` to `biome`; the data are unchanged.
  The old version (record 8415273) keeps v1.2.2, so old pastclim versions
  still work. A local copy and the check script (`check_pastclim.R`) are in
  `/media/andrea/annex/tmp/claude/pastclim/krapp_fix/` on laptopX1.
- **Do:** on a branch from `dev` after PR #105 (e.g. `krapp_biome_na`):
  - in `data-raw/data_files/dataset_list_included.csv`, the `biome,Krapp2021`
    row: `file_name`, `download_path` (the URL above), `version` `2.3.0`;
    bump `dataset_list_v` in the first row only (2.3.0 → 2.3.1);
  - regenerate `R/sysdata.rda` with
    `data-raw/make_data/make_internal_datasets.R`;
  - add the `ncatted` line for `missing_value` to
    `data-raw/to_update/repackage_krapp2021.sh` (after line 43);
  - a NEWS item (re-download with `download_dataset("Krapp2021", "biome")`),
    and a test that the sea cells are `NA`, which skips without the file;
  - version bump; PR; merge on Andrea's approval.
- **Then:** mark the biome finding resolved in `code_review_2026-12.md`;
  delete `krapp_fix/`.
- **Done when:** the PR is merged.

### 3. **P2** [decide] Delete stale remote branches?

- **Do:** ask Andrea whether to delete `origin/region_slice` (cherry-picked
  in PR #97), `origin/chelsa_links` (404 URLs), `origin/extract_benchmark`
  (an old copy of `dev`), `origin/codereview` (merged in #92) and
  `origin/speedreview2` (merged in #106). Keep `origin/dataset_list`.
- **Check:** `git ls-remote --heads origin`.
- **Done when:** deleted or explicitly kept.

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
- **Do:** once PR #105 and the Krapp2021 fix are in, run the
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
