# Check that remote files can be reached, explaining those that cannot

Checks the urls with
[`url_status()`](https://evolecolgroup.github.io/pastclim/dev/reference/url_status.md):
a url is valid if its server answers with HTTP 200, or with a redirect
(302). If any url is not valid, it stops with the error of
[`download_failure()`](https://evolecolgroup.github.io/pastclim/dev/reference/download_failure.md),
which names the server, and says to try again later if the server may be
down (an error of class `pastclim_server_down`), or gives the http
status and the url (e.g. 404, the file has moved).

## Usage

``` r
check_urls(urls, timeout = 30)
```

## Arguments

- urls:

  character vector of urls to check

- timeout:

  per-request timeout in seconds

## Value

`TRUE`, invisibly, if all urls are valid
