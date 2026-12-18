# Sample points from a region time series

This function samples points from a region time series. Sampling can
either be performed for the same locations at all time steps (if only
one value is given for `size`), or for different locations for each time
step (if `size` is a vector of length equal to the number of time
steps). To sample the same number of points, but different locations,
for each time step, provide a vector repeating the same value for each
time step.

## Usage

``` r
sample_region_series(x, size, method = "random", replace = FALSE, na.rm = TRUE)
```

## Arguments

- x:

  a
  [`terra::SpatRasterDataset`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  returned by
  [`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md)

- size:

  number of points sampled. A single value is used to sample the same
  locations across all time steps, a vector of values to sample
  different locations at each time step.

- method:

  one of the sampling methods from
  [`terra::spatSample()`](https://rspatial.github.io/terra/reference/sample.html).
  It defaults to "random"

- replace:

  boolean determining whether we sample with replacement

- na.rm:

  boolean determining whether NAs are removed

## Value

a data.frame with the sampled cells and their respective values for the
climate variables.

## Details

This function wraps
[`terra::spatSample()`](https://rspatial.github.io/terra/reference/sample.html)
to appropriate sample the
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)s
in the
[`terra::SpatRasterDataset`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
returned by
[`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md).

## Examples

``` r
europe_series <- region_series(
  time_bp = c(-20000, -10000, 0),
  bio_variables = c("bio01", "bio12"),
  dataset = "Example",
  ext = region_extent$Europe
)
sample_region_series(europe_series, size = 3)
#>     cell    x    y time_bp     bio01    bio12
#> 1   3331  0.5 35.5  -20000 11.791047 582.8362
#> 2   1674 43.5 55.5  -20000 -5.790952 537.3225
#> 3   2247 21.5 48.5  -20000  1.957781 808.6179
#> 1.1 3331  0.5 35.5  -10000 16.458204 424.0868
#> 2.1 1674 43.5 55.5  -10000  2.725993 557.5510
#> 3.1 2247 21.5 48.5  -10000  7.568693 743.7355
#> 1.2 3331  0.5 35.5       0 16.767389 373.9236
#> 2.2 1674 43.5 55.5       0  3.806828 611.8975
#> 3.2 2247 21.5 48.5       0  8.462095 703.2589
```
