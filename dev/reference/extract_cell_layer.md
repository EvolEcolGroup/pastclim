# Extract the values of pairs of cells and layers

Internal function to extract, for each element of `cells`, the value of
that cell in the matching element of `layers`.

## Usage

``` r
extract_cell_layer(
  x,
  cells,
  layers,
  max_values = 2^24,
  max_span = 128,
  call_cost = 2^17,
  decompress_cost = 1/4,
  n_cores = 1L
)
```

## Arguments

- x:

  a
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)

- cells:

  a vector of cell numbers (`NA` for locations outside `x`)

- layers:

  a vector of layer indices, of the same length as `cells` (`NA` for
  none)

- max_values:

  the largest number of values (unique cells by needed layers) read in a
  single window (or a single call of a parallel worker), unless the
  window has a single layer

- max_span:

  the largest number of consecutive layers in a window of consecutive
  layers (not used for the other layouts)

- call_cost:

  the cost of one
  [`terra::extract()`](https://rspatial.github.io/terra/reference/extract.html)
  call, in values read (about 2^17 for the NetCDF files of `Krapp2021`
  and `Beyer2020`), used to size the windows of consecutive layers

- decompress_cost:

  the cost of decompressing one value of a block, in values read (about
  1/4 for `Krapp2021`), used to size the windows of consecutive layers

- n_cores:

  positive integer giving the number of parallel workers when extracting
  from a multi-band VRT raster (default `1`, sequential)

## Value

a numeric vector with the raw value (e.g. the id of a category for
categorical rasters) of each cell in its layer, `NA` for missing cells
or layers

## Details

Each cell is read once for all the layers it is needed in, and only the
layers that are needed are read.
[`terra::extract()`](https://rspatial.github.io/terra/reference/extract.html)
with `layer` instead reads one row of values per location (with all the
needed layers), so a time series of `n` locations over `t` time steps
reads `n * t * t` values rather than `n * t`.

The needed layers are read in windows, one
[`terra::extract()`](https://rspatial.github.io/terra/reference/extract.html)
call per window with needed layers, which reads every cell needed in the
window in all its needed layers. How the windows are made depends on how
the file of `x` stores its layers (see
[`netcdf_time_chunk()`](https://evolecolgroup.github.io/pastclim/dev/reference/netcdf_time_chunk.md)):

- NetCDF files whose chunks hold several time steps (e.g. 715 for
  `Barreto2023`): one window per chunk of the file, i.e. the layers of
  `x` whose bands fall in the same chunk. Each call decompresses every
  chunk that holds the cells it reads, so a chunk split across calls
  would be decompressed once per call.

- Sources that are not NetCDF files (e.g. the virtual `CHELSA` datasets,
  GeoTIFFs) and layers held in memory: all the needed layers in as few
  calls as `max_values` allows. With `n_cores` above 1, the needed
  layers of a single multi-band VRT on disk (e.g. the virtual `CHELSA`
  datasets) are instead split among up to `n_cores` parallel workers, if
  `x` reads the bands of the VRT as they are stored (the same geometry,
  and no missing-value flag, scale or offset set on `x` with
  [`terra::NAflag()`](https://rspatial.github.io/terra/reference/NAflag.html)
  or
  [`terra::scoff()`](https://rspatial.github.io/terra/reference/scoff.html)).
  Each worker reopens the VRT and reads the bands that its layers of `x`
  come from, in as few calls as `max_values` allows.

- NetCDF files whose chunks hold a single time step (e.g. `Krapp2021`,
  `Beyer2020`), and NetCDF data whose chunks are not known (e.g. layers
  from several files): windows of consecutive layers of `x` (layers 1 to
  `w`, `w + 1` to `2 * w`, and so on), as follows.

With a NetCDF file, GDAL reads a cell in all the layers from the first
to the last of the call, so a call costs as much as reading the whole
span of layers between them: the compressed blocks (chunks) that hold
the cells are decompressed in every layer of the span. A window size is
chosen by
[`layer_chunk_size()`](https://evolecolgroup.github.io/pastclim/dev/reference/layer_chunk_size.md),
which balances the cost of each call (about `call_cost` values read), of
the blocks decompressed in each layer of each span (`decompress_cost`
per value of a block, as given by
[`terra::fileBlocksize()`](https://rspatial.github.io/terra/reference/readwrite.html)),
and of the values read (cells by layers of each span). Few large windows
mean few calls, but long spans when the needed layers are far apart
(e.g. a few locations with dates spread over many time steps); many
small windows mean many calls.

These windows hold at most `max_span` layers: GDAL slows down by orders
of magnitude when a call reads cells spread across the whole width of
`Krapp2021` over more than about 350 layers (each block is then
decompressed again for every cell).
