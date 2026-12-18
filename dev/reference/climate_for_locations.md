# Extract local climate for one or more locations for a given time slice.

Deprecated version of
[`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)

## Usage

``` r
climate_for_locations(...)
```

## Arguments

- ...:

  arguments to be passed to
  [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)

## Value

a data.frame with the climatic variables of interest

## Examples

``` r
# deprecated: use location_slice() instead
location_slice(
  x = data.frame(longitude = 5, latitude = 7, time_bp = -11200),
  bio_variables = "bio01", dataset = "Example"
)
#>   longitude latitude time_bp time_bp_slice   bio01
#> 1         5        7  -11200        -10000 25.3467
```
