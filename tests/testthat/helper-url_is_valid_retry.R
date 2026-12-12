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

# Check a url with url_status(), retrying before giving up.
#
# The servers of the datasets (HYDE, PaleoClim, CHELSA, WorldClim) sometimes
# fail to answer a request, either with a status that is not valid or with an
# error such as a connection timeout. To avoid failing the tests of the file
# names for a server hiccup, each url is tried up to `tries` times, `wait`
# seconds apart.
#
# A server that does not respond is down, not moved (e.g. geodata.ucdavis.edu
# for WorldClim for days in December 2026, and sdmtoolbox.org for PaleoClim
# for a few minutes on 12 December 2026): if the server gives no answer, the
# test is skipped at once (each attempt can take 30 s); if it answers with an
# error of its own (HTTP 5xx, 408 or 429, see server_is_down()), it is
# skipped after the last attempt. Any other answer (e.g. 404) means that the
# file is not where pastclim looks for it: FALSE is returned, so that the
# test fails, as files that have moved must be found.
url_is_valid_retry <- function(url, tries = 3, wait = 5) {
  for (i in seq_len(tries)) {
    # the http status of the url (0 if the server gave no answer)
    status <- url_status(url)
    if (status$status_code %in% c(200, 302)) {
      return(TRUE)
    }
    # a server that gives no answer: skip without trying again
    if (status$status_code == 0) {
      skip_if_server_down(status)
    }
    # wait before the next attempt (but not after the last one)
    if (i < tries) {
      Sys.sleep(wait)
    }
  }
  # a server that still answers with an error of its own is down
  skip_if_server_down(status)
  FALSE
}

# Skip the test if the server of a url does not respond.
#
# `url` is a url, or its row of url_status(). The server does not respond if
# it gives no answer (its name cannot be resolved, it refuses the connection,
# or it times out) or answers with an error of its own (see server_is_down());
# the test is then skipped, with a message that names the server. A server
# that answers otherwise, even with an error such as 404, is up.
skip_if_server_down <- function(url) {
  status <- if (is.data.frame(url)) url else url_status(url)
  if (server_is_down(status$status_code)) {
    reason <- if (is.na(status$error)) {
      paste("HTTP status", status$status_code)
    } else {
      status$error
    }
    testthat::skip(paste0(
      "the server ", curl::curl_parse_url(status$url)$host,
      " is not responding (", reason, "), so it is not checked"
    ))
  }
  invisible(TRUE)
}

# Evaluate code that uses a live server, skipping the test if the server does
# not respond.
#
# The functions of pastclim that download or read remote files raise an
# error of class `pastclim_server_down` (see download_failure()), with the
# field `host`, when a server does not respond: the test is then skipped,
# with a message that names the server. Any other error (e.g. a file that has
# moved) is raised, so that the test fails.
skip_on_server_down <- function(code) {
  tryCatch(code, pastclim_server_down = function(e) {
    testthat::skip(paste0(
      "the server ", e$host, " is not responding, so it is not checked:\n",
      conditionMessage(e)
    ))
  })
}
