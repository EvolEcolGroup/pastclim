# Read the values of a parallel job from a VRT

Internal function run by each parallel worker of
[`extract_cell_layer()`](https://evolecolgroup.github.io/pastclim/dev/reference/extract_cell_layer.md):
it opens the VRT, and reads the value of each cell in its band. The
bands are read in increasing order, in groups whose
[`terra::extract()`](https://rspatial.github.io/terra/reference/extract.html)
calls read at most `max_values` values (unique cells by bands), unless a
group has a single band.

## Usage

``` r
read_vrt_job(job)
```

## Arguments

- job:

  a list with `source` (the file of the VRT), `cells` and `bands` (the
  cell and the band of the VRT of each value to read, of the same
  length), `max_values` (the largest number of values read in one call)
  and `gdal_opts` (a named character vector of GDAL options to set
  before reading)

## Value

a numeric vector with the raw value of each cell in its band
