# pastclim: handover

Updated 2026-12-06 (laptopX1), after PR #106 was merged, PR #105 was merged
with `dev`, and the fixed Krapp2021 biome file was built.
For the next session: read this and `summary.md` first. History is in
`progress.md`; designs and reports are listed in `README.md`.

## Branches

| branch | purpose | base | pushed | merged |
|---|---|---|---|---|
| `dev` | active development branch (`2.2.0.9017`, `a949648`, PRs #102, #103, #104 and #106 merged) | `main` | yes | — |
| `chelsa-vrt-speed` | PR #105: GDAL VSI options for CHELSA VRTs, `n_cores` parallel reads, CHELSA 2.1 `1m`/`2m`/`4m`/`8m` VSI datasets; `dev` merged in (`8e57925`), version `2.2.0.9018` | `dev` `a949648` | yes | no (PR #105) |
| `speedreview2` | PR #106, squash-merged (`a949648`); delete once Andrea agrees | `dev` | yes | yes (#106) |
| `dataset_list` | hosts `dataset_list_included.csv` for `update_dataset_list()` (still at list v1.2.2, older than CRAN's 1.3.9) — **keep**; leave alone until a release (Andrea, 2026-12-06) | — | yes | — |
| `region_slice` | Michela's crop-before-mask change (already cherry-picked in PR #97) | `dev` | yes | cherry-picked (#97) |
| `chelsa_links` | Michela's `chelsa01` URL test (returns 404 on both Switch hosts; TraCE21k stays on `chelsav1`) | `dev` | yes | obsolete (do not merge) |

The hashes in `code_review_2026-12.md` are those of the commits of PRs #102
and #106 (listed on their pages on GitHub).

## Next tasks

The next steps of `summary.md`, in the same order and with the same labels.

### 1. **P2** [andrea] Create a Zenodo token for the Krapp2021 record

- **Do:** at https://zenodo.org/account/settings/applications/tokens/new/
  create a token with the scopes `deposit:write` and `deposit:actions`, and
  save it in a terminal (not in a Claude chat):
  `mkdir -p ~/.config/zenodo && (umask 077; read -rs -p "Zenodo token: " t && printf '%s' "$t" > ~/.config/zenodo/token); echo`.
- **Done when:** `~/.config/zenodo/token` exists; revoke the token after
  the new version is published.

### 2. **P2** [claude] Publish the fixed Krapp2021 biome file and point pastclim at it

- **Plan:** `~/.claude/plans/sunny-exploring-puddle.md` on laptopX1 (steps
  3–5; steps 1–2 are done).
- **The problem:** `Krapp2021_biome_v1.2.2.nc` stores the sea cells as
  -2147483648 (R's `NA_integer_`) without a `_FillValue` or
  `missing_value`, so terra reads them as numbers. With `nn_interpol` or
  `buffer`, sea neighbours count in the modal biome (400 European
  locations: 104 biome `NA` with `nn_interpol`, 66 with the fix), and
  `distance_from_sea("Krapp2021")` stops with "no locations to compute
  distance from". Only this file is affected (the other Krapp2021 files and
  Example declare missing values).
- **The fixed file:**
  `/media/andrea/annex/tmp/claude/pastclim/krapp_fix/Krapp2021_biome_v2.3.0.nc`
  (md5 `794a7d08fff2733629e0aff25b5f8e38`), made with `ncatted -h -a
  missing_value,biome,c,l,-2147483648` plus `pastclim_version`,
  `description` and `history` attributes. Raw data identical to v1.2.2 in
  all 800 layers; with terra, the sea is `NA` and every other value is
  identical; land and ice masks hold the same cells (missing cells NaN, as
  for Example); `distance_from_sea()` works; `bio01` unchanged. Check script:
  `krapp_fix/check_pastclim.R`.
- **Zenodo:** record 8415273 (concept 7065054, v1.4.0) is the latest
  version. With the token, via the InvenioRDM API: new version, import the
  25 files, replace the biome file, version "2.3.0" with a changelog line,
  then **stop for Andrea to check the draft**, and publish only on Andrea's
  go-ahead.
- **pastclim:** on a branch from `dev` after PR #105: the biome row of
  `data-raw/data_files/dataset_list_included.csv` (file name, URL, version)
  and `dataset_list_v` (2.3.0 → 2.3.1), `R/sysdata.rda` via
  `data-raw/make_data/make_internal_datasets.R`, a `missing_value` line in
  `data-raw/to_update/repackage_krapp2021.sh`, NEWS, a test that skips
  without the file; version bump; PR.
- **Done when:** the new Zenodo version is published and the PR is merged.

### 3. **P2** [decide] CodeRabbit's comments on PR #105

- **Branch:** `chelsa-vrt-speed` (worktree
  `/media/andrea/annex/tmp/claude/pastclim/wt105` on laptopX1).
- **The comments** (8, none answered):
  - major:
    - the parallel path finds the VRT's bands by matching `time_bp`, so
      `time_bp<-` relabelling gives the wrong bands;
    - it ignores `max_values`, so large extractions with `n_cores > 1` can
      exhaust memory;
    - `sf::gdal_utils(config_options = )` needs sf >= 1.0-10 (DESCRIPTION
      allows 1.0-9);
  - minor:
    - `make_custom_nc()`: `n_cores` placed before `verbose` breaks
      positional calls;
    - `make_custom_nc()`: parallel fetching overrides
      `strategy = "per_variable"`;
    - user-set GDAL options are overwritten in workers and in the VRT probe;
    - the CHELSA 2.1 1990 timestamp wording.
- **Do:** if Andrea agrees, fix the real ones, one commit each with a test,
  each checked by an independent agent; reply to all; keep the single bump
  (`2.2.0.9018`).
- **Done when:** PR #105 is merged.

### 4. **P2** [decide] Delete stale remote branches?

- **Do:** ask Andrea whether to delete `origin/region_slice` (cherry-picked
  in PR #97), `origin/chelsa_links` (404 URLs), `origin/extract_benchmark`
  (an old copy of `dev`), `origin/codereview` (merged in #92) and
  `origin/speedreview2` (merged in #106). Keep `origin/dataset_list`.
- **Check:** `git ls-remote --heads origin`.
- **Done when:** deleted or explicitly kept.

### 5. **P3** [decide] Prepare the next CRAN release (2.3.0) from `dev`?

- **Branch:** `dev` → `main` via release PR (load `submit-to-cran` skill only
  when Andrea explicitly asks).
- **Do:** once PR #105 and the Krapp2021 fix are in, run the
  `submit-to-cran` checklist (R CMD check `--as-cran`, spelling, URLs,
  win/mac-builder, R-hub). The fixed biome file reaches CRAN users with it.
- **Done when:** Package passes all CRAN pre-submission checks.

## Desktop queue

None currently queued.

## Backlog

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
- Note on local lint: `lintr::lint_package()` reports 5
  `object_usage_linter` lints in `download_chelsa*.R` when an older pastclim
  is installed in the user library; CI (which installs the local package)
  reports none.
