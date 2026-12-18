# Compute a raster of distances from the sea for each land pixel.

Get the land mask for a dataset at a given time point, and compute
distance from the sea for each land pixel.

## Usage

``` r
distance_from_sea(time_bp = NULL, time_ce = NULL, dataset)
```

## Arguments

- time_bp:

  time slice in years before present (negative)

- time_ce:

  time slice in years CE. Only one of `time_bp` or `time_ce` should be
  used.

- dataset:

  string defining the dataset to use (a list of possible values can be
  obtained with
  [`list_available_datasets()`](https://evolecolgroup.github.io/pastclim/dev/reference/list_available_datasets.md)).
  This function will not work on custom datasets.

## Value

a
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
of distances from the coastline in km

## Examples

``` r
distance_from_sea(time_bp = c(-20000, 0), dataset = "Example")
#> class       : SpatRaster
#> size        : 150, 360, 2  (nrow, ncol, nlyr)
#> resolution  : 1, 1  (x, y)
#> extent      : -180, 180, -60, 90  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (CRS84) (OGC:CRS84)
#> source(s)   : memory
#> varnames    : distance_from_sea (biome (from BIOME4))
#>               distance_from_sea (biome (from BIOME4))
#> names       : distance_from_sea_-20000, distance_from_sea_0
#> min values  :                14.529928,           14.529928
#> max values  :              3005.047855,         2506.507092
#> time (years): -18050-00-00 to 1950-00-00 (2 steps)
```
