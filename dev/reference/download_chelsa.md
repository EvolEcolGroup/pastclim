# Download the CHELSA modern and future observations.

This function downloads annual and monthly variables from the CHELSA
v2.1 dataset.

## Usage

``` r
download_chelsa(dataset, bio_var, filename)
```

## Arguments

- dataset:

  the name of the dataset

- bio_var:

  the variable name

- filename:

  the filename as stored in the `data_path` of `pastclim` (includes the
  full data path)

## Value

TRUE if the requested CHELSA variable was downloaded successfully

## Details

If a download fails, its bad file is removed (a partial file is kept, to
be resumed), and it stops with an error that names the server, and says
to try again later if the server may be down (see
[`check_downloads()`](https://evolecolgroup.github.io/pastclim/dev/reference/check_downloads.md)).
For a virtual dataset, nothing is downloaded, but the remote files must
be reached: if any cannot, it stops with an error that names the server
in the same way (see
[`check_urls()`](https://evolecolgroup.github.io/pastclim/dev/reference/check_urls.md)),
and no VRT is built.
