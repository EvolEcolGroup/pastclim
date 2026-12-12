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
  # ask the server for the headers only (httr is imported, as
  # download_chelsa() and download_chelsa_trace21k() check their urls here)
  hd <- httr::HEAD(url, httr::timeout(30))
  status <- hd$all_headers[[1]]$status
  if (verbose) {
    message("status is ", status)
  }
  return(status %in% c(HTTP_STATUS_OK, HTTP_STATUS_REDIRECT_SUCCESS))
}

#' Test whether multiple URLs are valid in parallel
#'
#' Checks a vector of URLs concurrently with HTTP HEAD requests using a
#' `curl` multi-handle pool, avoiding one round-trip per URL.
#' @param urls character vector of URLs to test
#' @param timeout per-request timeout in seconds
#' @returns logical vector of the same length as `urls`
#'
#' @keywords internal
urls_are_valid <- function(urls, timeout = 30) {
  n <- length(urls)
  if (n == 0L) {
    return(logical(0))
  }
  if (n == 1L) {
    return(url_is_valid(urls[1L]))
  }
  valid <- rep(FALSE, n)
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
        done = function(resp) {
          valid[idx] <<- resp$status_code %in% c(200L, 302L)
        },
        fail = function(msg) {
          valid[idx] <<- FALSE
        },
        pool = pool,
        handle = h
      )
    })
  }
  curl::multi_run(pool = pool)
  valid
}

#' Download a file, explaining failures to reach its server
#'
#' A wrapper around [curl::curl_download()]. If the server cannot be reached
#' (it does not accept the connection within `curl`'s 10 seconds, or its name
#' cannot be resolved), it stops with an error that says that the server may
#' be down and to try again later; for the WorldClim server
#' (`geodata.ucdavis.edu`), it adds WorldClim's own notice of the outage
#' (`https://www.worldclim.org/noservice.txt`), as `geodata` does. Other
#' errors (e.g. a file missing on the server) are raised unchanged.
#'
#' `curl` has no limit on the total time of a download (it only gives up on a
#' transfer slower than 1 byte per second for 10 minutes), so large files on
#' slow connections do not time out, and R's `timeout` option (used by
#' [utils::download.file()]) does not apply. Nothing is checked before the
#' download, so downloads that work make no extra request.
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
      # http errors come from a server that answered: raise them unchanged
      if (!inherits(e, "curl_error") ||
            inherits(e, "curl_error_http_returned_error")) {
        stop(e)
      }
      host <- curl::curl_parse_url(url)$host
      notice <- NULL
      # WorldClim announces its outages on a different server
      if (identical(host, "geodata.ucdavis.edu")) {
        notice <- tryCatch(
          rawToChar(curl::curl_fetch_memory(
            "https://www.worldclim.org/noservice.txt",
            handle = curl::new_handle(connecttimeout = 5, timeout = 10)
          )$content),
          error = function(e2) NULL
        )
      }
      stop(
        "the server ", host, " cannot be reached, so ", basename(url),
        " cannot be downloaded:\n", conditionMessage(e), "\n",
        if (!is.null(notice) && nzchar(trimws(notice))) {
          paste0("WorldClim says: ", trimws(notice), "\n")
        },
        "The server may be down at the moment: try again later.",
        call. = FALSE
      )
    }
  )
  invisible(destfile)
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
#' @param download_res the data frame returned by [curl::multi_download()]
#' @param resume whether the downloads were made with `resume = TRUE`
#' @returns a logical vector, `TRUE` for the downloads that failed
#'
#' @keywords internal
check_downloads <- function(download_res, resume = FALSE) {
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
  failed
}
