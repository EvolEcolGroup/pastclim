# Extract a time series of bioclimatic variables for one or more locations.

Deprecated version of
[`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)

## Usage

``` r
time_series_for_locations(...)
```

## Arguments

- ...:

  arguments to be passed to
  [`location_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_series.md)

## Value

a data.frame with the climatic variables of interest

## Examples

``` r
# deprecated: use location_series() instead
location_series(
  x = data.frame(longitude = 5, latitude = 7),
  bio_variables = "bio01", dataset = "Example"
)
#>     name longitude latitude time_bp    bio01
#> 1      1         5        7  -20000 22.55133
#> 1.1    1         5        7  -15000 23.27008
#> 1.2    1         5        7  -10000 25.34670
#> 1.3    1         5        7   -5000 25.65009
#> 1.4    1         5        7       0 26.77033
```
