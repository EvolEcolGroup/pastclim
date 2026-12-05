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
