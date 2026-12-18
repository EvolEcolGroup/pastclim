# Extract a time series of bioclimatic variables for one or more locations.

This function extract a time series of local climate for a set of
locations. Note that this function does not apply any interpolation (as
opposed to
[`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)).
If you have a coastal location that just falls into the water for the
reconstructions, you will have to amend the coordinates to put it more
firmly on land.

## Usage

``` r
location_series(
  x,
  time_bp = NULL,
  time_ce = NULL,
  coords = NULL,
  bio_variables,
  dataset,
  path_to_nc = NULL,
  nn_interpol = FALSE,
  buffer = FALSE,
  directions = 8,
  n_cores = 1L
)
```

## Arguments

- x:

  a data.frame with columns of x and y coordinates (and an optional
  `name` column), or a vector of cell numbers. See `coords` for standard
  coordinate names, or how to use custom ones.

- time_bp:

  time slices in years before present (negative values represent time
  before present, positive values time in the future). This parameter
  can be a vector of times (the slices need to exist in the dataset), a
  list with a min and max element setting the range of values, or left
  to NULL to retrieve all time steps. To check which slices are
  available, you can use
  [`get_time_bp_steps()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_time_bp_steps.md).

- time_ce:

  time slice in years CE (see `time_bp` for options). For available time
  slices in years CE, use
  [`get_time_ce_steps()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_time_bp_steps.md).
  Only one of `time_bp` or `time_ce` should be used.

- coords:

  a vector of length two giving the names of the "x" and "y"
  coordinates, as found in `data`. If left to NULL, the function will
  try to guess the columns based on standard names `c("x", "y")`,
  `c("X","Y")`, `c("longitude", "latitude")`, or `c("lon", "lat")`.
  Coordinates whose names contain "lon" and "lat" (e.g. `longitude` and
  `latitude`), with values within the ranges of longitude and latitude,
  are taken as geographic, and projected (with a warning) to the
  coordinate reference system of the climate data if it is projected.

- bio_variables:

  vector of names of variables to be extracted.

- dataset:

  string defining the dataset to use. If set to "custom", then a single
  nc file is used from "path_to_nc"

- path_to_nc:

  the path to the custom nc file containing the palaeoclimate
  reconstructions. All the variables of interest need to be included in
  this file.

- nn_interpol:

  boolean determining whether nearest neighbour interpolation is used to
  estimate climate for cells that lack such information (i.e. they are
  under water or ice). By default, interpolation is only performed from
  the first ring of nearest neighbours; if climate is not available, NA
  will be returned for that location. The number of neighbours can be
  changed with the argument `directions`. `nn_interpol` defaults to
  FALSE (this is DIFFERENT from
  [`location_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/location_slice.md)).

- buffer:

  boolean determining whether the variable will be returned as the mean
  (or modal category for `biome`) of a buffer that includes the focal
  cell and its neighbours, applied to all locations (including those
  with valid data in the focal cell). If set to TRUE, it overrides
  `nn_interpol` (which only interpolates from neighbours when the focal
  cell is NA, giving the same estimate as `buffer` for those NA cells).
  The neighbours included in the buffer are determined by the argument
  `directions`. `buffer` defaults to FALSE.

- directions:

  character or matrix to indicate the directions in which cells are
  considered connected when using `nn_interpol` or `buffer`. The
  following character values are allowed: "rook" or "4" for the
  horizontal and vertical neighbours; "bishop" to get the diagonal
  neighbours; "queen" or "8" to get the vertical, horizontal and
  diagonal neighbours; or "16" for knight and one-cell queen move
  neighbours. If directions is a matrix it should have odd dimensions
  and have logical (or 0, 1) values.

- n_cores:

  positive integer giving the number of parallel worker processes used
  when extracting from multi-band virtual (`.vrt`) datasets such as
  CHELSA `*_vsi` (default `1`, sequential). Ignored for non-VRT
  datasets.

## Value

a data.frame with the climatic variables of interest

## Examples

``` r
locations <- data.frame(
  name = c("Iho Eleru", "La Riera", "Chaiyaphum"),
  longitude = c(5, -4, 101), latitude = c(7, 44, 16),
  time_bp = c(-11200, -18738, -10227)
)
location_series(
  x = locations[, c("name", "longitude", "latitude")],
  bio_variables = c("bio01", "bio12"),
  dataset = "Example"
)
#>           name longitude latitude time_bp     bio01     bio12
#> 1    Iho Eleru         5        7  -20000 22.551332 1577.2377
#> 2     La Riera        -4       44  -20000  5.741851 1149.5703
#> 3   Chaiyaphum       101       16  -20000 23.594479  919.8392
#> 1.1  Iho Eleru         5        7  -15000 23.270081 1850.7148
#> 2.1   La Riera        -4       44  -15000  7.644277 1162.6812
#> 3.1 Chaiyaphum       101       16  -15000 24.586771  828.4451
#> 1.2  Iho Eleru         5        7  -10000 25.346703 2204.5950
#> 2.2   La Riera        -4       44  -10000 10.406265 1043.7292
#> 3.2 Chaiyaphum       101       16  -10000 26.007515  982.7109
#> 1.3  Iho Eleru         5        7   -5000 25.650085 2109.7351
#> 2.3   La Riera        -4       44   -5000 10.864470 1077.4290
#> 3.3 Chaiyaphum       101       16   -5000 26.394289 1165.2275
#> 1.4  Iho Eleru         5        7       0 26.770330 1840.8452
#> 2.4   La Riera        -4       44       0 11.166667 1011.9533
#> 3.4 Chaiyaphum       101       16       0 26.875454 1121.6537
```
