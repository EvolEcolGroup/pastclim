# Number of time steps in each chunk of the NetCDF file of a raster

Internal function to find how the NetCDF file of a raster stores its
layers (time steps). NetCDF-4 files are split into chunks, each
compressed on its own, that hold a block of cells over one or more
consecutive time steps: one in the files of `Krapp2021` or `Beyer2020`,
715 in those of `Barreto2023`.

## Usage

``` r
netcdf_time_chunk(x)
```

## Arguments

- x:

  a
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)

## Value

the number of consecutive time steps in each chunk of the NetCDF file of
`x` (1 if it is not known), or `NA` if `x` has no NetCDF source (e.g. a
virtual dataset, GeoTIFFs, or values held in memory)

## Details

The chunk sizes are read with
[`ncdf4::nc_open()`](https://rdrr.io/pkg/ncdf4/man/nc_open.html). The
name of the variable of `x` in the file is not known (pastclim renames
the variables of its rasters), so the time chunk is the one shared by
all the chunked variables of the file, which have three dimensions (x, y
and time); 1 is returned if they differ, if none is chunked, or if a
variable has more than three dimensions. Time is taken to be the first
dimension of the variables in the file (the third in the order of R and
`ncdf4`), the one that GDAL reads as bands. A wrong time chunk only
changes how the layers are grouped into calls, not the values read.

NetCDF sources are recognised by their extension (`.nc`, `.nc4`, `.cdf`
or `.netcdf`, in any case) or by GDAL's `NETCDF:` prefix, which terra
gives to a variable of a file with several variables opened with
[`terra::sds()`](https://rspatial.github.io/terra/reference/sds.html)
(as
[`region_series()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_series.md)
opens custom datasets). The chunks are read only when `x` comes from a
single local file. If `x` has other sources too (e.g. layers from
several files, or layers held in memory), its chunks are not known, and
1 is returned, so that
[`extract_cell_layer()`](https://evolecolgroup.github.io/pastclim/dev/reference/extract_cell_layer.md)
reads windows of consecutive layers: reading the layers of a NetCDF file
in a single call can be orders of magnitude slower.
