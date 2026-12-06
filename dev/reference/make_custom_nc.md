# Build a custom local netcdf file for a region

Extract a regional subset (and optional time subset or coarser
resampling) from a `pastclim` dataset and save all requested variables
into a single compressed netcdf-4 file that can be read directly via
`dataset = "custom"` in
[`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md),
[`region_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_slice.md),
[`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md),
and
[`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md).
This is especially useful for large virtual (`*_vsi`) datasets such as
CHELSA 2.1 and CHELSA-TraCE21k so that remote tiles are downloaded only
once and then queried rapidly from local disk.

## Usage

``` r
make_custom_nc(
  bio_variables,
  dataset,
  path_to_nc,
  time_bp = NULL,
  time_ce = NULL,
  ext = NULL,
  crop = NULL,
  target_res = NULL,
  overwrite = FALSE,
  keep_temp = FALSE,
  temp_dir = NULL,
  max_mem_gb = 4,
  strategy = NULL,
  compression = 5,
  verbose = TRUE,
  n_cores = 1L
)
```

## Arguments

- bio_variables:

  character vector of variable names to extract (use
  [`get_vars_for_dataset()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_vars_for_dataset.md)
  to list available variables).

- dataset:

  string defining the source dataset (a list of possible values can be
  obtained with
  [`list_available_datasets()`](https://evolecolgroup.github.io/pastclim/dev/reference/list_available_datasets.md)).
  Cannot be `"custom"`. For virtual (`*_vsi`) datasets, any missing
  `.vrt` files in
  [`get_data_path()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_data_path.md)
  are created automatically via
  [`download_dataset()`](https://evolecolgroup.github.io/pastclim/dev/reference/download_dataset.md);
  non-virtual datasets must already be downloaded.

- path_to_nc:

  path to the output netcdf file (`.nc`) to be created. Parent
  directories are created if they do not exist.

- time_bp:

  time slices in years before present (negative values represent time
  before present, positive values time in the future). Can be a numeric
  vector of times present in the dataset, a list with `min` and `max`
  elements setting the range of values, or `NULL` (default) to include
  all available time steps. See
  [`get_time_bp_steps()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_time_bp_steps.md).

- time_ce:

  time slices in years CE (see `time_bp` for options). Only one of
  `time_bp` or `time_ce` should be provided. See
  [`get_time_ce_steps()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_time_bp_steps.md).

- ext:

  an optional extent, coded as a numeric vector of length 4
  (`c(xmin, xmax, ymin, ymax)`) or a
  [terra::SpatExtent](https://rspatial.github.io/terra/reference/SpatExtent-class.html)
  object. If `NULL`, the full extent (or the extent of `crop`, if
  provided) is used.

- crop:

  an optional polygon used to crop and mask the reconstructions. Can be
  a
  [terra::SpatVector](https://rspatial.github.io/terra/reference/SpatVector-class.html),
  [`sf::sf`](https://r-spatial.github.io/sf/reference/sf.html),
  [`sf::sfc`](https://r-spatial.github.io/sf/reference/sfc.html), or
  [`sf::sfg`](https://r-spatial.github.io/sf/reference/st.html) object.

- target_res:

  optional positive numeric value (length 1 for square cells, or length
  2 for `c(xres, yres)`), in degrees, to resample the extracted rasters
  to a coarser resolution before writing. Continuous variables are
  resampled with bilinear interpolation; categorical `biome` is
  resampled with nearest neighbour. If `target_res` is finer than or
  equal to the native resolution, resampling is skipped with a warning.

- overwrite:

  logical; if `FALSE` (default), an existing `path_to_nc` is preserved:
  variables already present in `path_to_nc` are skipped, and any missing
  requested variables are fetched and merged alongside the existing ones
  (after verifying matching dimensions). Already-downloaded per-variable
  temporary files in `temp_dir` are also reused so interrupted runs can
  resume. If `TRUE`, any existing `path_to_nc` and matching temporary
  files are removed and rebuilt from scratch.

- keep_temp:

  logical; if `FALSE` (default), per-variable temporary netcdf files are
  deleted once `path_to_nc` has been successfully written (and
  `temp_dir` is removed if empty). If `TRUE`, temporary files are kept
  on disk.

- temp_dir:

  optional directory for per-variable temporary `.nc` files. If `NULL`
  (default), a sibling directory named `<path_to_nc_without_ext>_temp`
  is used so partial downloads persist across R sessions if a run is
  interrupted.

- max_mem_gb:

  positive numeric memory budget in gigabytes used when
  `strategy = NULL` to decide whether to fetch all variables in a single
  [`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md)
  call or one variable at a time (default `4`).

- strategy:

  optional character string overriding the automatic fetch strategy:
  `NULL` (default, automatic), `"single"` (fetch all missing variables
  in one
  [`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md)
  call), or `"per_variable"` (fetch one variable at a time).

- compression:

  integer between `0` (no compression) and `9` (maximum deflate
  compression) for the output netcdf-4 file (default `5`).

- verbose:

  logical; if `TRUE` (default), print progress messages.

- n_cores:

  positive integer giving the number of parallel worker processes used
  when fetching from virtual (`.vrt`) datasets such as CHELSA `*_vsi`
  (default `1`, sequential). With the `"single"` fetch strategy, when
  multiple variables are requested with fewer time steps than `n_cores`
  (e.g. CHELSA 2.1 present or future), variables are fetched
  concurrently; otherwise time steps within each variable are cropped in
  parallel (with `"per_variable"`, one variable at a time, to limit peak
  memory). Ignored for non-VRT datasets.

## Value

Invisibly, a list of metadata describing the created file: `path_to_nc`,
`dataset`, `bio_variables`, `time_bp`, `ext`, `target_res`,
`fetch_strategy`, `est_size_gb`, `temp_dir`, and `created`.

## Details

### Resuming interrupted runs

Each requested variable is written to its own temporary netcdf file in
`temp_dir` immediately after extraction (using atomic writes via a
`.tmp.nc` file so partial writes are never mistaken for completed
variables). If a long download is interrupted, re-running the same
`make_custom_nc()` call with `overwrite = FALSE` skips variables whose
temporary files already exist and resumes with the remaining ones.

### Fetch strategy

When `strategy = NULL`, the function estimates the uncompressed
in-memory footprint of the extraction as
`n_vars * n_timesteps * n_cells * 4` bytes (32-bit floats, ignoring any
polygon mask so the estimate errs on the safe side). If the estimate
does not exceed `0.5 * max_mem_gb`, all missing variables are retrieved
in a single
[`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md)
call (`"single"`); otherwise variables are fetched one at a time
(`"per_variable"`) to limit peak memory usage. With `n_cores > 1`,
variables are fetched concurrently only with `"single"`, whose memory
budget allows all of them at once.

### File structure and metadata

Once all per-variable temporary files are available, they are merged in
a single pass via `ncdf4` so that all variables share common
`longitude`, `latitude`, and `time` dimensions without holding all
variables in memory simultaneously. Variable long names and units are
copied from `pastclim`'s dataset metadata, and provenance metadata
(`created_by`, `pastclim_version`, `source_dataset`, `created_date`, and
`target_res` if used) are stored as global netcdf attributes. The
resulting file passes
[`validate_nc()`](https://evolecolgroup.github.io/pastclim/dev/reference/validate_nc.md)
and can be passed directly to
`region_series(dataset = "custom", path_to_nc = ...)`.

## See also

[`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md),
[`validate_nc()`](https://evolecolgroup.github.io/pastclim/dev/reference/validate_nc.md),
[`download_dataset()`](https://evolecolgroup.github.io/pastclim/dev/reference/download_dataset.md),
[`get_vars_for_dataset()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_vars_for_dataset.md),
[`get_time_bp_steps()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_time_bp_steps.md)

## Examples

``` r
# Build a regional custom netcdf from the bundled Example dataset
out_nc <- file.path(tempdir(), "europe_example.nc")
make_custom_nc(
  bio_variables = c("bio01", "bio12"),
  dataset = "Example",
  path_to_nc = out_nc,
  time_bp = c(-20000, -10000, 0),
  ext = region_extent$Europe,
  overwrite = TRUE,
  verbose = FALSE
)

# Read it back as a custom pastclim dataset
custom_rs <- region_series(
  bio_variables = c("bio01", "bio12"),
  dataset = "custom",
  path_to_nc = out_nc
)
custom_rs
#> class       : SpatRasterDataset
#> subdatasets : 2
#> dimensions  : 42, 85 (nrow, ncol)
#> nlyr        : 3, 3
#> resolution  : 1, 1  (x, y)
#> extent      : -15, 70, 33, 75  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (CRS84) (OGC:CRS84)
#> source(s)   : europe_example.nc
#> names       : bio01, bio12

if (FALSE) { # \dontrun{
# Example with a virtual CHELSA dataset (downloads only the cropped extent)
chelsa_nc <- file.path(tempdir(), "alps_chelsa.nc")
make_custom_nc(
  bio_variables = c("bio01", "bio12"),
  dataset = "CHELSA_2.1_0.5m_vsi",
  path_to_nc = chelsa_nc,
  ext = c(10.0, 10.1, 46.0, 46.1),
  overwrite = TRUE
)
unlink(chelsa_nc)
} # }
```
