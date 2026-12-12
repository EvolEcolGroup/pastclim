# Download the paleoclim time series.

This function downloads annual and monthly variables from the Paleoclim
V1.0 dataset.

## Usage

``` r
download_paleoclim(dataset, bio_var, filename = NULL)
```

## Arguments

- dataset:

  the name of the dataset

- bio_var:

  the variable name

- filename:

  (NOT USED FOR THIS FUNCTION: the data come as zip of all bio
  variables, so we generate multiple files, not a single one)

## Value

TRUE if the requested paleoclim variable was downloaded successfully

## Details

If a download fails, the file it left (an error page of the server, or a
truncated file) is removed, and it stops with an error that names the
server, and says to try again later if the server may be down (see
[`check_downloads()`](https://evolecolgroup.github.io/pastclim/dev/reference/check_downloads.md)).
