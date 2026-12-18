# Get the land mask for a dataset.

Get the land mask for a dataset, either for the whole series or for
specific time points.

## Usage

``` r
get_land_mask(time_bp = NULL, time_ce = NULL, dataset)
```

## Arguments

- time_bp:

  time slices in years before present (negative values represent time
  before present, positive values time in the future). This parameter
  can be a vector of times (the slices need to exist in the dataset), a
  list with a min and max element setting the range of values, or left
  to NULL to retrieve all time steps. To check which slices are
  available, you can use
  [`get_time_bp_steps()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_time_bp_steps.md).

- time_ce:

  time in years CE as an alternative to `time_bp`.Only one of `time_bp`
  or `time_ce` should be used. For available time slices in years CE,
  use
  [`get_time_ce_steps()`](https://evolecolgroup.github.io/pastclim/dev/reference/get_time_bp_steps.md).

- dataset:

  string defining dataset to be downloaded (a list of possible values
  can be obtained with
  [`list_available_datasets()`](https://evolecolgroup.github.io/pastclim/dev/reference/list_available_datasets.md)).
  This function will not work on custom datasets.

## Value

a binary
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
with the land mask as 1s

## Details

For `Example`, `Beyer2020`, and `Krapp2021`, the land mask is derived
from the `biome` variable (excluding water and land ice, `biome == 28`),
so `biome` must be downloaded. For `WorldClim`, `paleoclim`, and
`Barreto2023` datasets, the land mask is derived from the non-`NA` cells
of any downloaded variable (preferring `bio01`, then other non-ratio
climate variables if available), so at least one variable of the dataset
must be downloaded.

## Examples

``` r
get_land_mask(time_bp = c(-20000, 0), dataset = "Example")
#> class       : SpatRaster
#> size        : 150, 360, 2  (nrow, ncol, nlyr)
#> resolution  : 1, 1  (x, y)
#> extent      : -180, 180, -60, 90  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (CRS84) (OGC:CRS84)
#> source(s)   : memory
#> color table : 1, 2
#> varname     : land_mask (biome (from BIOME4))
#> names       : land_mask_-20000, land_mask_0
#> min values  :             land,        land
#> max values  :             land,        land
#> time (years): -18050-00-00 to 1950-00-00 (2 steps)
```
