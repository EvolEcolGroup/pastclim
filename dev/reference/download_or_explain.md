# Download a file, explaining failures to reach its server

A wrapper around
[`curl::curl_download()`](https://rdrr.io/pkg/curl/man/curl_download.html).
If the server cannot be reached (it does not accept the connection
within `curl`'s 10 seconds, or its name cannot be resolved), it stops
with an error that says that the server may be down and to try again
later; for the WorldClim server (`geodata.ucdavis.edu`), it adds
WorldClim's own notice of the outage
(`https://www.worldclim.org/noservice.txt`), as `geodata` does. Other
errors (e.g. a file missing on the server) are raised unchanged.

## Usage

``` r
download_or_explain(url, destfile, quiet = FALSE)
```

## Arguments

- url:

  the url of the file

- destfile:

  the path of the downloaded file

- quiet:

  whether to hide the progress of the download

## Value

`destfile`, invisibly

## Details

`curl` has no limit on the total time of a download (it only gives up on
a transfer slower than 1 byte per second for 10 minutes), so large files
on slow connections do not time out, and R's `timeout` option (used by
[`utils::download.file()`](https://rdrr.io/r/utils/download.file.html))
does not apply. Nothing is checked before the download, so downloads
that work make no extra request.
