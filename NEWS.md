# pastclim (development version)

# pastclim 2.3.0

## Action needed after updating

* Restart R after updating pastclim, so that the new dataset list is loaded.
* Virtual CHELSA datasets (`*_vsi`): the VRT files built by pastclim 2.2.0
  point to urls that CHELSA no longer serves. The new VRTs have new names, so
  `download_dataset()` builds them again, and `clean_data_path()` removes the
  old ones.
* `Krapp2021`: download the `biome` file again with
  `download_dataset("Krapp2021", "biome")`, and remove the old one with
  `clean_data_path()`. Its sea cells were not declared missing, so
  `nn_interpol` and `buffer` gave `NA` for many coastal locations, and
  `distance_from_sea()` stopped with an error.

## New features

* New `make_custom_nc()`: extract a regional subset of any pastclim dataset,
  virtual CHELSA datasets included, into a single local NetCDF file, with
  optional resampling. It chooses how to fetch the data from the memory
  available, and recovers variable by variable from failures.
* Coarser virtual CHELSA 2.1 datasets (`1m`, `2m`, `4m` and `8m`, e.g.
  `CHELSA_2.1_8m_vsi` and `CHELSA_2.1_GFDL-ESM4_ssp126_8m_vsi`), read from the
  overviews of CHELSA's Cloud-Optimized GeoTIFFs: much faster and smaller
  regional and global extractions.
* `n_cores` argument to read virtual datasets in parallel in
  `make_custom_nc()`, `region_series()`, `location_series()`,
  `location_slice()` and `location_slice_from_region_series()`.
* `region_series()` accepts `sf` and `sfc` polygons as `crop`.
* `delta_compute()` and `delta_downscale()` have a `method` argument:
  `"nn"` (the default, see below) or `"gstat"` (the interpolation of 2.2.0).
* `get_ice_mask()` accepts `time_ce`, like `get_land_mask()`.
* `get_land_mask()` works for `Barreto2023`, WorldClim and PaleoClim with any
  downloaded variable, not only `bio01` (#78).
* New sea level reconstruction: Clark et al. (2025).
* `Barreto2023`: standard errors of the bioclimatic variables.
* Every exported function now has examples in its help page.

## Speed

* `location_slice()` and `location_series()` read each cell once, and only
  for the time steps needed. With locations spread over the globe and dates
  spread over the series they are much faster: 100 locations over `Krapp2021`
  take about 6 s rather than 39 minutes, and 2000 locations over
  `Barreto2023` about 6 s rather than 145 s, with half the memory.
  `nn_interpol` and `biome` are faster too.
* `delta_compute()` and `delta_downscale()` fill missing cells with a k-d
  tree (`FNN`) rather than `gstat`: 5 s rather than over an hour for 640,000
  cells at 5 arc-minutes. All the cells tied with the `nmax`-th nearest are
  now used, so values differ slightly from 2.2.0 where `gstat` picked one of
  them.
* Virtual CHELSA datasets are read from CHELSA's tiled Cloud-Optimized
  GeoTIFFs, with GDAL set to avoid needless requests.
* `region_series()` and `region_slice()` with `dataset = "custom"` open the
  file once, and only the requested variables (e.g. 23 s rather than 277 s
  for one of 24 variables over 3001 time steps), and crop before masking.
* Faster `df_from_region_series()` (9x for the 72 time steps of
  `Beyer2020`), `bioclim_vars()`, `koeppen_geiger()`, `distance_from_sea()`,
  `make_land_mask()`, `get_land_mask()`, `get_ice_mask()` and
  `delta_downscale()` with `range_limits`.

## Downloads and servers

* CHELSA 2.1 files (present, future and virtual datasets) are read from
  CHELSA's current server. This also fixes the 10x scaling of future `npp`,
  and gives monthly temperatures in degrees Celsius.
* Failed downloads and reads of remote files name the server. When the server
  does not respond or answers with an error of its own (e.g. HTTP 503), the
  error says to try again later, quoting WorldClim's own notice of an
  outage; a missing file (e.g. HTTP 404) gives its url. Reads of a virtual
  dataset whose remote files cannot be reached say how to rebuild its VRTs.
* Error pages of a server are no longer saved as data and reported as
  successful downloads (`download_etopo()`, and CHELSA and PaleoClim in
  `download_dataset()`; #116).
* `download_worldclim_future()` downloads one file at a time, so WorldClim's
  server does not time out, and names the VRTs of monthly variables correctly
  (#93).
* New urls for `Barreto2023` and `HYDE_3.3_baseline` (Zenodo), with fixed
  metadata for the monthly and `bio*_sd` variables of `Barreto2023`.
* `update_dataset_list()` installs and uses a newer dataset list correctly.

## Bug fixes

* `location_slice()`, `location_series()` and
  `location_slice_from_region_series()`:
  - locations outside the raster, or with `NA` coordinates, no longer get the
    value of the first cell with `nn_interpol` or `buffer`;
  - `buffer = TRUE` includes the focal cell with its neighbours, and ties in
    the modal `biome` are broken at random;
  - `nn_interpol` and `buffer` work for longitude/latitude locations in
    projected custom datasets;
  - valid locations are no longer interpolated when other columns of `x`
    hold `NA`s;
  - vectors of cell numbers (also integers) work;
  - non-numeric coordinates and `NA` dates stop with a clear error.
* `CHELSA_trace21k_1.0`: the missing time step at -1300 BP of the minimum and
  maximum temperatures.
* `bathy_to_spatraster()`: cell centres are no longer shifted by half a cell.
* `koeppen_geiger()` with a single cell of data, and `broad` and
  `class_names` for region series.
* `delta_downscale()` without a high resolution land mask, and filling gaps
  in every time step rather than only the first.
* `sample_region_series()` with a single time step.
* `clean_data_path()` keeps the WorldClim and PaleoClim cache directories
  (#93).
* `download_worldclim_present()` checks the downloaded zip archives
  correctly.
* `get_time_bp_steps()` and `get_resolution()` use the updated dataset list.
* Other small fixes to input checks and error messages.

## Dependencies

* pastclim now needs `terra` 1.9-1 or later: with earlier versions,
  `location_slice()` and `location_series()` extract categorical variables
  (e.g. `biome`) wrongly.
* New: `FNN`, `parallel`, and `curl` 6.0.0 or later. `httr` is no longer
  used.
* Live url tests are skipped on CRAN (#77).

# pastclim 2.2.0
* Add functions to perform delta downscale of climate data.
* Fix CHELSA paths to match new URLs.

# pastclim 2.1.0
* Add all CHELSA present and future datasets (including the use of virtual rasters to avoid downloading all data)
* Add paleoclim at multiple resolutions
* Add CHELSA-TraCE21k (including the use of virtual rasters to avoid downloading all data)
* Re-implement the import for WorldClim datasets to avoid repackaging the data (it should lead to faster downloads, but it will force a re-download if the dataset was already present).
* Add functions for Koeppen Geiger's classification from monthly means.

# pastclim 2.0.0
* Allow time to be defined as CE besides BP. NOTE that this adds a parameter
  to a number of functions. If those functions were used without explicitly
  naming parameters, old code might give an error as the order of parameters
  has now changed).
* Add Barreto et al 2023 (based on PALEO-PGEM, covering the last 5 M years)
* Add all the WorldClim data (present, and future projections with multiple models
  and emission scenarios).
* Add the HYDE 3.3 database providing information on agriculture and population sizes
  for the last 10k years.
* Change the units of Krapp et al 2021 to match those of other datasets. Also, fix
  data duplication of some variables which has now also been fixed on the OSF repository
  for that dataset.
* Improve `get_ice_mask()`, `get_land_mask()`, and `distance_from_sea()` to work
  on series rather than just on slices.
* Speed up `region_*()` functions when subsetting the extent/cropping.

# pastclim 1.2.4
* Updates on how time is handled to stay in sync with changes in `terra`.

# pastclim 1.2.3
* Added *lai* to *Krapp2021* (the variable is now also present in the original OSF
  repository for that dataset).
* Change column names in `data.frame` returned by `location_series()` to match
  `location_slice()`
* Allow for interpolation of nearest neighbours in `location_series()`, and allow
  for a buffer on estimates returned by the `location_*()` functions.

# pastclim 1.2.2
* Update of *Krapp2021* files to make them compatible with how `terra` now handles
  time. Users will have to re-download datasets. Old files can be removed with
  `clean_data_path()`

# pastclim 1.2.1
* Small updates for CRAN submission.

# pastclim 1.2.0

* Provide additional information about variables and their units, and create
  pretty labels for plots.
  
* Names of locations are now stored automatically in the outputs.

* Update how time is handled to work with `terra` 1.6-41 (which now imports
  units from netcdf files).

# pastclim 1.1.0

* Expand functionality to handle time series for regions; rename functions  to
  extract data for regions and locations to make them consistent. Old code will
  still work, but will raise a warning that the functions are deprecated.

* Remove the need for `pastclimData`, we now put any data in the user dir returned
  by `R>=4.0.0`. This removes the need of re-downloading the data when upgrading `R`.

* Add monthly variables to *Beyer2020* and *Krapp2021*.

# pastclim 1.0.1

* Fix bug when information was extracted for just one location.

# pastclim 1.0.0

* Initial public release
