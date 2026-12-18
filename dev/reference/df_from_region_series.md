# Extract data frame from a region series

Extract the climatic information from a region series and organise them
as a data frame.

## Usage

``` r
df_from_region_series(x, xy = TRUE)
```

## Arguments

- x:

  climate time series generated with
  [`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md)

- xy:

  a boolean whether x and y coordinates should be added to the dataframe
  (default to TRUE)

## Value

a data.frame where each cell each raster layer (i.e. timestep) is a row,
and the available variables are columns. Rows are numbered from 1 (use
`xy = TRUE` to identify the cells by their coordinates).

## Details

To extract a data frame from a region slice, see
[`df_from_region_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/df_from_region_slice.md).

## Examples

``` r
europe_series <- region_series(
  time_bp = c(-20000, -10000, 0),
  bio_variables = c("bio01", "bio12"),
  dataset = "Example",
  ext = region_extent$Europe
)
head(df_from_region_series(europe_series))
#>      x    y     bio01     bio12 time_bp
#> 1 66.5 74.5 -29.94129 113.83749  -20000
#> 2 67.5 74.5 -29.81283  99.23505  -20000
#> 3 68.5 74.5 -29.39927  88.09034  -20000
#> 4 69.5 74.5 -29.20204  78.42457  -20000
#> 5 62.5 73.5 -29.54234 146.79083  -20000
#> 6 63.5 73.5 -29.58387 128.57036  -20000
```
