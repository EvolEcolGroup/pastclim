# Extract data frame from a region slice

Extract the climatic information from a region slice and organise it as
a data frame. This is just a wrapper around
[`terra::as.data.frame()`](https://rspatial.github.io/terra/reference/as.data.frame.html).

## Usage

``` r
df_from_region_slice(x, xy = TRUE)
```

## Arguments

- x:

  climate time slice (i.e. a
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html))
  generated with
  [`region_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_slice.md)

- xy:

  a boolean whether x and y coordinates should be added to the dataframe
  (default to TRUE)

## Value

a data.frame where each cell the raster is a row, and the available
variables are columns.

## Details

To extract a data frame from a region series, see
[`df_from_region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/df_from_region_series.md).

## Examples

``` r
europe_slice <- region_slice(
  time_bp = -10000,
  bio_variables = c("bio01", "bio12"),
  dataset = "Example",
  ext = region_extent$Europe
)
head(df_from_region_slice(europe_slice))
#>        x    y     bio01    bio12
#> 74  58.5 74.5 -11.01402 404.5088
#> 85  69.5 74.5 -15.23363 170.5046
#> 154 53.5 73.5 -13.08826 386.0809
#> 155 54.5 73.5 -14.91026 315.5038
#> 169 68.5 73.5 -15.11896 158.9326
#> 170 69.5 73.5 -15.83101 145.9786
```
