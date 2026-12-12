# Interpolate the gaps of x with gstat

The inverse distance weighted interpolation of
[`idw_interp()`](https://evolecolgroup.github.io/pastclim/dev/reference/idw_interp.md)
with `method = "gstat"`, fitted with
[`gstat::gstat()`](https://r-spatial.github.io/gstat/reference/gstat.html)
(the method used up to pastclim 2.2.0).

## Usage

``` r
idw_interp_gstat(x, x_gap, nmax, set, ...)
```

## Arguments

- x:

  the
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  of the variable of interest, masked by y

- x_gap:

  a
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  with 1 for the cells to fill, and `NA` elsewhere

- nmax:

  the number of nearest observations used by
  [`gstat::gstat()`](https://r-spatial.github.io/gstat/reference/gstat.html)

- set:

  named list with parameters to be passed to gstat

- ...:

  further parameters to be passed to
  [`gstat::gstat()`](https://r-spatial.github.io/gstat/reference/gstat.html)

## Value

a
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
of the interpolated version of *x*

## Examples

``` r
if (FALSE) { # \dontrun{
pastclim:::idw_interp_gstat(x, x_gap, nmax = 7, set = list(idp = .5))
} # }
```
