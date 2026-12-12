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
check_downloads(
  download_res,
  resume = FALSE,
  on_failure = c("none", "error", "warning")
)
```

## Arguments

- download_res:

  the data frame returned by
  [`curl::multi_download()`](https://rdrr.io/pkg/curl/man/multi_download.html)

- resume:

  whether the downloads were made with `resume = TRUE`

- on_failure:

  what to do if any download failed: nothing (`"none"`, the default), or
  explain the failure with an `"error"` or a `"warning"`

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

With `on_failure = "error"` or `"warning"`, failed downloads are then
explained with an error or a warning from
[`download_failure()`](https://evolecolgroup.github.io/pastclim/dev/reference/download_failure.md),
which names the server, and says to try again later if the server may be
down (it gave no answer, answered with an error of its own, e.g. HTTP
503, or stopped answering during the transfer); an error of class
`pastclim_server_down` in that case.
