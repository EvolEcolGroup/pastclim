# Explain why files cannot be downloaded from their server

Builds the condition (an error or a warning) for files that could not be
downloaded (or read), from the results of their requests.

## Usage

``` r
download_failure(
  url,
  status_code,
  error = NA_character_,
  type = c("error", "warning"),
  action = "downloaded"
)
```

## Arguments

- url:

  the urls of the files that failed

- status_code:

  their http status (0 if the server gave no answer)

- error:

  the error of `curl` for each url (`NA` if the request completed)

- type:

  the type of condition, `"error"` or `"warning"`

- action:

  what could not be done with the files (e.g. `"downloaded"`)

## Value

a condition, to be raised with
[`stop()`](https://rdrr.io/r/base/stop.html) or
[`warning()`](https://rdrr.io/r/base/warning.html)

## Details

If the server may be down (it gave no answer, answered with an error of
its own, see
[`server_is_down()`](https://evolecolgroup.github.io/pastclim/dev/reference/server_is_down.md),
or stopped answering during the transfer, with an error of `curl`), the
message names the server, gives the error of `curl` or the http status,
and says to try again later; for the WorldClim server
(`geodata.ucdavis.edu`), it adds WorldClim's own notice of the outage
(`https://www.worldclim.org/noservice.txt`), as `geodata` does. The
condition then has the class `pastclim_server_down`. Any other answer
(e.g. HTTP 404, the file is not on the server) gives a message with the
http status and the url, which does not suggest to try again.

Only one failure is explained (one of a server that may be down, if
there is one), with the number of the other files that failed. The
condition has the field `host`, the server of that failure.
