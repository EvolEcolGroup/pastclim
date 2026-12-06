# Extract the values of pairs of cells and layers

Internal function to extract, for each element of `cells`, the value of
that cell in the matching element of `layers`.

## Usage

``` r
extract_cell_layer(x, cells, layers, max_values = 2^24)
```

## Arguments

- x:

  a
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)

- cells:

  a vector of cell numbers (`NA` for locations outside `x`)

- layers:

  a vector of layer indices, of the same length as `cells`

- max_values:

  the number of values (unique cells by layers) read in a single chunk,
  unless one layer has more cells than that

## Value

a numeric vector with the raw value (e.g. the id of a category for
categorical rasters) of each cell in its layer, `NA` for missing cells

## Details

Each cell is read once for all the layers it is needed in, and only the
layers that are needed are read.
[`terra::extract()`](https://rspatial.github.io/terra/reference/extract.html)
with `layer` instead reads one row of values per location (with all the
needed layers), so a time series of `n` locations over `t` time steps
reads `n * t * t` values rather than `n * t`. Layers are processed in
chunks of `floor(max_values / n_cells)` layers (`n_cells` being the
number of unique cells), so that each chunk reads at most `max_values`
values; when there are more unique cells than `max_values`, each chunk
is a single layer and reads one value per cell.
