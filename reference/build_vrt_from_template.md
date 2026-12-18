# Build a multi-band VRT from a single-band template probe

Probes only the first source file with GDAL `buildvrt` and clones its
`VRTRasterBand` XML node for the remaining sources. All sources must
share identical grid, SRS, data type, and block properties (as holds
across time slices of a single CHELSA variable). This avoids opening
hundreds of remote `/vsicurl/` headers sequentially over HTTP.

## Usage

``` r
build_vrt_from_template(source_urls, destination, overview_level = NULL)
```

## Arguments

- source_urls:

  character vector of source file paths or `/vsicurl/` URLs

- destination:

  path to the output `.vrt` file

- overview_level:

  optional non-negative integer COG overview index (`0L` = 2x coarser,
  `1L` = 4x, `2L` = 8x, `3L` = 16x), or `NULL` (default) for native
  resolution

## Value

`destination` invisibly

## Details

When `overview_level` is provided (e.g. `0L` for 2x, `1L` for 4x, `2L`
for 8x, `3L` for 16x on Cloud-Optimized GeoTIFFs), the template probe is
still run on main IFD 0 so that dataset metadata (`SRS`, `NoDataValue`,
`Offset`, and `Scale`) are preserved, and the VRT XML is then rewritten
to point each source directly at that overview IFD via `<OpenOptions>`
(`OVERVIEW_LEVEL`). The size of the overview is read from the first
source, as tools round odd sizes differently (with GDAL 3.8, the COG
driver rounds down and `gdaladdo` rounds up).
