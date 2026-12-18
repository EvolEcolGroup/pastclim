# Changelog

## pastclim (development version)

- every exported function now has examples in its help page
- CHELSA 2.1 files (present, future and virtual `*_vsi` datasets) are
  now read from `zhc-c.s3.cloud.switch.ch`, where CHELSA moved its
  `chelsa02` bucket; the old host refuses every request (HTTP 403); the
  VRTs of virtual CHELSA 2.1 datasets are now named `_v1.2.0`, so those
  built by development versions (`_v1.1.0`) are rebuilt by
  [`download_dataset()`](https://evolecolgroup.github.io/pastclim/dev/reference/download_dataset.md)
  and removed by
  [`clean_data_path()`](https://evolecolgroup.github.io/pastclim/dev/reference/clean_data_path.md)
  (restart R first)
- failed downloads and reads of remote files
  ([`download_dataset()`](https://evolecolgroup.github.io/pastclim/dev/reference/download_dataset.md),
  [`download_etopo()`](https://evolecolgroup.github.io/pastclim/dev/reference/download_etopo.md),
  [`update_dataset_list()`](https://evolecolgroup.github.io/pastclim/dev/reference/update_dataset_list.md),
  virtual datasets) now name the server, and say to try again later if
  it does not respond or answers with an error of its own (e.g. HTTP
  503); a missing file (e.g. HTTP 404) gives its url instead
- now needs `curl` 6.0.0 or later, and no longer needs `httr`
- [`download_etopo()`](https://evolecolgroup.github.io/pastclim/dev/reference/download_etopo.md)
  and
  [`download_dataset()`](https://evolecolgroup.github.io/pastclim/dev/reference/download_dataset.md)
  (CHELSA, PaleoClim): fix error pages of the server (e.g. HTTP 503)
  saved as the data and reported as successful downloads; the bad file
  is now removed, with a warning or an error that gives the HTTP status
  ([\#116](https://github.com/EvolEcolGroup/pastclim/issues/116))
- [`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md)
  and
  [`region_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_slice.md)
  with `dataset = "custom"` open only the requested variables of the
  file, rather than all of them (one of the 24 variables of a file with
  3001 time steps: 23 s rather than 277 s with terra 1.9-50, 0.3 s
  rather than 4 s with terra 1.9-65)
- [`delta_compute()`](https://evolecolgroup.github.io/pastclim/dev/reference/delta_compute.md)
  and
  [`delta_downscale()`](https://evolecolgroup.github.io/pastclim/dev/reference/delta_downscale.md)
  interpolate missing cells much faster, with a k-d tree (`FNN`) instead
  of `gstat` (5 s rather than over an hour for 640,000 cells at 5
  arc-minutes); all cells tied with the `nmax`-th nearest are now used,
  so values differ slightly where gstat picked one of them; the new
  `method = "gstat"` gives the old interpolation
- [`download_dataset()`](https://evolecolgroup.github.io/pastclim/dev/reference/download_dataset.md):
  when a server cannot be reached (e.g. WorldClim’s), stop with an error
  that says the server may be down and to try again later, with
  WorldClim’s own notice of the outage
- fix virtual CHELSA datasets (`*_vsi`) built with pastclim 2.2.0, whose
  VRT files point to urls that no longer exist: the VRTs now have new
  names (`v1.1.0`): restart R, then
  [`download_dataset()`](https://evolecolgroup.github.io/pastclim/dev/reference/download_dataset.md)
  rebuilds them and
  [`clean_data_path()`](https://evolecolgroup.github.io/pastclim/dev/reference/clean_data_path.md)
  removes the old ones
- reads of a virtual dataset whose remote files cannot be reached now
  stop with an error that says how to rebuild its VRT files
- add coarser virtual CHELSA 2.1 resolutions (`1m`, `2m`, `4m`, and
  `8m`, e.g. `CHELSA_2.1_8m_vsi` and
  `CHELSA_2.1_GFDL-ESM4_ssp126_8m_vsi`) reading precomputed
  Cloud-Optimized GeoTIFF overviews directly from `chelsa02` for much
  faster and smaller regional/global extractions
- speed up remote virtual (`.vrt` / `*_vsi`) CHELSA reads by temporarily
  configuring GDAL (`GDAL_DISABLE_READDIR_ON_OPEN=EMPTY_DIR`,
  `VSI_CACHE=TRUE`, `GDAL_HTTP_MERGE_CONSECUTIVE_RANGES=YES`) to
  eliminate wasted sidecar HTTP 404 probes, and add `n_cores` parallel
  fetching to
  [`make_custom_nc()`](https://evolecolgroup.github.io/pastclim/dev/reference/make_custom_nc.md),
  [`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md),
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md),
  [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md),
  and
  [`location_slice_from_region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice_from_region_series.md)
- [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)
  and
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)
  are much faster for locations spread around the globe with `Krapp2021`
  (100 locations at different time steps: about 6 s rather than 39
  minutes)
- [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)
  is much faster for `Barreto2023` with dates spread over many time
  steps (2000 locations: about 6 s rather than 145 s)
- [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)
  and
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)
  with `biome` are faster for long series (about 3 s less for
  `Krapp2021`)
- [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)
  and
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)
  with `nn_interpol` (the default of
  [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)
  only) read the neighbours together with the locations, up to 1.5x
  faster over `Krapp2021`
- [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)
  uses about half the memory with dates spread over many time steps
  (2000 locations over `Krapp2021`), and is slightly faster
- fix
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)
  with integer cell numbers
- fix the `biome` file of `Krapp2021` (now `Krapp2021_biome_v2.3.0.nc`),
  whose sea cells were not declared missing: `nn_interpol` and `buffer`
  gave `NA` for many coastal locations, and
  [`distance_from_sea()`](https://evolecolgroup.github.io/pastclim/dev/reference/distance_from_sea.md)
  stopped with an error; restart R, then download it again with
  `download_dataset("Krapp2021", "biome")`, and remove the old file with
  [`clean_data_path()`](https://evolecolgroup.github.io/pastclim/dev/reference/clean_data_path.md)
- new
  [`make_custom_nc()`](https://evolecolgroup.github.io/pastclim/dev/reference/make_custom_nc.md)
  extracts a regional subset of any `pastclim` dataset (including
  virtual CHELSA `*_vsi` datasets) into a single local custom netcdf-4
  file with per-variable recovery, automatic memory-aware fetch
  strategy, and optional resampling
- [`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md)
  now opens `dataset = "custom"` netcdf files once via
  [`terra::sds()`](https://rspatial.github.io/terra/reference/sds.html),
  combines `crop` and `mask` into a single pass, and accepts `sf`/`sfc`
  crop polygons
- [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md),
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)
  and
  [`location_slice_from_region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice_from_region_series.md):
  fix `nn_interpol` and `buffer` for longitude/latitude locations in
  projected custom datasets
- [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md),
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)
  and
  [`location_slice_from_region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice_from_region_series.md):
  fix locations outside the raster (or with `NA` coordinates) getting
  the value of the first cell with `nn_interpol` or `buffer`, which gave
  wrong values for cropped or custom datasets
- [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)
  and
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)
  stop with an error for non-numeric coordinates, also with
  `buffer = TRUE` (where they were coerced to numbers)
- speed up
  [`delta_downscale()`](https://evolecolgroup.github.io/pastclim/dev/reference/delta_downscale.md)
  with `range_limits`
- speed up
  [`get_land_mask()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_land_mask.md)
  and
  [`get_ice_mask()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_ice_mask.md)
  for `Example`, `Beyer2020` and `Krapp2021`
- [`df_from_region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/df_from_region_series.md)
  is much faster for long series (9x for the 72 time steps of
  `Beyer2020`); its rows are now numbered from 1, rather than named
  after mangled cell numbers
- [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)
  and
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)
  find the closest time step of many dates much faster, and stop with a
  clear error for `NA` dates
- [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)
  and
  [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)
  read each cell once, and only for the time steps needed
  ([`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)
  up to 2x faster, with a third of the memory)
- skip live URL validity tests on CRAN and run them only in the
  `test-coverage` CI workflow (via `PASTCLIM_CHECK_URLS=true`) to avoid
  server rate limits across parallel CI jobs
  ([\#77](https://github.com/EvolEcolGroup/pastclim/issues/77))
- [`get_land_mask()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_land_mask.md):
  for `Barreto2023`, `WorldClim`, and `paleoclim`, derive the land mask
  from any already-downloaded variable (preferring `bio01`, then
  non-ratio climate variables) instead of requiring `bio01`, and give
  clearer errors and documentation when no suitable variable has been
  downloaded
  ([\#78](https://github.com/EvolEcolGroup/pastclim/issues/78))
- [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md),
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md),
  and
  [`location_slice_from_region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice_from_region_series.md):
  `buffer = TRUE` now includes the focal cell together with its
  neighbours (and documentation clarifies how `buffer` vs `nn_interpol`
  work); ties in modal `biome` are now broken at random
- fix half-cell extent shift in
  [`bathy_to_spatraster()`](https://evolecolgroup.github.io/pastclim/dev/reference/bathy_to_spatraster.md)
  so raster cell centres match `bathy` coordinates
- remove dead
  [`disagg()`](https://rspatial.github.io/terra/reference/disaggregate.html)
  branch in
  [`delta_downscale()`](https://evolecolgroup.github.io/pastclim/dev/reference/delta_downscale.md)
- migrate CHELSA 2.1 present and future URLs to the 512x512 tiled
  Cloud-Optimized GeoTIFFs on `chelsa02` (faster `/vsicurl/` crops and
  extractions, and fixes 10x future `npp` scaling; monthly temperatures
  converted from Kelvin to degrees Celsius via VRT offset)
- speed up
  [`bioclim_vars()`](https://evolecolgroup.github.io/pastclim/dev/reference/bioclim_vars-methods.md),
  [`koeppen_geiger()`](https://evolecolgroup.github.io/pastclim/dev/reference/koeppen_geiger-methods.md),
  [`location_slice_from_region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice_from_region_series.md)
  (`nn_interpol`/`buffer`),
  [`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md)
  (crop before mask),
  [`distance_from_sea()`](https://evolecolgroup.github.io/pastclim/dev/reference/distance_from_sea.md),
  [`make_land_mask()`](https://evolecolgroup.github.io/pastclim/dev/reference/make_land_mask.md),
  and virtual CHELSA VRT setup
- pastclim now requires terra \>= 1.9-1: with earlier versions,
  extracting categorical variables (e.g. `biome`) with `layer` in
  [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)
  and
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)
  returns incorrect results, and coordinates named as longitude/latitude
  but holding projected values stop with an error on projected custom
  datasets
- [`download_worldclim_future()`](https://evolecolgroup.github.io/pastclim/dev/reference/download_worldclim_future.md):
  download files sequentially at all resolutions (including `10m`) so
  `geodata.ucdavis.edu` does not time out concurrent requests, and fix
  VRT file naming for monthly variables
  ([\#93](https://github.com/EvolEcolGroup/pastclim/issues/93))
- [`download_worldclim_present()`](https://evolecolgroup.github.io/pastclim/dev/reference/download_worldclim_present.md):
  fix the check for missing files in downloaded zip archives
- [`clean_data_path()`](https://evolecolgroup.github.io/pastclim/dev/reference/clean_data_path.md):
  keep `worldclim_2.1` and `paleoclim_1.0` cache directories instead of
  flagging them as obsolete
  ([\#93](https://github.com/EvolEcolGroup/pastclim/issues/93))
- fix download paths for `HYDE_3.3_baseline` by pointing them to a
  Zenodo mirror
- fix Zenodo URLs and shifted metadata columns for `Barreto2023` monthly
  and `bio*_sd` variables
- improve the speed of
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md).
- fix for missing time step in CHELSA-TraCE21k (-1300 BP is missing for
  min and max temperature
- fix path for Barreto2023 dataset (Figshare does not allow any longer
  to download with a simple curl, so we have moved the data to Zenodo)
- add SE for bio variables for Barreto et al 2023
- Add Clark2025 as a possible sea level dataset.
- `httr` is now imported rather than suggested: it is used to check the
  urls of the virtual (`_vsi`) CHELSA datasets, which stopped with an
  error asking to install `httr` when it was missing.
- Fix
  [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)
  interpolating valid locations when other columns of `x` contained NAs.
- Fix
  [`location_slice_from_region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice_from_region_series.md)
  with a vector of cell numbers.
- Fix
  [`sample_region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/sample_region_series.md)
  for region series with a single time step.
- Fix
  [`koeppen_geiger()`](https://evolecolgroup.github.io/pastclim/dev/reference/koeppen_geiger-methods.md)
  failing when only one cell (or a block with a single land cell) had
  data, and pass `broad` and `class_names` through for region series.
- Fix
  [`delta_downscale()`](https://evolecolgroup.github.io/pastclim/dev/reference/delta_downscale.md)
  without a high resolution landmask, and interpolate gaps in all time
  steps rather than only the first.
- Fix
  [`update_dataset_list()`](https://evolecolgroup.github.io/pastclim/dev/reference/update_dataset_list.md),
  which failed to install and use a newer dataset list.
- Stop with a clear error when PaleoClim downloads fail.
- [`get_ice_mask()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_ice_mask.md)
  now accepts `time_ce` as an alternative to `time_bp`, matching
  [`get_land_mask()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_land_mask.md).
- [`get_time_bp_steps()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_time_bp_steps.md)
  and
  [`get_resolution()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_resolution.md)
  now use the current (possibly updated) dataset list.
- Other minor fixes to input checks and error messages.

## pastclim 2.2.0

CRAN release: 2025-02-23

- Add functions to perform delta downscale of climate data.
- Fix CHELSA paths to match new URLs.

## pastclim 2.1.0

CRAN release: 2024-06-19

- Add all CHELSA present and future datasets (including the use of
  virtual rasters to avoid downloading all data)
- Add paleoclim at multiple resolutions
- Add CHELSA-TraCE21k (including the use of virtual rasters to avoid
  downloading all data)
- Re-implement the import for WorldClim datasets to avoid repackaging
  the data (it should lead to faster downloads, but it will force a
  re-download if the dataset was already present).
- Add functions for Koeppen Geiger’s classification from monthly means.

## pastclim 2.0.0

CRAN release: 2023-11-02

- Allow time to be defined as CE besides BP. NOTE that this adds a
  parameter to a number of functions. If those functions were used
  without explicitly naming parameters, old code might give an error as
  the order of parameters has now changed).
- Add Barreto et al 2023 (based on PALEO-PGEM, covering the last 5 M
  years)
- Add all the WorldClim data (present, and future projections with
  multiple models and emission scenarios).
- Add the HYDE 3.3 database providing information on agriculture and
  population sizes for the last 10k years.
- Change the units of Krapp et al 2021 to match those of other datasets.
  Also, fix data duplication of some variables which has now also been
  fixed on the OSF repository for that dataset.
- Improve
  [`get_ice_mask()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_ice_mask.md),
  [`get_land_mask()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_land_mask.md),
  and
  [`distance_from_sea()`](https://evolecolgroup.github.io/pastclim/dev/reference/distance_from_sea.md)
  to work on series rather than just on slices.
- Speed up `region_*()` functions when subsetting the extent/cropping.

## pastclim 1.2.4

CRAN release: 2023-04-25

- Updates on how time is handled to stay in sync with changes in
  `terra`.

## pastclim 1.2.3

CRAN release: 2023-01-06

- Added *lai* to *Krapp2021* (the variable is now also present in the
  original OSF repository for that dataset).
- Change column names in `data.frame` returned by
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)
  to match
  [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)
- Allow for interpolation of nearest neighbours in
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md),
  and allow for a buffer on estimates returned by the `location_*()`
  functions.

## pastclim 1.2.2

- Update of *Krapp2021* files to make them compatible with how `terra`
  now handles time. Users will have to re-download datasets. Old files
  can be removed with
  [`clean_data_path()`](https://evolecolgroup.github.io/pastclim/dev/reference/clean_data_path.md)

## pastclim 1.2.1

- Small updates for CRAN submission.

## pastclim 1.2.0

- Provide additional information about variables and their units, and
  create pretty labels for plots.

- Names of locations are now stored automatically in the outputs.

- Update how time is handled to work with `terra` 1.6-41 (which now
  imports units from netcdf files).

## pastclim 1.1.0

- Expand functionality to handle time series for regions; rename
  functions to extract data for regions and locations to make them
  consistent. Old code will still work, but will raise a warning that
  the functions are deprecated.

- Remove the need for `pastclimData`, we now put any data in the user
  dir returned by `R>=4.0.0`. This removes the need of re-downloading
  the data when upgrading `R`.

- Add monthly variables to *Beyer2020* and *Krapp2021*.

## pastclim 1.0.1

- Fix bug when information was extracted for just one location.

## pastclim 1.0.0

- Initial public release
