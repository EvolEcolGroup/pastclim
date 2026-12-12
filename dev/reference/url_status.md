# The http status of urls

Asks the server of each url for the headers of the file (HTTP HEAD
requests), concurrently with a `curl` multi-handle pool, avoiding one
round-trip per url. Redirects are not followed. A url whose server gives
no answer (its name cannot be resolved, it refuses the connection, or it
does not answer within `timeout` seconds) gets the status 0 and the
error of `curl`, as in the results of
[`curl::multi_download()`](https://rdrr.io/pkg/curl/man/multi_download.html);
no error is raised.

## Usage

``` r
url_status(urls, timeout = 30)
```

## Arguments

- urls:

  character vector of urls to check

- timeout:

  per-request timeout in seconds

## Value

a data frame with a row per url, and the columns `url`, `status_code` (0
if the server gave no answer) and `error` (the error of `curl`, `NA` if
the server answered)
