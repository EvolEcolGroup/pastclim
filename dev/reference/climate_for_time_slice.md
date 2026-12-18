# Extract a climate slice for a region

Deprecated version of region_slice()\]

## Usage

``` r
climate_for_time_slice(...)
```

## Arguments

- ...:

  arguments to be passed to
  [`region_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_slice.md)

## Value

a SpatRaster
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
object, with each variable as a layer.

## Examples

``` r
# deprecated: use region_slice() instead
region_slice(time_bp = -10000, bio_variables = "bio01", dataset = "Example")
#> class       : SpatRaster
#> size        : 150, 360, 1  (nrow, ncol, nlyr)
#> dimensions  : lon, lat, time (360, 150, 5)
#> resolution  : 1, 1  (x, y)
#> extent      : -180, 180, -60, 90  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (CRS84) (OGC:CRS84)
#> source      : example_climate_v1.3.0.nc
#> varname     : bio01 (annual mean temperature)
#> name        : bio01
#> unit        : degrees Celsius
#> time (years): -8050-00-00
```
