# Speed review of pastclim, December 2026

A review of the whole package for speed, after the performance pass of
PR #97. Each fix is one commit on the local branch `speedreview`, made from
`dev` at `a6d21e8` ("Update dev_notes for PR #101 / issue #77"), and pushed
as PR #102. Follow-up fixes of the findings not fixed are on the branch
`speedreview2` (last section).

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
- **Findings not fixed:** 6, none blocking; 3 of them since fixed, and
  one checked, on `speedreview2` (last section); the Krapp2021 biome file
  since fixed too (PR #107, 2026-12-07).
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
  local branch `speedreview2`: layer by layer is about 2x slower). CodeRabbit raised
  the same point on PR #102 (10,000 cells over 800 layers read 8 million
  values to return 10,000). It is not a regression with current terra:
  since terra 1.9-50, `terra::extract(layer = )` on points reads the whole
  block of locations by distinct layers (up to 2^26 values), one row per
  location rather than per distinct cell; only terra 1.8-93 to 1.9-34 read
  layer by layer.
  **Fixed on `speedreview2`** (`c18df76e`, `787376ba`, `af21058f`,
  `395803df`): the time went to a second pass for the neighbours of
  `nn_interpol`, to `levels()` of the whole `biome` series, and to calls
  spanning hundreds of layers. 19.2 s → 10.6 s with the final code (see
  the last section).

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
  On `speedreview2`, `af21058f` removes the 2.8 s that
  `location_slice_from_region_series()` spent in `levels()` of the whole
  series (the getter, also per layer); passing a ready RGBA table to
  `coltab<-` would save 0.45 s more and was dropped.

### Masks and downscaling

- `downscale_ice_mask()`: replacing its two replacements with
  `terra::classify()` gave identical output but no gain (the Gaussian
  `focal()` dominates), so it was dropped.
- With `dev`, `get_land_mask()` and `get_ice_mask()` on `Krapp2021` warn
  "SetColorTable() not supported for multi-sample TIFF files" (GDAL) when
  the intermediate rasters are written to disk; these warnings were not
  seen with the branch, but this was not checked systematically.
  Checked on `speedreview2` (6 December 2026, `terraOptions(todisk =
  TRUE)`, `Beyer2020` and 21 steps of `Krapp2021`): `dev` before PR #102
  (`a6d21e8`) gives 6 warnings per `get_land_mask()` call and 4 per
  `get_ice_mask()` call, the branch none.

### Outside the speed scope

- `location_series()` rejects integer cell numbers
  (`inherits(x, "numeric")`), while `location_slice_from_region_series()`
  accepts them since the October review (F2). Accepting them would mean
  testing `is.numeric(x)`. **Fixed on `speedreview2`** (`221732fa`).

## Follow-up: branch `speedreview2`

The findings not fixed in the first round were worked on after PR #102 was
opened, on the branch `speedreview2`, which started from the pre-squash
tip of PR #102 (`3e5875a`). After PR #102 was squash-merged, `dev` was
merged into the branch (`aa85e3d`), without rewriting its history; that
is why the commits below are older than `dev`. `dev` was merged again
(`594fc4c`) after PR #103 (`make_custom_nc()`).

### Summary

- **Branch:** `speedreview2`, base `dev` `3d96d53` (merged in `aa85e3d`
  and `594fc4c`), last code commit `01df14a`.
- **Commits:** 23, plus two merges of `dev`, these notes, and the version
  bump to `2.2.0.9017` as the last commit:
  - 4 bug fixes;
  - 8 speed fixes, 5 of which (`395803d`, `de10533`, `bd873bd`,
    `8272bfe`, `650a392`) came from checking the others;
  - 1 test;
  - 7 documentation commits and 2 lint fixes;
  - 1 `.claude/CLAUDE.md` with notes for Claude sessions (`73e727e`).
- **Findings not fixed:** 18: one needs a decision, four are already on
  `dev` (three bugs, and the speed of `make_custom_nc()`), and thirteen
  are minor points that affect only how layers are grouped into calls, or
  inputs that `region_series()` never builds. None is blocking.
- **Headline numbers** (laptop, indicative; medians of 3 runs; `dev` →
  tip):
  - `location_slice()` of 100 locations spread over the globe, at random
    time steps of `Krapp2021` (`bio01`, `biome`): 2313 s (one run; it read
    131 GB from the 165 MB file) → 6.4 s; `location_series()` of the same
    locations 184 s → 11.1 s;
  - `location_slice()` of 2000 locations at random time steps of
    `Krapp2021`: 19.2 s → 10.6 s, and 612 MB → 325 MB;
  - `location_slice()` of 2000 locations at random time steps of
    `Barreto2023` (`bio01`, `bio12`): 145 s → 5.8 s; its series are no
    slower than on `dev` (20 locations over the 5001 steps: 2.78 s →
    2.63 s).
- **Behaviour changes:**
  - `location_series()` now accepts integer cell numbers.
  - An invalid `directions` now gives an error whenever `nn_interpol` or
    `buffer` is used (decision needed, see below).
  - All other outputs are identical to `dev`.

### Verification

| Check | Result |
|---|---|
| Full test suite, `650a392` (`devtools::test()`, `NOT_CRAN=true`, terra 1.9-60, R 4.6.2) | 1637 expectations, 0 failures, 2 skipped (both also skipped on `dev`: existing config file; `PASTCLIM_TEST` full download) |
| `lintr::lint_package()` (lintr 3.4.0) | 5 lints, the same 5 as on `dev` (`object_usage_linter` in `download_chelsa*.R`) |
| `devtools::run_examples(run_donttest = TRUE)` | all run |
| `tools:::.check_Rd_xrefs()` | clean |
| Vignettes (`rmarkdown::render()`, `650a392` installed) | all 5 render without errors |
| Outputs `dev` vs `aa85e3d` vs `bd873bd` (`identical()`) | identical in the 14 benchmark workloads (`Barreto2023`, `Krapp2021`, `Beyer2020`; `nn_interpol`, `buffer`, `biome`, locations over the globe and over a region) |
| Each test fails before its fix | yes, with the exceptions below |
| Independent check of the first five commits (`221732f`..`af21058`) | no change for realistic input apart from the intended ones, in 395 scenarios; it found the problems fixed in `786b346`, `2d3c905`, `467a7be` and `f97f76e` |
| Independent check of `786b346`..`de10533` | all correct: `extract_cell_layer()` identical to `terra::values()` for 4.49 M pairs (every window size from 1 to 1024, 5 kinds of raster); `layer_chunk_size()` identical to a brute force in 6200 cases; 100 user-call scenarios identical to `af21058` (apart from the intended matrix error); each test fails before its fix as its commit message says; minor points only |
| Independent check of the merge `aa85e3d` and of `bd873bd` | merge correct (both sides kept, nothing lost); values correct (21,756 from `Barreto2023`, 33 user calls identical to `dev`); found the problems fixed in `d931212`, `3c36e0f` and `8272bfe` |
| Independent check of `3c36e0f`..`8272bfe` | all correct: 2,880 values identical to `terra::values()` (apart from a known terra bug), 35 user calls identical to `bd873bd`; minor points only |
| Independent check of the merge `594fc4c` and of `650a392` (with `b42360c` and `01df14a`) | merge correct (only `NEWS.md` conflicted; both sides kept, nothing lost); `netcdf_time_chunk()` matches `ncdump -hs` on 14 files and parses 28 `terra::sds()` variables (paths with spaces, `C:`, quotes); 262 user-call outputs identical to `594fc4c`; `extract_cell_layer()` identical to `terra::values()` in 78 checks; found the wrong claim on `make_custom_nc()` (corrected in `b42360c`); minor points only |
| Custom dataset made by `make_custom_nc()` from `Barreto2023` (`bio01`, `bio12`, Europe), `594fc4c` vs `650a392` | `location_series()` of 20 locations over the 5001 steps and `location_slice()` of 200 locations identical; same times (the file has chunks of one time step, so both versions read windows) |

Exceptions to "each test fails before the fix":

- The speed commits `c18df76e`, `787376ba`, `af21058f`, `395803df`,
  `de105336`, `bd873bde`, `8272bfef` and `650a392a` do not change
  outputs. Their
  tests (cost model, windows, NetCDF chunks) guard the new code paths:
  they fail before only because the helpers did not exist, or pass by
  design. The new expectations of `8272bfef` and `650a392a` on
  `netcdf_time_chunk()` do fail before them.
- `89276075`, `f97f76ee`, `2b279511`, `bd9fc59b`, `d20e3620`,
  `3c36e0fc` and `b42360c5` change documentation only, and `03b728d3`
  and `01df14a5` style only;
  `467a7bee` adds a test of existing behaviour.

### How it was done

- **The cost of `terra::extract()` on `Krapp2021`.** The file has NetCDF
  chunks of one whole layer, at deflate level 9. Reading 2000 cells with
  1 to 741 layers per call showed:
  - a call costs about 6 ms (the file is opened, and each layer read is
    decompressed, once per call), and a value read about 0.2 µs;
  - reading layer by layer was twice as slow (7.6 s) as reading all the
    layers at once (3.5 s), so the hybrid proposed in the first round
    would not have helped by itself;
  - the time went to the second pass for the neighbours of `nn_interpol`,
    which decompressed every layer again, and to `levels()` of the whole
    `biome` series.
- **The 37 GB reads.** The first independent check found calls that read
  more than 37 GB from the 165 MB `Krapp2021` file. These calls had
  locations spread over the globe, at scattered time steps. They were
  traced to GDAL's NetCDF reading:
  - terra reads each cell in all the layers of a call with one
    `RasterIO`, and GDAL reads the cell in every layer from the first to
    the last of the call. Layers `c(1, 256)` cost as much as `1:256`
    (2.2 s for 100 cells), and every chunk of the span is decompressed.
  - When the cells span the whole width of the raster and the span is
    longer than about 350 layers, each chunk is decompressed again for
    every cell. For 100 cells, `1:330` took 3.3 s, `1:400` 87 s and
    `1:800` 171 s.
  - Changing `terra::gdalCache()` does not move this threshold. With
    cells over a narrower band of longitudes (`-10` to `120`), even 800
    layers took 3.9 s: the reason is not known.

  `dev` hits this too, because it reads all the needed layers in one
  call: 100 locations took 171 s. `395803df` reads windows of at most 128
  consecutive layers, and costs them by their span.
- **`Barreto2023`.** Its files have 5001 layers (5 million years in steps
  of 1000 years), in NetCDF chunks of 715 time steps × 22 × 52 cells
  (deflate 9). The windows of 128 layers split these chunks, so each chunk
  was decompressed about 6 times: 20 locations over the whole series took
  9.5 s, against 2.4 s on `dev`. Layouts of the calls were probed on
  `bio01` (extraction only; medians of 3; values identical):

  | Layout | 20 cells × 5001 steps | 100 global cells, random steps | 2000 cells, random steps |
  |---|---|---|---|
  | one call (`dev`) | 2.40 s | 1.94 s | 64.75 s |
  | windows of ≤ 128 layers (`395803d`) | 9.52 s | 3.87 s | 9.52 s |
  | one call, cells sorted by block | 1.61 s | 1.93 s | 2.10 s |
  | windows of 715 layers, aligned to the chunks | 2.12 s | 1.24 s | 1.93 s |
  | windows of 1430 layers | 2.06 s | 1.44 s | 1.87 s |
  | one call per layer | — | 9.16 s | 171 s |

  `bd873bde` reads files whose chunks hold several time steps with one
  window per chunk of the file. The chunk size comes from `ncdf4` (the
  file's metadata, 0.01 s). Files chunked by single time steps
  (`Krapp2021`, `Beyer2020`, `Example`) keep the windows of `395803df`.
  Rasters with no NetCDF source (the virtual CHELSA datasets, GeoTIFFs,
  layers in memory) go back to `dev`'s single call; NetCDF data whose
  chunks are not known (several files, a remote file) keeps the windows
  (`8272bfef`). Custom datasets, which `region_series()` opens with
  `terra::sds()` since PR #103, are read by the chunks of their file
  (`650a392a`). `make_custom_nc()` writes chunks of one time step (its
  time dimension is unlimited), but other tools do not:
  `terra::writeCDF()`, as used in the vignettes on custom datasets, puts
  the whole series of a variable in one chunk, and a 320-location
  `location_slice()` of a 2000-step file written by it now makes 2
  `terra::extract()` calls instead of 32.
  Opening a `Barreto2023` variable takes 40–60 s in `terra::rast()`,
  which loops over the years since 1970 for each layer's date (terra
  1.9-60; fixed by rspatial/terra#2249, open). This cost is the same for
  every version of pastclim. The `Barreto2023` numbers below were
  therefore taken with terra 1.9-60 patched for this loop only; its
  reading code is that of CRAN terra 1.9-60. With CRAN terra, add about
  45 s per variable to every version.
- **Benchmarks** as in the first round:
  - each version installed in its own library, one process per run, on
    one core, in a balanced order (A B C C B A B C A);
  - `identical()` outputs for every workload;
  - user cycles (`perf stat`) where the wall clock was too noisy.
- **Independent checks.** A second agent checked the first five commits
  against their parents on 395 scenarios (`Example`, `Beyer2020`,
  `Krapp2021`, from file and cropped in memory, and other inputs). It
  found:
  - a numeric matrix accepted as cell numbers (fixed in `786b346a`);
  - a hang of `extract_cell_layer()` with `NA` layers, which exported
    functions cannot reach (`2d3c9058`);
  - a test gap (`467a7bee`);
  - a wrong NEWS item (`f97f76ee`);
  - the behaviour change on `directions`;
  - the 37 GB reads.

  A second check covered the merge of `dev` and `bd873bde` (33 user
  calls identical at `dev`, `aa85e3d` and `bd873bde`; 21,756 values read
  from `Barreto2023`, identical to the parent and to `terra::extract()`
  layer by layer; CHELSA-TraCE21k identical to `dev`). It found:
  - random time chunks for contiguous NetCDF-4 variables (fixed in
    `d9312127`);
  - a broken link in the documentation (`3c36e0fc`);
  - NetCDF data that was not a single `.nc` file sent to `dev`'s single
    call (`8272bfef`);
  - the minor points listed at the end.

  A third check covered `3c36e0fc` to `8272bfef` (2,880 values read from
  36 rasters, identical to `terra::values()` except for the known terra
  bug; 35 user calls identical to `bd873bde`, including a custom dataset
  in a `.nc4` file). It found only minor points, listed at the end.

  A fourth check covered `786b346a` to `de105336`, which the first had
  not seen: `extract_cell_layer()` against `terra::values()` for every
  window size, `layer_chunk_size()` against a brute force, and 100
  user-call scenarios against `af21058f`. It found no problem, only the
  minor points listed at the end.

### Numbers

Laptop (laptopX1), 6 December 2026: indicative timings only. Medians of 3
runs, with the range in brackets.

#### `dev` against the branch

`dev` `9018ce8`, the branch before the `Barreto2023` fix (`aa85e3d`) and
the tip of the code (`bd873bd`), each installed in its own library and run
in its own process on one core (`taskset -c 2`), 3 times in the order
A B C C B A B C A. The runs were taken between 14:01 and 15:38, with a load
of about 1 (this job). R 4.6.2, GDAL 3.8.4. `Barreto2023` was read with
terra 1.9-60 patched for its slow `rast()` (see above), the other datasets
with CRAN terra 1.9-60. Memory is the peak resident set size, given where
it differs.

- Outputs are `identical()` for the three versions in every workload.
- The later commits (`d9312127` to `8272bfef`) change only rasters that
  are not single local NetCDF files, or that have contiguous variables:
  the built-in datasets take the same paths, so these numbers hold for
  the tip.
- `dev` was run only once for the two workloads over the globe: its
  `location_slice()` took 39 minutes.
- The tip is about 50 ms slower than `aa85e3d` on `Beyer2020`. This is
  `ncdf4::nc_open()` reading the metadata of its 22-variable file, 18 ms
  per variable (6 ms for `Krapp2021`), which no user would notice.

| Workload | `dev` `9018ce8` | before the fix `aa85e3d` | tip `bd873bd` | `dev` → tip |
|---|---|---|---|---|
| `location_slice()`, 100 locations over the globe at random time steps, `Barreto2023` `bio01`, `nn_interpol = FALSE` | 2.40 s [2.38–2.42] | 4.13 s [4.13–4.15] | 1.58 s [1.57–1.61] | 1.5x |
| `location_series()`, 20 locations, `Barreto2023` `bio01` (5001 steps) | 2.78 s [2.78–2.80] | 10.05 s [9.99–10.16] | 2.63 s [2.63–2.65] | 1.1x |
| same, `nn_interpol = TRUE` | 3.83 s [3.81–3.98] | 11.48 s [11.45–11.49] | 3.50 s [3.48–3.50] | 1.1x |
| `location_slice()`, 2000 locations at random time steps, `Barreto2023`, `bio01` + `bio12` | 145 s [144–146] | 21.23 s [21.20–21.33] | 5.81 s [5.80–5.81] | 25x |
| `location_slice()`, 100 locations over the globe at random time steps, `Krapp2021`, `bio01` + `biome` | 2313 s (1 run) | 6.44 s [6.41–6.70] | 6.42 s [6.42–6.74] | 360x |
| `location_series()`, 100 locations over the globe, `Krapp2021` `bio01` | 184 s (1 run) | 11.09 s [10.96–12.02] | 11.07 s [11.07–11.09] | 17x |
| `location_slice()`, 2000 locations at random time steps, `Krapp2021`, `bio01` + `biome` | 19.16 s [19.08–19.19], 612 MB | 10.59 s [10.56–10.60], 326 MB | 10.57 s [10.57–10.60], 325 MB | 1.8x |
| same, land locations only | 13.76 s [13.70–14.92], 325 MB | 8.22 s [8.14–8.26], 306 MB | 8.21 s [8.21–8.61], 305 MB | 1.7x |
| same as the first, `buffer = TRUE`, `bio01` | 4.69 s [4.68–4.70], 660 MB | 4.10 s [4.09–4.10], 313 MB | 4.11 s [4.11–4.13], 301 MB | 1.1x |
| `location_series()`, 100 locations, `Krapp2021` `bio01` | 4.06 s [4.02–4.07], 560 MB | 4.14 s [4.12–4.14], 333 MB | 4.14 s [4.14–4.17], 329 MB | 1.0x |
| same, `nn_interpol = TRUE` | 7.33 s [7.31–7.38], 567 MB | 4.86 s [4.85–4.87], 401 MB | 4.95 s [4.88–6.22], 401 MB | 1.5x |
| `location_slice()`, 2000 locations at random time steps, `Beyer2020`, 3 variables | 2.31 s [2.30–2.33] | 1.58 s [1.58–1.59] | 1.64 s [1.63–1.65] | 1.4x |
| `location_series()`, 200 locations, `Beyer2020`, 3 variables | 1.21 s [1.21–1.21] | 1.04 s [1.04–1.04] | 1.09 s [1.09–1.09] | 1.1x |
| same, `nn_interpol = TRUE` | 1.64 s [1.64–1.65] | 1.49 s [1.49–1.50] | 1.53 s [1.53–1.54] | 1.1x |

#### First four speed commits

Base `221732f` (the first round plus the integer-cells fix), against each
commit.

| Workload | base | `c18df76` chunks | `787376b` one pass | `af21058` biome levels |
|---|---|---|---|---|
| `location_slice()`, 2000 locations, `Krapp2021`, `bio01` + `biome` | 19.0 s [17.8–19.3], 613 MB | 17.9 s [17.7–18.8], 325 MB | 12.4 s [12.4–12.8], 302 MB | 11.7 s [11.4–13.7] (one pass: 14.7 s in that run) |
| same, land locations only | 13.4 s [13.3–13.4], 337 MB | 13.5 s [13.5–13.5], 306 MB | 10.3 s [10.3–10.4], 290 MB | — |
| same, `buffer = TRUE`, `bio01` | 4.57 s [4.57–4.59], 658 MB | 4.05 s [4.04–4.05], 291 MB | 4.04 s [4.03–4.04], 291 MB | — |
| `location_slice()`, 2000 locations, `Beyer2020`, 3 variables | 2.31 s [2.31–2.33] | 2.25 s [2.25–2.25] | 1.80 s [1.79–1.81] | 1.64 s [1.64–1.65] (one pass: 1.90 s) |
| `location_series()`, 100 locations, `Krapp2021`, `bio01` | 3.99 s [3.96–4.00] | 4.01 s [3.96–4.02] | 3.95 s [3.94–4.00] | — |
| same, `nn_interpol = TRUE` | 7.75 s [7.22–9.67], 38.7 G cycles | 8.98 s [7.38–9.81], 39.0 G cycles | 5.23 s [4.85–6.66] | — |
| `location_series()`, 200 locations, `Beyer2020`, 3 variables | 1.21 s [1.21–1.21] | 1.22 s [1.21–1.23] | 1.21 s [1.21–1.21] | 1.05 s [1.04–1.06] (one pass: 1.22 s) |
| same, `nn_interpol = TRUE` | 2.29 s [1.82–2.29] | 1.71 s [1.71–1.85] | 1.69 s [1.64–2.23] | — |

#### Window sizes

The window size chosen by the cost model was within noise of the fastest
fixed size (prototype, one run per size):

| Workload | chosen | fastest fixed sizes |
|---|---|---|
| 100 global locations, `Krapp2021` | 4 | 1 to 4 (1.8 s; 128: 7.7 s) |
| 2000 locations, `Beyer2020` | 32 | 16 to 64 (1.66 s; 1: 3.2 s) |
| 2000 locations, `Krapp2021` | 64 | 16 to 128 (10.9–11.1 s) |
| `location_series()`, 100 locations, `nn_interpol` | 128 | 64 to 1024 |

Reading 900 cells over all 800 layers took 2.93 s in one call, 2.98 s in
windows of 128 layers and 2.93 s in windows of 256 layers. The cap at 128
layers keeps 2.7 times below the threshold at which reads slow down.

#### Tried and dropped

- **A ready RGBA table for `coltab<-`.** Passing `coltab<-` a ready table
  of red, green, blue and alpha values in `region_series()` for `biome`
  (terra converts the colour names for every layer) saves about 0.45 s of
  the 4.6 s of `region_series(bio_variables = "biome", dataset =
  "Krapp2021")`. That is under 5% of a `location_slice()`, and it would
  need `grDevices::col2rgb()` (not imported) or parsing the colours by
  hand.
- **Windows of up to 256 layers.** They saved 50 ms in
  `location_series()`, and come closer to the threshold.
- **Sorting the cells by block** within a call (`Barreto2023`): it made a
  single call as fast as windows aligned to the chunks, but did not help
  the aligned windows (table above).

### Changes in behaviour to check before merging

#### Decision needed

- **`directions` is checked whenever `nn_interpol` or `buffer` is used**
  (`787376ba`). The neighbours of every location are now read up front, so
  an invalid `directions` (6, `"foo"`, a 2 by 2 matrix) gives terra's error
  even when no location needs its neighbours; before, the error came only
  when one did.

  **Decision needed:** keep the error (recommended: a typo no longer goes
  unnoticed until a location falls in the sea; then add a NEWS item), or
  check `directions` only when a location needs its neighbours?

#### Other changes

- **`location_series()` accepts integer cell numbers** (`221732fa`), as
  `location_slice_from_region_series()` already did; a numeric matrix is
  still rejected (`786b346a`).

### Fixes

#### Bug fixes

- [ ] `221732fa` · `location_series()` — rejected integer cell numbers
  (`inherits(x, "numeric")`); now `is.numeric(x)` *[bug]*
- [ ] `786b346a` · `location_series()` — after `221732fa`, a numeric
  matrix (e.g. of coordinates) was read as cell numbers (all `NA`); it
  gives the error again *[regression of `221732fa`]*
- [ ] `2d3c9058` · `extract_cell_layer()`, `layer_chunk_size()` — hung
  when every valid cell had an `NA` layer (not reachable from exported
  functions); the test now also reads in windows of two layers
  *[robustness]*
- [ ] `d9312127` · `netcdf_time_chunk()` — after `bd873bde`, contiguous
  NetCDF-4 variables gave a random time chunk (ncdf4 1.24 leaves their
  chunk sizes unset), which changed how layers were grouped into calls,
  never the values; only chunked variables count now *[regression of
  `bd873bde`, layout only]*

#### Speed

- [ ] `c18df76e` · `extract_cell_layer()`, new internal
  `layer_chunk_size()` — all the needed layers were read in one call, i.e.
  every needed cell in every needed layer; the layers are now read in
  chunks whose size minimises calls plus values read (one call costing as
  much as 2^15 values) *[half the memory of `location_slice()` over
  `Krapp2021`]*
- [ ] `787376ba` · `location_slice_from_region_series()` — with
  `nn_interpol`, the neighbours of the locations without data were read in
  a second pass over all the layers; the neighbours of all the locations
  are now read with the locations themselves (with `buffer` they already
  were; the commit message says otherwise) *[1.4x for `location_slice()`,
  1.5x for `location_series(nn_interpol = TRUE)` over `Krapp2021`]*
- [ ] `af21058f` · `location_slice_from_region_series()` — `levels()` of the
  whole `biome` series (1.4 s for 800 layers) was called twice, for the
  first layer's table only; now read from the first layer *[about 3 s less
  for `Krapp2021`; 14% for `Beyer2020`]*
- [ ] `395803df` · `extract_cell_layer()`, `layer_chunk_size()` — chunks
  of needed layers could span hundreds of layers, all decompressed, and
  GDAL decompressed every layer again for every cell when the cells
  spanned the globe; now aligned windows of at most 128 consecutive
  layers, costed by calls, span and values *[100 global locations over `Krapp2021`: 2313 s → 6.4 s]*
- [ ] `de105336` · `extract_cell_layer()`, `layer_chunk_size()` — skip the
  block bookkeeping when one block holds the whole layer (`Krapp2021`)
  *[0.19 s of `location_series()` with `nn_interpol`]*
- [ ] `bd873bde` · `extract_cell_layer()`, new internal
  `netcdf_time_chunk()` — the windows of `395803df` split the 715-step
  NetCDF chunks of `Barreto2023`, decompressing each about 6 times; files
  chunked by several time steps are now read by chunk, and sources that
  are not NetCDF files by `dev`'s single call *[2000 locations over `Barreto2023`: 21.2 s → 5.8 s (145 s on `dev`);
  20-location series 10.1 s → 2.6 s]*
- [ ] `650a392a` · `netcdf_time_chunk()` — since PR #103,
  `region_series()` opens custom datasets with `terra::sds()`, whose
  variables have the source `NETCDF:"<file>":<var>`; their chunks were
  not read, so a custom dataset chunked over many time steps got windows
  of 128 layers, each chunk decompressed many times; the file path is now
  taken out of the name (the commit message wrongly says that
  `make_custom_nc()` writes such files: corrected in `b42360c5`)
  *[custom datasets chunked over several time steps, e.g. written by
  `terra::writeCDF()`: 32 calls → 2 for 320 locations over 2000 steps]*
- [ ] `8272bfef` · `netcdf_time_chunk()`, `extract_cell_layer()` — after
  `bd873bde`, NetCDF data that was not a single local `.nc` file (a `.nc4`
  file, layers from several files, a file plus layers in memory) was read
  in `dev`'s single call, which can take 39 minutes instead of 6 s; it is
  now read in windows of consecutive layers, as at `aa85e3d` *[custom
  datasets only; the built-in ones are single `.nc` files]*

#### Tests and documentation

- [ ] `467a7bee` · tests — the mapping of neighbours to locations after a
  location outside the raster was not tested *[test]*
- [ ] `89276075` · NEWS — `nn_interpol` is the default of
  `location_slice()` only *[documentation]*
- [ ] `f97f76ee` · NEWS — reading neighbours in one pass helps
  `nn_interpol` only, not `buffer` *[documentation]*
- [ ] `2b279511` · `location_series()` documentation — an unclosed
  parenthesis *[documentation]*
- [ ] `bd9fc59b` · `netcdf_time_chunk()` documentation — which dimension
  is taken as time, and that a wrong time chunk changes only the grouping
  of layers into calls *[documentation]*
- [ ] `d20e3620` · NEWS — the gains of `location_slice()` measured on
  whole calls (the first item had quoted extraction alone) *[documentation]*
- [ ] `3c36e0fc` · `netcdf_time_chunk()` documentation — `bd9fc59b` wrote
  a link to a topic that does not exist (`[ncdf4]`), which R CMD check
  reports as a warning *[documentation]*
- [ ] `03b728d3` · `netcdf_time_chunk()` — a line flagged by lintr in
  `d9312127` *[style]*
- [ ] `b42360c5` · `netcdf_time_chunk()` documentation — `650a392a` said
  that `make_custom_nc()` writes files chunked over many time steps; it
  writes chunks of one time step *[documentation]*
- [ ] `01df14a5` · `netcdf_time_chunk()` documentation — a line flagged
  by lintr in `b42360c5` *[style]*

### Findings not fixed

#### Resolved after the review

- **Sea cells of the `Krapp2021` biome file are -2147483648, not `NA`.**
  The file has no `NAflag` for them. `terra::values()` and
  `terra::extract(raw = TRUE)` return the number, and
  `terra::extract()` without `raw` returns `NA`, because the number is
  not a category.
  - With `nn_interpol` or `buffer`, sea neighbours count in the most common
    biome. When they win, the result is `NA`, although land neighbours
    exist.
  - 110 of 400 locations around Europe came out `NA` for `biome`, against
    77 for `bio01`. The verification agent found 3364 of 4000 coastal
    locations, against 367.
  - This is the same on `dev`: the outputs are identical.
  - **Resolved (2026-12-07):** Andrea chose to fix the file. The new
    `Krapp2021_biome_v2.3.0.nc` declares `missing_value = -2147483648`
    (data unchanged), published as version 2.3.0 of the Zenodo record
    (record 24906555), and pastclim uses it since PR #107 (`a51b798`).
    With it, 400 European locations with `nn_interpol` give 66 biome `NA`
    instead of 104, and `distance_from_sea("Krapp2021")` no longer stops.

#### Already on `dev`

- **`make_custom_nc()` is slow for `Barreto2023`.** Writing `bio01` and
  `bio12` cropped to Europe (`ext = c(-10, 40, 35, 65)`, 5001 time
  steps) took 910 s (laptop, one run, patched terra; not profiled). It
  comes with PR #103, not with this branch.

- **The custom example file has a biome table with other column names.**
  `location_slice(..., bio_variables = c("BIO1", "biome"), dataset =
  "custom")` fails with "replacement has 0 rows": the table of
  `example_climate_v1.3.0.nc` has columns `ID` and `biome_-20000`, not
  `id` and `category`.
- **terra cannot extract by cell number from a series mixing layers on
  file and in memory.** `terra::extract()` stops with "length of
  'dimnames' [2] not equal to array extent" whenever a call spans both
  kinds of layer (terra 1.9-50 and 1.9-60). It affects every version of
  pastclim; no terra issue was found.

- **`location_slice()` and `location_slice_from_region_series()` take a
  numeric matrix as cell numbers.** They test `is.numeric(x)` without
  checking for dimensions: a two-column matrix of coordinates gives a
  cryptic terra error ("unable to find an inherited method for function
  'xyFromCell'"), and a one-column matrix is read as cell numbers.
  `location_series()` now rejects both (`786b346a`).

#### Minor, from the independent checks

- **The test of the chunked layout checks the values, not the layout.**
  The independent check showed that a version ignoring the bands, and one
  putting every layer in a single window, both pass it. Testing the
  layout would mean counting `terra::extract()` calls; the benchmarks
  cover it instead.
- **`ncdf4::nc_open()` runs once per variable and call.** A
  `location_slice()` of 5 variables opened files 8 times, against 3 at
  `aa85e3d`. Each open reads the metadata of every variable in the file:
  18 ms for the 22 variables of `Beyer2020`'s annual file, 6 ms for
  `Krapp2021`. It could be cached per file, but this is about 50 ms per
  call.
- **Small time chunks above 1** (e.g. 12 for a monthly series chunked by
  year) give one call per chunk: `max_span` and the cost model do not
  apply to them. No pastclim dataset is chunked like this; a custom file
  of 72 steps in chunks of 4 now takes 36 calls instead of 2 (not timed).
- **A layer index beyond `nlyr()`** gives `NA` rather than an error when
  the time chunk is above 1 (internal only: the user functions never pass
  one).
- **A NetCDF file combined with layers in memory or a GeoTIFF** can hit
  the terra bug above at `8272bfef` where `bd873bde` did not, when a
  window of consecutive layers spans the two sources. It needs a
  non-default `max_values` (or more than 2^24 values), and
  `region_series()` never builds such a raster.
- **GDAL's `NETCDF:` prefix**: terra 1.9-60's `sources()` returns the
  plain path for `terra::rast('NETCDF:"<file>":<var>')`, and the prefixed
  name only for a variable of a `terra::sds()` (read since `650a392a`).
  A NetCDF file without a recognised extension, opened with
  `terra::rast()`, still takes the single call, and so does a custom file
  with several variables and another extension, which GDAL opens with its
  HDF5 driver (source `HDF5:"<file>"://<var>`), as before `650a392a`.
  Harmless.
- **The `@details` of `netcdf_time_chunk()` say that the name of the
  variable is not known.** For a variable of a `terra::sds()` it is in
  the source, but the function still takes the chunk shared by all the
  variables of the file: if `bio01` is chunked by 3 time steps and
  `bio12` by 1, `bio01` gets 1, so windows of consecutive layers. The
  values read are the same.
- **ncdf4 prints "Error in R_nc4_open"** for a file with a NetCDF
  extension that it cannot open; the error is caught, and the layers are
  read in windows.
- **The documentation of `extract_cell_layer()`** can be read as putting
  a NetCDF file plus layers in memory in the single call; such a raster
  takes the windows.
- **`terra::toMemory()` rasters keep the file's block size** in
  `terra::fileBlocksize()`, so the cost model charges blocks for them
  (only rasters computed in memory have 0 x 0 blocks).
- **`terra::window()` of a tiled file** gets block ids aligned with the
  window, not with the file (e.g. 12 blocks counted where the file has
  18). `region_series()` returns crops in memory, so this cannot be
  reached through it.
- **`max_values` in `extract_cell_layer()`** is documented as exempting
  windows with a single needed layer; the code exempts windows of size 1.
- **Pixel-interleaved multi-band GeoTIFFs** (one block holds every band)
  might decompress the same blocks again in each window: not checked; no
  pastclim dataset is stored like this.
