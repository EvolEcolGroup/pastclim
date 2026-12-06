# Project longitude and latitude coordinates to the CRS of a raster

Internal function to give coordinates in the coordinate reference system
(CRS) of a raster, as
[`terra::extract()`](https://rspatial.github.io/terra/reference/extract.html)
does for a data.frame of coordinates.

## Usage

``` r
project_lonlat_coords(xy, x)
```

## Arguments

- xy:

  a numeric matrix of coordinates, with two named columns (x and y)

- x:

  a
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)

## Value

`xy`, projected to the CRS of `x` if needed (`NA` coordinates stay `NA`)

## Details

The coordinates are taken as longitude and latitude when
[`terra::vect()`](https://rspatial.github.io/terra/reference/vect.html)
guesses so from their names and values: the name of the first column
contains "lon" and that of the second "lat" (e.g. `longitude` and
`latitude`), and the values of the locations with complete coordinates
are within the ranges of longitude and latitude. They are then projected
(with a warning) to the CRS of `x`, if `x` has a CRS that is not
longitude/latitude. Other coordinates, and all coordinates for a raster
without a CRS or in longitude/latitude, are returned unchanged.
