# Whether the status of a request means that its server is down

A server that gives no answer (status 0, as
[`curl::multi_download()`](https://rdrr.io/pkg/curl/man/multi_download.html)
reports it), or answers with an error of its own (HTTP 5xx, e.g. 503,
"Service Unavailable"), a timeout (408) or too many requests (429), may
be down or overloaded, and a later request may work. Any other status
(e.g. 404, "Not Found") is the answer of a server that works.

## Usage

``` r
server_is_down(status_code)
```

## Arguments

- status_code:

  the http status of the requests (0 for no answer)

## Value

a logical vector, `TRUE` for the requests whose server may be down
