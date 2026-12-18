# Extract a slice for a time series of climate variables for a region

This function extracts a time slice from time series of one or more
climate variables for a given dataset covering a region (or the whole
world).

## Usage

``` r
slice_region_series(x, time_bp = NULL, time_ce = NULL)
```

## Arguments

- x:

  climate time series generated with
  [`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md)

- time_bp:

  time slice in years before present (i.e. 1950, negative integers for
  values in the past). The slices need to exist in the dataset. To check
  which slices are available, you can use `time_bp(x)`.

- time_ce:

  time slice in years CE. Only one of `time_bp` or `time_ce` should be
  used.

## Value

a
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
of the relevant slice.

## Examples

``` r
europe_series <- region_series(
  time_bp = c(-20000, -10000, 0),
  bio_variables = c("bio01", "bio12"),
  dataset = "Example",
  ext = region_extent$Europe
)
slice_region_series(europe_series, time_bp = -10000)
#> class       : SpatRaster
#> size        : 42, 85, 2  (nrow, ncol, nlyr)
#> resolution  : 1, 1  (x, y)
#> extent      : -15, 70, 33, 75  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (CRS84) (OGC:CRS84)
#> source(s)   : memory
#> varnames    : bio01 (annual mean temperature)
#>               bio12 (annual precipitation)
#> names       :      bio01,       bio12
#> min values  : -15.831006,    3.175586
#> max values  :   21.88784, 2559.021973
#> unit        : degrees Celsius, mm per year
#> time (years): -8050-00-00
```
