# Test whether multiple URLs are valid in parallel

Checks a vector of URLs concurrently with HTTP HEAD requests using a
`curl` multi-handle pool, avoiding one round-trip per URL.

## Usage

``` r
urls_are_valid(urls, timeout = 30)
```

## Arguments

- urls:

  character vector of URLs to test

- timeout:

  per-request timeout in seconds

## Value

logical vector of the same length as `urls`
