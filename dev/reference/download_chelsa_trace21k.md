# Download the CHELSA trace21k

This function downloads annual and monthly variables from the CHELSA
trace v1.0 dataset.

## Usage

``` r
download_chelsa_trace21k(dataset, bio_var, filename = NULL, time_bp = NULL)
```

## Arguments

- dataset:

  the name of the dataset

- bio_var:

  the variable name

- filename:

  the filename as stored in the `data_path` of `pastclim` (includes the
  full data path)

- time_bp:

  the time steps for which the dataset should be built (NULL for all
  time steps)

## Value

TRUE if the requested CHELSA variable was downloaded successfully

## Details

As this dataset is huge, we should not download all files in most
situations. For this reason, time_bp has to be set for downloading (but
it is allowed for virtual datasets)

If a download fails, its bad file is removed (a partial file is kept, to
be resumed), and it stops with an error that names the server, and says
to try again later if the server may be down (see
[`check_downloads()`](https://evolecolgroup.github.io/pastclim/dev/reference/check_downloads.md)).
For a virtual dataset, nothing is downloaded, but the remote files must
be reached: if any cannot, it stops with an error that names the server
in the same way (see
[`check_urls()`](https://evolecolgroup.github.io/pastclim/dev/reference/check_urls.md)),
and no VRT is built.
