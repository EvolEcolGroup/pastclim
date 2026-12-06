# Speed review of pastclim, December 2026

A review of the whole package for speed, after the performance pass of
PR #97. Each fix is one commit on the local branch `speedreview`, made from
`dev` at `a6d21e8` ("Update dev_notes for PR #101 / issue #77"), and pushed
as PR #102.

## Summary

- **Branch:** `speedreview` (PR #102), base `dev` `a6d21e8`, last fix
  `19f6ab4`.
- **Fix commits:** 14: 6 speed fixes, 3 follow-ups from the independent
  check (one of them documentation only), and 2 bug fixes it found; then,
  from CodeRabbit's review of PR #102, 1 bug fix (`1222bfec`) and 2
  follow-ups from its independent check (documentation, test). Plus the
  version bump to `2.2.0.9014` (`e6e9d2d`). The bump is not the last
  commit: the follow-ups came later, and a second bump in the same PR would
  break the one-bump-per-PR rule.
- **Findings not fixed:** 6, none blocking.
- **Headline numbers** (laptop, indicative; medians of 3 runs):
  `df_from_region_series()` over the 72 time steps of a world-wide
  `Beyer2020` series 123 s → 13.6 s; `location_series()` of 100 locations
  over the 800 time steps of `Krapp2021` 8.2 s → 4.3 s and 1.5 GB → 0.56 GB.
- **Behaviour changes:** four, all decided by Andrea, one from the PR
  review, plus four on odd inputs (see below).

## Verification

| Check | Result |
|---|---|
| Full test suite, tip `c3824b2` installed, `NOT_CRAN=true` (terra 1.9.50, R 4.6.2) | 1508 expectations, 0 failures, 2 skipped (both also skipped on `dev`: existing config file; `PASTCLIM_TEST` full download) |
| `lintr::lint_package()` (lintr 3.4.0) | 5 lints, the same 5 as on `dev`: `object_usage_linter` in `download_chelsa*.R`, caused by the older pastclim (2.2.0.9004) in the user library; CI lints the local package and reports none |
| `devtools::run_examples(run_donttest = TRUE)` | all run |
| Vignettes (`rmarkdown::render()`, tip installed) | all 5 render without errors (`a3` has its chunks switched off with `eval_chunk <- FALSE`) |
| Outputs `dev` vs tip (`identical()`) | identical in 33 checks on `Example`, `Beyer2020` and `Krapp2021`, except the intended changes (row names, `NA` dates); 8 further checks of the masks identical |
| Each test fails before its fix | yes, with the exceptions below |
| Independent check by a second agent (dev vs tip) | no change for realistic input apart from the intended ones; it found the regression fixed in `3a758a71`, the change fixed in `decf4f63`, the older bug fixed in `c3824b2b`, a documentation error (`25d0ac7a`) and the odd-input changes below |
| PR review fix: full test suite at `1222bfec` (`devtools::test()`, `NOT_CRAN=true`, terra 1.9-60) | 1514 expectations, 3 failures, all in the live HYDE URL test (`test_filenames_hyde.R`: Zenodo answered 500 or timed out at the time; the test is not changed by this PR), 2 skipped as above; the test file of `19f6ab4e` passes |
| PR review fix: `lintr::lint_package()` | the same 5 lints as above |
| PR review fix: independent check by a second agent (`dev`, `3e5875ad`, `1222bfec`) | longitude/latitude on projected series: direct values identical to `dev` (20 comparisons on 4 projections, 2000 points each, and 14 input cases); `nn_interpol`/`buffer` identical to the same points in native x/y; `Example`: 92 result sets identical to `3e5875ad`, without new warnings; it found the comment corrected in `bbbaeb90`, the test gap closed in `19f6ab4e`, the odd-input change and the finding on terra 1.8-93 below |

Exceptions to "each test fails before the fix":

- `a4333981` (`delta_downscale()`) is performance only and adds no test.
- The value checks added to the `get_land_mask()` and `get_ice_mask()` tests
  (`d89f6434`, `52ecc43a`) and the "picks the closest time step as which.min
  does" test (`fbb7ea09`) guard performance changes: they pass on the old
  code by design.
- The `extract_cell_layer()` test (`1e6dbcf9`) fails before the fix only
  because the helper did not exist; the commit is performance only.
- `25d0ac7a` and `bbbaeb90` change documentation only.
- `19f6ab4e` only extends the test of `1222bfec`; it fails on the code
  before `1222bfec`.

## How the review was done

- Read all R code, looking for loops, repeated reads of the same data,
  growing objects and multiple passes over rasters, and profiled
  (`Rprof`) the main user functions on the downloaded datasets at the scale
  users have: `Beyer2020` (72 time steps, 0.5°), `Krapp2021` (800 time steps,
  0.5°) and `Example`.
- Built `dev` and each prototype as users get them, each installed in its
  own library, and ran each in its own process, pinned to one core
  (`taskset -c 2`), three times in a balanced order (A B B A A B), on
  laptopX1 (indicative timings: the laptop throttles and other sessions
  were running). Peak memory is the maximum resident set size of the
  process.
- Compared the outputs of `dev` and of the branch with `identical()`:
  `location_slice()`, `location_series()` and
  `location_slice_from_region_series()` with coordinates and cell numbers,
  `nn_interpol`, `buffer`, `directions` 4, 8 and 16, `time_bp` and
  `time_ce`, cropped series, exact ties between time steps and dates out of
  range; `time_bp_to_index()` on sorted, reversed, unsorted and duplicated
  time steps; `df_from_region_series()`; the land and ice masks (values,
  names, time, levels, colour table, datatype) and `delta_downscale()`.
- A second agent then checked the branch independently, without being told
  the author's conclusions: it compared `dev` and the tip on its own inputs
  (69 extraction cases, 20,000 random time-step lookups, synthetic edge
  values for the masks and the limits) and ran the test-catches-bug check
  for each test.
- Benchmark scripts and results stay in the session scratch folder; the
  numbers are below and in each commit message.

### Numbers

Laptop (laptopX1), 5 December 2026, `dev` `a6d21e8` against the prototype
of each fix; medians of 3 runs, with the range in brackets.

| Workload | `dev` | branch | Speed-up |
|---|---|---|---|
| `df_from_region_series()`, world `Beyer2020`, 2 variables, 72 steps (4.1 M rows) | 123 s [121–123] | 13.6 s [13.5–13.6] | 9.1x |
| `df_from_region_series()`, Europe `Beyer2020`, 3 variables | 12.5 s [12.5–14.5] | 3.6 s [3.6–3.9] | 3.4x |
| `time_bp_to_index()`, 200,000 dates, 800 steps | 1.15 s [1.15–1.17] | 0.05 s [0.04–0.05] | 25x |
| `location_series()`, 100 locations, `Krapp2021` `bio01` | 8.2 s [8.2–8.3], 1.5 GB | 4.3 s [4.3–4.4], 0.56 GB | 1.9x |
| `location_series()`, 200 locations, `Beyer2020`, 3 variables | 1.65 s [1.63–1.66] | 1.28 s [1.27–1.95] | 1.3x |
| `location_slice()`, 2000 locations, `Beyer2020`, 3 variables | 3.25 s [3.05–3.67] | 2.76 s [2.74–2.81] | 1.2x |
| `location_slice()`, 2000 locations, `Krapp2021`, 2 variables | 21.6 s [21.5–23.3] | 21.2 s [21.1–21.8] | none (see findings) |
| `get_land_mask()`, `Beyer2020`, all steps (under load) | 5.1 s [4.4–5.3] | 3.2 s [3.2–3.2] | 1.6x |
| `get_ice_mask()`, `Beyer2020`, all steps (under load) | 5.1 s [5.0–5.2] | 3.1 s [2.8–3.2] | 1.6x |
| ice mask step alone, `Krapp2021`, 800 steps (single runs) | 66 s | 25 s | 2.7x |
| `delta_downscale()` with `range_limits`, 4 layers of 8 M cells | 5.1 s [5.1–5.1], 2.2 GB | 4.0 s [4.0–4.0], 1.5 GB | 1.3x |

The full `get_land_mask()` and `get_ice_mask()` on `Krapp2021` were not
timed with the final code: that benchmark was stopped when the laptop ran
low on memory (`dev`'s `get_land_mask("Krapp2021")` peaked at 7.6 GB).
A first version of the masks with `terra::ifel()` gained nothing on
`Krapp2021` (70 s → 69 s), as `ifel()` with a compound condition makes five
passes; `classify()` makes one. The follow-up commits (`3a758a71` onwards)
change no hot path and were not timed.

## Changes in behaviour to check before merging

### Decided by Andrea

- `df_from_region_series()`: rows are now numbered from 1. They were the
  cell numbers of each slice, made unique by `rbind()` (e.g. `"51"`,
  `"511"`), which collide with real cell numbers and cannot be relied on.
  Values and columns are unchanged.
- `location_slice()`, `location_series()` (through `time_bp_to_index()`):
  `NA` dates now stop at once with "dates (time_bp or time_ce) should not
  contain NA values". Before, they failed with "missing value where
  TRUE/FALSE needed", or with "invalid subscript type 'list'" when another
  date was out of range or the dataset had one time step.
- `location_slice()`, `location_series()`,
  `location_slice_from_region_series()`: non-numeric coordinate columns now
  stop with "coordinates must be numeric" also with `buffer = TRUE`, where
  `dev` coerced them to numbers.
- The same functions with `nn_interpol = TRUE` or `buffer = TRUE`:
  locations outside the raster (or with `NA` coordinates, or cell numbers
  out of range) now stay `NA`; on `dev` they took the value of cell 1,
  which is `NA` on the global datasets but not on cropped or custom ones.

### From the PR review (CodeRabbit)

- `location_slice()`, `location_series()`,
  `location_slice_from_region_series()` on projected custom datasets:
  coordinates named as longitude/latitude (with values in range) are
  projected to the CRS of the dataset, as `terra::extract()` did on `dev`,
  now with pastclim's warning ("transforming longitude/latitude coordinates
  to the CRS of the raster") instead of terra's. With `nn_interpol` or
  `buffer`, `dev` used the raw coordinates for the neighbours and gave wrong
  values (the neighbours of cell 0); they are now right, and the warning
  also appears with `buffer = TRUE`.

### On odd inputs (found by the independent check, not changed back)

- `time_bp_to_index()` with dates of `Inf` or `-Inf`: `dev` gave the first
  time step whatever its value, the branch gives the nearest end of the
  series.
- `time_bp_to_index()` with no dates returns `logical(0)` instead of
  `list()`, so a 0-row `x` gives an empty data.frame rather than "invalid
  subscript type 'list'".
- `delta_downscale()` accepts `range_limits = c(NA, NA)` given as a logical
  vector (`dev` stopped); the numeric `c(NA_real_, NA_real_)` that `range()`
  returns behaves as on `dev` (no change).
- `location_slice_from_region_series()` on a custom dataset without a CRS,
  with coordinates named as longitude/latitude (values in range): `dev`
  stopped with "missing value where TRUE/FALSE needed" (from
  `terra::is.lonlat()` on an unknown CRS) without `buffer`; the branch uses
  the coordinates as they are (since `1e6dbcf9`).

## Fixes by area

### Point extraction (`location_slice()`, `location_series()`, `location_slice_from_region_series()`)

- [ ] `1e6dbcf9` · `location_slice_from_region_series()`, new internal
  `extract_cell_layer()` — `terra::extract(layer = )` read one row of values
  per location, so `location_series()` read `n * t * t` values for `n`
  locations over `t` time steps; each cell is now read once, for the layers
  needed only, in chunks of at most 2^24 values *[`location_series()` 1.9x
  faster and a third of the memory over `Krapp2021`]*
- [ ] `25d0ac7a` · `extract_cell_layer()` docs — the chunk size can exceed
  `max_values` when there are more unique cells than that *[documentation]*
- [ ] `decf4f63` · `location_slice_from_region_series()` — since `1e6dbcf9`,
  character coordinates were coerced to numbers in all cases (on `dev`, only
  with `buffer = TRUE`); now an error in all cases *[behaviour change]*
- [ ] `c3824b2b` · `location_slice_from_region_series()` — with
  `nn_interpol` or `buffer`, locations outside the raster took the value of
  cell 1 (bug also on `dev`); they now stay `NA` *[wrong values on cropped
  or custom datasets]*
- [ ] `fbb7ea09` · `time_bp_to_index()` — the closest time step of each date
  was found by computing the distance to every time step in an R loop; now
  a binary search (`findInterval()`) with the same tie-breaking, and a clear
  error for `NA` dates *[25x on 200,000 dates; behaviour change for `NA`]*
- [ ] `1222bfec` · `location_slice_from_region_series()`, new internal
  `project_lonlat_coords()` — since `1e6dbcf9`, longitude/latitude
  locations in projected custom datasets were not projected to the CRS of
  the dataset (as `terra::extract()` did) and became `NA`; now projected,
  with a warning, before the cells are computed, which also fixes
  `nn_interpol` and `buffer` for them (wrong on `dev`) *[regression found
  by CodeRabbit; wrong values on `dev` with `nn_interpol`/`buffer`]*
- [ ] `bbbaeb90` · `project_lonlat_coords()` docs — it checks the ranges on
  complete coordinates only, unlike `terra::extract()` *[documentation]*
- [ ] `19f6ab4e` · test of `1222bfec` — also checks a location whose own
  cell has data, read without `nn_interpol` *[test]*

### Region series to data frames

- [ ] `52af5694` · `df_from_region_series()` — `rbind()` inside the loop over
  time steps copied the growing data.frame at every step (quadratic); the
  slices are now bound once, and rows are numbered from 1 *[9.1x on a
  world-wide `Beyer2020` series; behaviour change for row names]*

### Masks

- [ ] `d89f6434` · `get_land_mask()` — three replacements over all time steps
  (each a comparison plus a masked write) replaced by one
  `terra::classify()` *[1.6x on `Beyer2020`]*
- [ ] `52ecc43a` · `get_ice_mask()` — two replacements replaced by one
  `terra::classify()`, keeping missing cells as `NaN` *[2.7x for the mask
  step on `Krapp2021`]*

### Downscaling

- [ ] `a4333981` · `delta_downscale()` — two replacements for
  `range_limits` replaced by `terra::clamp()` *[1.3x, and 0.7 GB less
  memory, on 4 layers of 8 M cells]*
- [ ] `3a758a71` · `delta_downscale()` — `terra::clamp()` stopped on limits
  the old code accepted (an `NA` limit, a single value, reversed limits);
  `NA` limits are now mapped to `-Inf`/`Inf` and reversed limits to the
  upper one, as before *[regression from `a4333981`]*
- [ ] `39cb9c61` · test of `3a758a71` — used a logical `c(NA, NA)`, on which
  `dev` stops; now the numeric `NA`s that `range()` returns *[test only]*

## Findings not fixed

### Extraction over many time steps

- `location_slice()` with dates spread over many time steps of a long series
  is slow, before and after this review: 21 s for 2000 locations over
  `Krapp2021` (2 variables, about 730 distinct time steps). Reading every
  needed layer for every distinct cell reads far more than the 2000 values
  needed (the NetCDF chunks are one row of one time step), while reading
  layer by layer costs about 7 ms per `terra::extract()` call (the file is
  opened at each call) plus 3 ms per layer subset, i.e. about 7 s per
  variable. A hybrid that reads layer by layer when there are few cells per
  layer could roughly halve this case; it was not tried (later tried on the
  local branch `speedreview2`: layer by layer is about 2x slower; see
  `handover.md`). CodeRabbit raised
  the same point on PR #102 (10,000 cells over 800 layers read 8 million
  values to return 10,000). It is not a regression with current terra:
  since terra 1.9-50, `terra::extract(layer = )` on points reads the whole
  block of locations by distinct layers (up to 2^26 values), one row per
  location rather than per distinct cell; only terra 1.8-93 to 1.9-34 read
  layer by layer.

### terra versions

- On terra 1.8-93 to 1.9-0 (pastclim requires `terra (>= 1.8-93)`), a
  projected custom dataset with coordinate columns named as
  longitude/latitude but holding projected values makes
  `project_lonlat_coords()` stop with "Expecting a single string value"
  (`terra::vect()` leaves the CRS `NULL` when the values are out of range).
  `dev` failed in the same way through `terra::extract()`. Inferred from
  terra's source, not run on those versions. Requiring `terra (>= 1.9-1)`,
  or a `tryCatch()` around `terra::vect()`, would avoid it. Resolved in
  PR #104: pastclim requires `terra (>= 1.9-1)` (Andrea, 2026-12-06).

### Region series of categorical variables

- `region_series()` for `biome` sets the levels and the colour table layer by
  layer (`levels<-`, `coltab<-` in terra): 2.4 s of the 3.3 s for the 800
  layers of `Krapp2021`. Only terra internals could avoid this; left as is.

### Masks and downscaling

- `downscale_ice_mask()`: replacing its two replacements with
  `terra::classify()` gave identical output but no gain (the Gaussian
  `focal()` dominates), so it was dropped.
- With `dev`, `get_land_mask()` and `get_ice_mask()` on `Krapp2021` warn
  "SetColorTable() not supported for multi-sample TIFF files" (GDAL) when
  the intermediate rasters are written to disk; these warnings were not
  seen with the branch, but this was not checked systematically.

### Outside the speed scope

- `location_series()` rejects integer cell numbers
  (`inherits(x, "numeric")`), while `location_slice_from_region_series()`
  accepts them since the October review (F2). Accepting them would mean
  testing `is.numeric(x)`.
