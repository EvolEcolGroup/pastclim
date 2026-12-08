# Skip live URL checks on CRAN, when offline, and on CI jobs that do not
# explicitly opt in via PASTCLIM_CHECK_URLS=true (so parallel R-CMD-check
# matrix jobs do not rate-limit remote dataset servers, #77). Locally, live URL
# checks run by default unless PASTCLIM_CHECK_URLS=false.
skip_if_not_checking_urls <- function() {
  testthat::skip_on_cran()
  testthat::skip_if_offline()
  on_ci <- identical(tolower(Sys.getenv("CI")), "true")
  check_urls <- tolower(Sys.getenv("PASTCLIM_CHECK_URLS"))
  if (on_ci && !identical(check_urls, "true")) {
    testthat::skip(
      "Skipping URL checks on CI (only run when PASTCLIM_CHECK_URLS=true)"
    )
  }
  if (identical(check_urls, "false")) {
    testthat::skip("Skipping URL checks (PASTCLIM_CHECK_URLS=false)")
  }
}

# Check a url with url_is_valid(), retrying before giving up.
#
# The servers of the datasets (HYDE, PaleoClim, CHELSA, WorldClim) sometimes
# fail to answer a request, either with a status that is not valid or with an
# error such as a connection timeout. To avoid failing the tests of the file
# names for a server hiccup, each url is tried up to `tries` times, `wait`
# seconds apart; an error counts as a failed attempt.
#
# A server that cannot be reached at all is down, not moved (e.g.
# geodata.ucdavis.edu for WorldClim for days in December 2026, which failed
# every check after about 100 s each): after a failed attempt, if the server
# does not answer, the test is skipped. A server that answers, even with an
# error such as 404, is checked as usual, so files that have moved still fail.
url_is_valid_retry <- function(url, tries = 3, wait = 5) {
  for (i in seq_len(tries)) {
    # an error (e.g. a timeout) is treated as an invalid answer
    valid <- tryCatch(url_is_valid(url), error = function(e) FALSE)
    if (isTRUE(valid)) {
      return(TRUE)
    }
    skip_if_server_down(url)
    # wait before the next attempt (but not after the last one)
    if (i < tries) {
      Sys.sleep(wait)
    }
  }
  FALSE
}

# Skip the test if the server of a url cannot be reached at all.
#
# The server's root is asked for its headers: any answer, even an error status,
# means that the server is up; a failure to connect (or to resolve its name)
# within `connecttimeout` seconds means that it is down.
skip_if_server_down <- function(url, connecttimeout = 10) {
  parsed <- curl::curl_parse_url(url)
  server_url <- paste0(parsed$scheme, "://", parsed$host, "/")
  reached <- tryCatch(
    {
      curl::curl_fetch_memory(
        server_url,
        handle = curl::new_handle(
          nobody = TRUE,
          connecttimeout = connecttimeout,
          timeout = 30
        )
      )
      TRUE
    },
    error = function(e) FALSE
  )
  if (!reached) {
    testthat::skip(paste0(
      "the server ", parsed$host, " cannot be reached (down?), so its urls ",
      "are not checked"
    ))
  }
  invisible(TRUE)
}
