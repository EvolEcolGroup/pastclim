# Check the downloads of [`curl::multi_download()`](https://rdrr.io/pkg/curl/man/multi_download.html), and remove bad files

[`curl::multi_download()`](https://rdrr.io/pkg/curl/man/multi_download.html)
reports `success = TRUE` whenever a request completes, whatever its HTTP
status: an error page from the server (e.g. HTTP 503, "Service
Unavailable") is then saved as the file. A download is good only if it
completed with HTTP 200 or, for downloads made with `resume = TRUE`, 206
(the rest of a partial file) or 416 (the file was already complete), as
the help page of
[`curl::multi_download()`](https://rdrr.io/pkg/curl/man/multi_download.html)
explains.

## Usage

``` r
check_downloads(download_res, resume = FALSE)
```

## Arguments

- download_res:

  the data frame returned by
  [`curl::multi_download()`](https://rdrr.io/pkg/curl/man/multi_download.html)

- resume:

  whether the downloads were made with `resume = TRUE`

## Value

a logical vector, `TRUE` for the downloads that failed

## Details

The file of a failed download is removed, so that it is not taken for
the data later. There are two exceptions: a request that got no answer
from the server (status 0, e.g. the server could not be reached), as
curl then never writes to the file, which keeps what it held before
(e.g. an earlier complete download); and a partial file that can still
be resumed (`resume = TRUE`, the request did not complete, and the
server did not answer with an error).
