#' Test whether a URL is valid
#'
#' This function check that a URL points to a real file
#' @param url the url to test
#' @param verbose whether the status code should be outputted as a message
#' @returns boolean on whether the file exists
#'
#' @keywords internal
url_is_valid <- function(url, verbose = FALSE) {
  HTTP_STATUS_OK <- 200
  HTTP_STATUS_REDIRECT_SUCCESS <- 302
  # ask the server for the headers only (pastclim itself now checks urls with
  # url_status(), which also reports servers that give no answer)
  hd <- httr::HEAD(url, httr::timeout(30))
  status <- hd$all_headers[[1]]$status
  if (verbose) {
    message("status is ", status)
  }
  return(status %in% c(HTTP_STATUS_OK, HTTP_STATUS_REDIRECT_SUCCESS))
}

#' The http status of urls
#'
#' Asks the server of each url for the headers of the file (HTTP HEAD
#' requests), concurrently with a `curl` multi-handle pool, avoiding one
#' round-trip per url. Redirects are not followed. A url whose server gives no
#' answer (its name cannot be resolved, it refuses the connection, or it does
#' not answer within `timeout` seconds) gets the status 0 and the error of
#' `curl`, as in the results of [curl::multi_download()]; no error is raised.
#'
#' @param urls character vector of urls to check
#' @param timeout per-request timeout in seconds
#' @returns a data frame with a row per url, and the columns `url`,
#'   `status_code` (0 if the server gave no answer) and `error` (the error of
#'   `curl`, `NA` if the server answered)
#'
#' @keywords internal
url_status <- function(urls, timeout = 30) {
  n <- length(urls)
  status <- data.frame(
    url = urls,
    status_code = integer(n),
    error = rep(NA_character_, n)
  )
  if (n == 0L) {
    return(status)
  }
  pool <- curl::new_pool(total_con = 20L, host_con = 10L)
  for (i in seq_len(n)) {
    local({
      idx <- i
      h <- curl::new_handle(
        nobody = TRUE,
        followlocation = FALSE,
        connecttimeout = timeout,
        timeout = timeout
      )
      curl::curl_fetch_multi(
        url = urls[idx],
        # the server answered: keep its http status
        done = function(resp) {
          status$status_code[idx] <<- resp$status_code
        },
        # no answer: keep the error of curl (the status stays 0)
        fail = function(msg) {
          status$error[idx] <<- msg
        },
        pool = pool,
        handle = h
      )
    })
  }
  curl::multi_run(pool = pool)
  status
}

#' Check that remote files can be reached, explaining those that cannot
#'
#' Checks the urls with [url_status()]: a url is valid if its server answers
#' with HTTP 200, or with a redirect (302). If any url is not valid, it stops
#' with the error of [download_failure()], which names the server, and says
#' to try again later if the server may be down (an error of class
#' `pastclim_server_down`), or gives the http status and the url (e.g. 404,
#' the file has moved).
#'
#' @param urls character vector of urls to check
#' @param timeout per-request timeout in seconds
#' @returns `TRUE`, invisibly, if all urls are valid
#'
#' @keywords internal
check_urls <- function(urls, timeout = 30) {
  status <- url_status(urls, timeout = timeout)
  # valid urls answer with the file, or a redirect to it
  invalid <- !status$status_code %in% c(200L, 302L)
  if (any(invalid)) {
    stop(download_failure(
      url = status$url[invalid],
      status_code = status$status_code[invalid],
      error = status$error[invalid],
      action = "read"
    ))
  }
  invisible(TRUE)
}

#' Download a file, explaining failures to reach its server
#'
#' A wrapper around [curl::curl_download()]. If the server does not respond
#' (it does not accept the connection within `curl`'s 10 seconds, or its name
#' cannot be resolved), or answers with an error of its own (e.g. HTTP 503,
#' "Service Unavailable"; see [server_is_down()]), it stops with the error of
#' [download_failure()], which names the server and says that it may be down
#' and to try again later; for the WorldClim server (`geodata.ucdavis.edu`),
#' it adds WorldClim's own notice of the outage. Other errors (e.g. a file
#' missing on the server, HTTP 404) are raised unchanged.
#'
#' `curl` has no limit on the total time of a download (it only gives up on a
#' transfer slower than 1 byte per second for 10 minutes), so large files on
#' slow connections do not time out, and R's `timeout` option (used by
#' [utils::download.file()]) does not apply. Nothing is checked before the
#' download, so downloads that work make no extra request. A download that
#' fails leaves no file behind: [curl::curl_download()] writes to a temporary
#' file, which it renames to `destfile` only when the download is complete.
#'
#' @param url the url of the file
#' @param destfile the path of the downloaded file
#' @param quiet whether to hide the progress of the download
#' @returns `destfile`, invisibly
#'
#' @keywords internal
download_or_explain <- function(url, destfile, quiet = FALSE) {
  tryCatch(
    curl::curl_download(url, destfile = destfile, quiet = quiet),
    error = function(e) {
      # errors that do not come from curl (e.g. the file cannot be written):
      # raise them unchanged
      if (!inherits(e, "curl_error")) {
        stop(e)
      }
      if (inherits(e, "curl_error_http_returned_error")) {
        # the server answered with an error: get its http status from the
        # message of curl ("The requested URL returned error: 503")
        status_code <- as.integer(regmatches(
          conditionMessage(e),
          regexec("returned error: ([0-9]{3})", conditionMessage(e))
        )[[1]][2])
        # an answer of a server that works (e.g. 404, the file is missing) is
        # raised unchanged; an error of the server itself is explained
        if (!server_is_down(status_code)) {
          stop(e)
        }
        stop(download_failure(url, status_code = status_code))
      }
      # any other error of curl: the server did not answer
      stop(download_failure(url, status_code = 0, error = conditionMessage(e)))
    }
  )
  invisible(destfile)
}

#' Whether the status of a request means that its server is down
#'
#' A server that gives no answer (status 0, as [curl::multi_download()]
#' reports it), or answers with an error of its own (HTTP 5xx, e.g. 503,
#' "Service Unavailable"), a timeout (408) or too many requests (429), may be
#' down or overloaded, and a later request may work. Any other status (e.g.
#' 404, "Not Found") is the answer of a server that works.
#'
#' @param status_code the http status of the requests (0 for no answer)
#' @returns a logical vector, `TRUE` for the requests whose server may be down
#'
#' @keywords internal
server_is_down <- function(status_code) {
  status_code %in% c(0, 408, 429) | status_code %in% 500:599
}

#' Explain why files cannot be downloaded from their server
#'
#' Builds the condition (an error or a warning) for files that could not be
#' downloaded (or read), from the results of their requests.
#'
#' If the server may be down (it gave no answer, answered with an error of its
#' own, see [server_is_down()], or stopped answering during the transfer, with
#' an error of `curl`), the message names the server, gives the error of
#' `curl` or the http status, and says to try again later; for the
#' WorldClim server (`geodata.ucdavis.edu`), it adds WorldClim's own notice of
#' the outage (`https://www.worldclim.org/noservice.txt`), as `geodata` does.
#' The condition then has the class `pastclim_server_down`. Any other answer
#' (e.g. HTTP 404, the file is not on the server) gives a message with the
#' http status and the url, which does not suggest to try again.
#'
#' Only one failure is explained (one of a server that may be down, if there
#' is one), with the number of the other files that failed. The condition
#' has the field `host`, the server of that failure.
#'
#' @param url the urls of the files that failed
#' @param status_code their http status (0 if the server gave no answer)
#' @param error the error of `curl` for each url (`NA` if the request
#'   completed)
#' @param type the type of condition, `"error"` or `"warning"`
#' @param action what could not be done with the files (e.g. `"downloaded"`)
#' @returns a condition, to be raised with [stop()] or [warning()]
#'
#' @keywords internal
download_failure <- function(url, status_code, error = NA_character_,
                             type = c("error", "warning"),
                             action = "downloaded") {
  type <- match.arg(type)
  # one error of curl per url (NA if the request completed)
  if (is.null(error)) {
    error <- NA_character_
  }
  error <- rep_len(error, length(url))
  # the server may be down if it gave no answer, answered with an error of its
  # own, or stopped answering during the transfer (an error of curl)
  down <- server_is_down(status_code) | !is.na(error)
  # explain a failure of a server that may be down, if there is one
  first <- if (any(down)) which(down)[1] else 1L
  parsed_url <- curl::curl_parse_url(url[first])
  host <- parsed_url$host
  # the name of the file (without the query of the url, e.g. "?download=1"),
  # and the number of the other files that failed
  files <- basename(parsed_url$path)
  if (length(url) > 1) {
    files <- paste0(
      files, " (and ", length(url) - 1,
      ngettext(length(url) - 1, " other file)", " other files)")
    )
  }
  if (down[first]) {
    # WorldClim announces its outages on a different server
    notice <- NULL
    if (identical(host, "geodata.ucdavis.edu")) {
      notice <- tryCatch(
        rawToChar(curl::curl_fetch_memory(
          "https://www.worldclim.org/noservice.txt",
          handle = curl::new_handle(connecttimeout = 5, timeout = 10)
        )$content),
        error = function(e2) NULL
      )
    }
    msg <- paste0(
      if (status_code[first] == 0 || !is.na(error[first])) {
        # no answer, or no more answers during the transfer, with the error of
        # curl
        paste0(
          "the server ", host,
          ifelse(
            status_code[first] == 0, " cannot be reached", " stopped answering"
          ),
          ", so ", files, " cannot be ", action,
          if (!is.na(error[first])) paste0(":\n", error[first]) else ".",
          "\n"
        )
      } else {
        # an error of the server itself
        paste0(
          "the server ", host, " answered with an error (HTTP status ",
          status_code[first], "), so ", files, " cannot be ", action, ".\n"
        )
      },
      if (!is.null(notice) && nzchar(trimws(notice))) {
        paste0("WorldClim says: ", trimws(notice), "\n")
      },
      "The server may be down at the moment: try again later."
    )
  } else {
    # the server works, but the file is not available (e.g. it has moved)
    msg <- paste0(
      files, " cannot be ", action, ": the server ", host,
      " answered with HTTP status ", status_code[first], " for ",
      url[first],
      if (status_code[first] %in% c(404, 410)) {
        " (the file is not on the server: it may have moved)"
      }
    )
  }
  structure(
    class = c(if (down[first]) "pastclim_server_down", type, "condition"),
    list(message = msg, call = NULL, host = host)
  )
}

#' Check the downloads of [curl::multi_download()], and remove bad files
#'
#' [curl::multi_download()] reports `success = TRUE` whenever a request
#' completes, whatever its HTTP status: an error page from the server (e.g.
#' HTTP 503, "Service Unavailable") is then saved as the file. A download is
#' good only if it completed with HTTP 200 or, for downloads made with
#' `resume = TRUE`, 206 (the rest of a partial file) or 416 (the file was
#' already complete), as the help page of [curl::multi_download()] explains.
#'
#' The file of a failed download is removed, so that it is not taken for the
#' data later. There are two exceptions: a request that got no answer from
#' the server (status 0, e.g. the server could not be reached), as curl then
#' never writes to the file, which keeps what it held before (e.g. an earlier
#' complete download); and a partial file that can still be resumed
#' (`resume = TRUE`, the request did not complete, and the server did not
#' answer with an error).
#'
#' With `on_failure = "error"` or `"warning"`, failed downloads are then
#' explained with an error or a warning from [download_failure()], which
#' names the server, and says to try again later if the server may be down
#' (it gave no answer, answered with an error of its own, e.g. HTTP 503, or
#' stopped answering during the transfer); an error of class
#' `pastclim_server_down` in that case.
#'
#' @param download_res the data frame returned by [curl::multi_download()]
#' @param resume whether the downloads were made with `resume = TRUE`
#' @param on_failure what to do if any download failed: nothing (`"none"`,
#'   the default), or explain the failure with an `"error"` or a `"warning"`
#' @returns a logical vector, `TRUE` for the downloads that failed
#'
#' @keywords internal
check_downloads <- function(download_res, resume = FALSE,
                            on_failure = c("none", "error", "warning")) {
  on_failure <- match.arg(on_failure)
  # http status codes of a good download
  ok_codes <- if (resume) c(200, 206, 416) else 200
  # requests that completed (FALSE for a network error, NA if interrupted)
  completed <- download_res$success %in% TRUE
  ok_status <- download_res$status_code %in% ok_codes
  failed <- !completed | !ok_status
  # requests that got an answer (status 0: no answer, e.g. the server could
  # not be reached; curl then never writes to the file, which keeps what it
  # held before, e.g. an earlier complete download)
  answered <- !is.na(download_res$status_code) & download_res$status_code > 0
  # an answer with a bad status, complete or not: the file holds (or ends
  # with) the error page of the server, or part of it; an incomplete request
  # with a good status: the file is truncated, and can be kept only if the
  # download can be resumed
  to_remove <- download_res$destfile[
    answered & (!ok_status | (!completed & !resume))
  ]
  file.remove(to_remove[file.exists(to_remove)])
  # explain the failures, naming their server (and whether it may be down)
  if (any(failed) && on_failure != "none") {
    explained <- download_failure(
      url = download_res$url[failed],
      status_code = download_res$status_code[failed],
      error = download_res$error[failed],
      type = on_failure
    )
    if (on_failure == "error") {
      stop(explained)
    } else {
      warning(explained)
    }
  }
  failed
}
