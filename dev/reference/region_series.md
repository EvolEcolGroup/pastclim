# Extract a time series of climate variables for a region

This function extracts a time series of one or more climate variables
for a given dataset covering a region (or the whole world). The function
returns a
[`terra::SpatRasterDataset`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
object, with each variable as a sub-dataset.

## Usage

``` r
region_series(
  time_bp = NULL,
  time_ce = NULL,
  bio_variables,
  dataset,
  path_to_nc = NULL,
  ext = NULL,
  crop = NULL,
  n_cores = 1L
)
```

## Arguments

- time_bp:

  time slices in years before present (negative values represent time
  before present, positive values time in the future). This parameter
  can be a vector of times (the slices need to exist in the dataset), a
  list with a min and max element setting the range of values, or left
  to NULL to retrieve all time steps. To check which slices are
  available, you can use
  [`get_time_bp_steps()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_time_bp_steps.md).

- time_ce:

  time slices in years CE (see `time_bp` for options). For available
  time slices in years CE, use
  [`get_time_ce_steps()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_time_bp_steps.md).
  Only one of `time_bp` or `time_ce` should be used.

- bio_variables:

  vector of names of variables to be extracted

- dataset:

  string defining the dataset to use. If set to "custom", then a single
  nc file is used from "path_to_nc"

- path_to_nc:

  the path to the custom nc file containing the palaeoclimate
  reconstructions. All the variables of interest need to be included in
  this file.

- ext:

  an extent, coded as numeric vector (length=4; order= xmin, xmax, ymin,
  ymax) or a
  [terra::SpatExtent](https://rspatial.github.io/terra/reference/SpatExtent-class.html)
  object. If NULL, the full extent of the reconstruction is given.

- crop:

  a polygon used to crop the reconstructions (e.g. the outline of a
  continental mass). An
  [`sf::sf`](https://r-spatial.github.io/sf/reference/sf.html),
  [`sf::sfc`](https://r-spatial.github.io/sf/reference/sfc.html),
  [`sf::sfg`](https://r-spatial.github.io/sf/reference/st.html), or
  [terra::SpatVector](https://rspatial.github.io/terra/reference/SpatVector-class.html)
  object is used to define the polygon.

- n_cores:

  positive integer giving the number of parallel worker processes used
  when cropping multi-band virtual (`.vrt`) datasets such as CHELSA
  `*_vsi` (default `1`, sequential). Ignored for non-VRT datasets or
  when neither `ext` nor `crop` is provided.

## Value

a
[`terra::SpatRasterDataset`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
object, with each variable as a sub-dataset.

## Examples

``` r
europe_series <- region_series(
  time_bp = c(-20000, -10000, 0),
  bio_variables = c("bio01", "bio12"),
  dataset = "Example",
  ext = region_extent$Europe
)
europe_series
#> class       : SpatRasterDataset
#> subdatasets : 2
#> dimensions  : 42, 85 (nrow, ncol)
#> nlyr        : 3, 3
#> resolution  : 1, 1  (x, y)
#> extent      : -15, 70, 33, 75  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (CRS84) (OGC:CRS84)
#> source(s)   : memory
#> names       : bio01, bio12
# crop to a polygon rather than to an extent
region_series(
  time_bp = c(-10000, 0),
  bio_variables = "bio01",
  dataset = "Example",
  crop = region_outline$Africa
)
#> class       : SpatRasterDataset
#> subdatasets : 1
#> dimensions  : 73, 95 (nrow, ncol)
#> nlyr        : 2
#> resolution  : 1, 1  (x, y)
#> extent      : -28, 67, -35, 38  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (CRS84) (OGC:CRS84)
#> source(s)   : memory
#> names       : bio01
```
