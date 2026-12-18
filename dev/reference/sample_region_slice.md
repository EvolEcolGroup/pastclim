# Sample points from a region time slice

This function samples points from a region time slice (i.e. a time
point).

## Usage

``` r
sample_region_slice(x, size, method = "random", replace = FALSE, na.rm = TRUE)
```

## Arguments

- x:

  a
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  returned by
  [`region_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_slice.md)

- size:

  number of points sampled.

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
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
returned by
[`region_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_slice.md).
You can also use
[`terra::spatSample()`](https://rspatial.github.io/terra/reference/sample.html)
directly on a slice (which is a standard
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)).

## Examples

``` r
europe_slice <- region_slice(
  time_bp = -10000,
  bio_variables = c("bio01", "bio12"),
  dataset = "Example",
  ext = region_extent$Europe
)
sample_region_slice(europe_slice, size = 3)
#>   cell    x    y      bio01    bio12
#> 1 1590 44.5 56.5 2.65749836 508.3235
#> 2 1665 34.5 55.5 2.85114002 716.4733
#> 3 1952 66.5 52.5 0.09982626 239.8773
```
