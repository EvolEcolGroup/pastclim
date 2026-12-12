# Inverse distance weighted interpolation from the nearest neighbours

Interpolate values at query points from the `nmax` nearest data points
(found with a k-d tree), plus any point at the same distance as the
`nmax`-th nearest one.

## Usage

``` r
idw_nn(data_xy, data_values, query_xy, nmax, idp, chunk_size = 1e+06)
```

## Arguments

- data_xy:

  a matrix with the coordinates of the data points (2 columns)

- data_values:

  a vector of the values at the data points

- query_xy:

  a matrix with the coordinates of the query points

- nmax:

  the number of nearest data points to use

- idp:

  the inverse distance power

- chunk_size:

  the number of query points processed at once (to limit the memory
  used)

## Value

a vector of interpolated values, one per query point

## Examples

``` r
if (FALSE) { # \dontrun{
pastclim:::idw_nn(
  data_xy = cbind(c(0, 1, 0, 1), c(0, 0, 1, 1)), data_values = 1:4,
  query_xy = cbind(0.5, 0.5), nmax = 2, idp = 1
)
} # }
```
