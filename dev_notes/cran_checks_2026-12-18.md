# CRAN pre-submission checks, 2026-12-18

Run on laptopX1gen14 from `dev` `ec1bc3d5` (`2.2.0.9027`), with the
`submit-to-cran` checklist. R CMD check: `devtools::check(remote = TRUE,
manual = TRUE)`, which sets `NOT_CRAN=true`, so the live url tests ran.

## Summary

**Not ready.** 3 issues fixed on `cran-fixes-2026-12-18` (one of them
blocking: every CHELSA 2.1 url was broken); 3 blocking decisions open
(version, NEWS heading, cran-comments), plus the examples question. The
full R CMD check must be run again after the fixes, ideally with `marmap`
and HTML Tidy installed.

R CMD check on `ec1bc3d5`: 1 ERROR (23 test failures, all CHELSA urls),
2 NOTEs (incoming feasibility; HTML manual not validated, no `tidy`).
Vignettes, PDF manual, examples: OK.

## Fixed on `cran-fixes-2026-12-18`

- `b14b6f9b` URLs: the CHELSA-TraCE21k website link gave 404 (CRAN's
  incoming check flagged it); now
  `https://www.chelsa-climate.org/datasets/chelsa-trace21k-centennial`,
  in `CHELSA_trace21k_1.0` (roxygen) and vignette `a2_custom_datasets`.
- `86e2a5b3` Spelling: 17 valid words added to `inst/WORDLIST` (CHELSA's,
  GDAL, GeoTIFF(s), NetCDF, VRTs, WorldClim's, terra, urls, ...). No real
  typos; spell check now clean.
- `2d7a8834` **Blocking:** CHELSA moved its `chelsa02` bucket from
  `os.unil.cloud.switch.ch` (now HTTP 403 for every file) to
  `zhc-c.s3.cloud.switch.ch` (the host the CHELSA website links to). Changed
  `chelsa_root` in `filenames_chelsa_present()` and
  `filenames_chelsa_future()`, and the host in `test_download_dataset.R`;
  NEWS item added (**read it**). The 23 failures were all this; the five
  affected test files now pass with live urls (201 expectations, 0
  failures).

## Needs your decision

1. **Version** (blocking): DESCRIPTION has `2.2.0.9027`; CRAN has `2.2.0`.
   Suggestion: `2.3.0`.
2. **NEWS heading** (blocking): `# pastclim (development version)` must
   become `# pastclim 2.3.0`. The list is long (about 50 items) and could be
   grouped (new features, speed, fixes) before release.
3. **cran-comments.md** (blocking): still describes 2.2.0 (Windows
   time-out of `distance_from_sea()`, DOI false positive). To be redrafted
   from the remote checks.
4. **Examples**: 39 help pages of exported functions have no `@examples`
   (e.g. `location_slice()`, `location_series()`, `region_series()`,
   `region_slice()`, `download_dataset()`, `get_land_mask()`,
   `get_time_bp_steps()`, `time_bp()`). CRAN accepted 2.2.0 this way, but
   a reviewer may ask. Suggestion: write them with the `Example` dataset,
   `\donttest{}` for downloads, in a separate PR.
5. **VRTs built with `dev` since PR #110** (`*_v1.1.0_vsi.vrt`) point to
   the old host and are not rebuilt, as their names have not changed. CRAN
   users (v1.0.0 VRTs) are unaffected: they get v1.1.0 VRTs with the new
   host. Options: bump the CHELSA `_vsi` VRT names again (v1.2.0, in
   `data-raw/data_files/dataset_list_included.csv` and its derived data),
   or tell the few dev users to delete their v1.1.0 VRTs. Suggestion: bump,
   since the release is the moment to do it and `dataset_list` will be
   updated then anyway.
6. **Tools**: `marmap` (Suggests, on CRAN) is not installed here, so its
   tests were skipped; HTML Tidy is missing, so the HTML manual was not
   validated. Install with `install.packages("marmap")` and
   `sudo apt install tidy`, then rerun the check.

## Ignored false positives

- `https://stackoverflow.com/` (README.md) 403: Stack Overflow blocks
  bots; works in a browser.
- NOTE "Version contains large components (2.2.0.9027)": goes away with the
  release version.
- No line needed in cran-comments for these.

## Commands to re-run once the branch is merged

```r
devtools::document()
spelling::spell_check_package()
source("~/.claude/skills/submit-to-cran/scripts/url_checks.R"); check_urls(".")
res <- devtools::check(".", remote = TRUE, manual = TRUE, error_on = "never")
```

Then the remote checks (R-hub, win-builder, mac-builder), each with
Andrea's OK.

## Decisions (Andrea, 2026-12-18)

- Release as `2.3.0`; group and summarise the NEWS items; update
  `cran-comments.md` (release PR, after the fixes and the examples).
- Write examples for the exported functions, in a separate PR.
- Bump the VRT names of virtual CHELSA 2.1 datasets: done in `cc5258e2`
  (v1.2.0, dataset list v2.3.3; TraCE21k stays v1.1.0, its host did not
  change). The `dataset_list` branch must get list v2.3.3 at the release.
- `marmap` installed; HTML Tidy installed by Andrea.

## Second run (2026-12-18, local branch `release_2.3.0`)

`release_2.3.0` = this branch + PR #121 (examples) + version 2.3.0,
grouped NEWS and the new `cran-comments.md`. With `marmap` and HTML Tidy
installed:

- R CMD check `--as-cran`: 0 errors, 0 warnings, 2 NOTEs, both false
  positives: `https://stackoverflow.com/` (README) answers 403 to bots
  (explained in cran-comments); "unable to verify current time" (R's time
  server, `worldclockapi.com`, does not answer from here).
- URL check: nothing to fix. Spelling: clean. Examples: all run with no
  data path configured.
- Reverse dependencies, checked against pastclim 2.3.0 (CRAN sources):
  `crstools` 1.2.0 OK, `tidysdm` 1.0.4 OK.
- CI found two more problems, fixed on their PRs: a lint (line length) of
  the new TraCE21k link (`2140821f`), and the example of
  `get_biome_classes()`, which needed a data path (#121, `e0848d2c`).
