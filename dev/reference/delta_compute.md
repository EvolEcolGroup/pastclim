# Compute a delta raster.

This function generates a delta (difference) raster, computed as the
difference between model estimates (`x`) and some observations
(`high_res_obs`). `x` is a
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
of the variable we want to downscale, and it can contain multiple time
steps. `ref_time` sets the time slice for which the delta should be
computed.

## Usage

``` r
delta_compute(
  x,
  ref_time,
  obs,
  max_land = NULL,
  nmax = 7,
  set = list(idp = 0.5),
  method = c("nn", "gstat"),
  ...
)
```

## Arguments

- x:

  a
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  for the variable of interest, with all time steps of interest

- ref_time:

  the time (BP) of the slice that is used to compute the delta

- obs:

  the observations

- max_land:

  a
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  with the maximum land extent

- nmax:

  the number of nearest cells used to interpolate the delta outside the
  observations (see the details of
  [`delta_downscale()`](https://evolecolgroup.github.io/pastclim/dev/reference/delta_downscale.md))

- set:

  named list of parameters for the interpolation: `idp`, the inverse
  distance power (with `method = "gstat"`, any set command of gstat)

- method:

  the interpolation method: `"nn"` (k-d tree, the default) or `"gstat"`
  (see the details of
  [`delta_downscale()`](https://evolecolgroup.github.io/pastclim/dev/reference/delta_downscale.md))

- ...:

  further parameters to be passed to
  [`gstat::gstat()`](https://r-spatial.github.io/gstat/reference/gstat.html)
  (only with `method = "gstat"`)

## Value

a
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
of the delta

## Details

If `obs` has a higher resolution than `x`, the latter is interpolated
using a bilinear algorithm. For areas that are present in some time
slices, but not in the observations (e.g. due to sea level change), the
delta map is extended to cover the maximum cumulative land mask (over
all time steps) using inverse distance weighted interpolation.

## Examples

``` r
# a coarse reconstruction (4 x 4 cells, two time steps) with a gap
x <- terra::rast(
  nrows = 4, ncols = 4, nlyrs = 2,
  xmin = 0, xmax = 4, ymin = 0, ymax = 4, crs = "lonlat"
)
terra::values(x) <- cbind(1:16, 101:116)
x[1] <- NA
time_bp(x) <- c(-1000, 0)
# high resolution observations for the present (8 x 8 cells)
obs <- terra::rast(
  nrows = 8, ncols = 8,
  xmin = 0, xmax = 4, ymin = 0, ymax = 4, crs = "lonlat"
)
terra::values(obs) <- seq(100, 163)
delta_rast <- delta_compute(x = x, ref_time = 0, obs = obs)
delta_rast
#> class       : SpatRaster
#> size        : 8, 8, 1  (nrow, ncol, nlyr)
#> resolution  : 0.5, 0.5  (x, y)
#> extent      : 0, 4, 0, 4  (xmin, xmax, ymin, ymax)
#> coord. ref. : +proj=longlat +datum=WGS84 +no_defs
#> source(s)   : memory
#> name        : lyr.1
#> min value   :     0
#> max value   :    47
```
