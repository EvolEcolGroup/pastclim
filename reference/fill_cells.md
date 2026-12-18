# Set the values of some cells of a raster

Set the values of some cells of a raster

## Usage

``` r
fill_cells(x, cells, values)
```

## Arguments

- x:

  a single-layer
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)

- cells:

  the cell numbers to set

- values:

  the values for those cells

## Value

a
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
with the new values (stored as doubles, also when x had integer values)

## Examples

``` r
if (FALSE) { # \dontrun{
pastclim:::fill_cells(x, cells = c(1, 5), values = c(0.5, 1.5))
} # }
```
