# Find the closest index to a given time in years BP

Internal function

## Usage

``` r
time_bp_to_index(time_bp, time_steps)
```

## Arguments

- time_bp:

  vector of times BP (without `NA`)

- time_steps:

  time steps for which reconstructions are available

## Value

the indeces for the relevant time steps

## Details

For each date, the closest time step is found with a binary search
([`findInterval()`](https://rdrr.io/r/base/findInterval.html)) among the
sorted time steps, rather than by computing the distance to every time
step. When a date is equally close to two time steps, the one that comes
first in `time_steps` is chosen, as
`which.min(abs(time_bp - time_steps))` would.
