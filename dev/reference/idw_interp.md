# Interpolate x to match mask y

Fill in x to match cells available in y, using inverse distance weighted
interpolation from the `nmax` nearest cells of x that have values.

## Usage

``` r
idw_interp(
  x,
  y,
  nmax = 7,
  set = list(idp = 0.5),
  method = c("nn", "gstat"),
  ...
)
```

## Arguments

- x:

  the
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  of the variable of interest

- y:

  the
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  the reference mask defining which cells should have values

- nmax:

  the number of nearest cells with values used to interpolate each cell;
  with `method = "nn"`, cells at the same distance as the `nmax`-th
  nearest one are also used

- set:

  named list of parameters for the interpolation: `idp`, the inverse
  distance power (2 if not given, as in gstat); with `method = "gstat"`,
  any set command of gstat (see the gstat manual for gstat stand-alone,
  URL and more details in the
  [`gstat::gstat()`](https://r-spatial.github.io/gstat/reference/gstat.html)
  help page)

- method:

  the interpolation method: `"nn"` (k-d tree, the default) or `"gstat"`

- ...:

  further parameters to be passed to
  [`gstat::gstat()`](https://r-spatial.github.io/gstat/reference/gstat.html)
  (only with `method = "gstat"`)

## Value

a
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
of the interpolated version of *x*

## Details

Each cell of `y` that has no value in `x` gets the weighted mean of the
values of its nearest cells in `x`, with weights `1 / distance^idp`
(Shepard 1968). Distances are Euclidean in the units of the coordinates
(degrees for longitude/latitude rasters), as in
[`gstat::gstat()`](https://r-spatial.github.io/gstat/reference/gstat.html).

With `method = "nn"` (the default), the nearest cells are found with a
k-d tree
([`FNN::get.knnx()`](https://rdrr.io/pkg/FNN/man/get.knn.html)), which
takes seconds for hundreds of thousands of cells. On a regular grid,
several cells are often at the same distance as the `nmax`-th nearest
one: all of them are used, so that the result does not depend on the
order in which tied cells are found.

With `method = "gstat"`, the interpolation is fitted with
[`gstat::gstat()`](https://r-spatial.github.io/gstat/reference/gstat.html),
as in pastclim up to version 2.2.0. It uses exactly `nmax` cells,
picking among tied cells arbitrarily, and is much slower for large
rasters (hours for a gap of 640,000 cells at 5 arc-minutes). Further
arguments (`...`) and the `set` commands of gstat other than `idp` are
only used by this method.

## References

Shepard D. (1968) A two-dimensional interpolation function for
irregularly-spaced data. Proceedings of the 1968 23rd ACM National
Conference, 517-524.
[doi:10.1145/800186.810616](https://doi.org/10.1145/800186.810616)
