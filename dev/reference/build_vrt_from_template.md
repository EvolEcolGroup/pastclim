# Build a multi-band VRT from a single-band template probe

Probes only the first source file with GDAL `buildvrt` and clones its
`VRTRasterBand` XML node for the remaining sources. All sources must
share identical grid, SRS, data type, and block properties (as holds
across time slices of a single CHELSA variable). This avoids opening
hundreds of remote `/vsicurl/` headers sequentially over HTTP.

## Usage

``` r
build_vrt_from_template(source_urls, destination)
```

## Arguments

- source_urls:

  character vector of source file paths or `/vsicurl/` URLs

- destination:

  path to the output `.vrt` file

## Value

`destination` invisibly
