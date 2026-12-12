# a curl error of a given class, as raised by curl::curl_download()
curl_error <- function(class, message) {
  structure(
    class = c(class, "curl_error", "error", "condition"),
    list(message = message, call = NULL)
  )
}

test_that("download_or_explain() explains servers that cannot be reached", {
  dest <- tempfile()
  # a download that works returns the destination
  testthat::local_mocked_bindings(
    curl_download = function(url, destfile, quiet = TRUE, ...) {
      writeLines("data", destfile)
      destfile
    },
    .package = "curl"
  )
  expect_identical(download_or_explain("https://example.org/a.zip", dest), dest)
  expect_true(file.exists(dest))

  # a server that does not answer
  testthat::local_mocked_bindings(
    curl_download = function(url, destfile, quiet = TRUE, ...) {
      stop(curl_error(
        "curl_error_operation_timedout",
        "Timeout was reached [example.org]"
      ))
    },
    .package = "curl"
  )
  err <- expect_error(
    download_or_explain("https://example.org/a.zip", dest),
    paste0(
      "the server example.org cannot be reached, so a.zip.*",
      "Timeout was reached.*try again later"
    ),
    class = "pastclim_server_down"
  )
  # the error names the server, so that tests can skip it
  expect_identical(err$host, "example.org")

  # for WorldClim, its notice of the outage is added
  testthat::local_mocked_bindings(
    curl_fetch_memory = function(url, ...) {
      list(content = charToRaw("The geodata server is out of service."))
    },
    .package = "curl"
  )
  expect_error(
    download_or_explain(
      "https://geodata.ucdavis.edu/climate/worldclim/2_1/base/x.zip", dest
    ),
    "WorldClim says: The geodata server is out of service.*try again later"
  )
  # if the notice cannot be read either, the error is given without it
  testthat::local_mocked_bindings(
    curl_fetch_memory = function(url, ...) stop("no connection"),
    .package = "curl"
  )
  err <- expect_error(
    download_or_explain(
      "https://geodata.ucdavis.edu/climate/worldclim/2_1/base/x.zip", dest
    ),
    "geodata.ucdavis.edu cannot be reached"
  )
  expect_no_match(conditionMessage(err), "WorldClim says")

  # a server that answers with an error gives the original error
  testthat::local_mocked_bindings(
    curl_download = function(url, destfile, quiet = TRUE, ...) {
      stop(curl_error(
        "curl_error_http_returned_error",
        "The requested URL returned error: 404"
      ))
    },
    .package = "curl"
  )
  expect_error(
    download_or_explain("https://example.org/a.zip", dest),
    "^The requested URL returned error: 404$"
  )
})

test_that("download_or_explain() explains servers that answer with an error", {
  dest <- tempfile()
  # the server answers with an error of its own (503, Service Unavailable),
  # which curl reports with this message
  testthat::local_mocked_bindings(
    curl_download = function(url, destfile, quiet = TRUE, ...) {
      stop(curl_error(
        "curl_error_http_returned_error",
        paste0(
          "HTTP response code said error [example.org]:\n",
          "The requested URL returned error: 503"
        )
      ))
    },
    .package = "curl"
  )
  err <- expect_error(
    download_or_explain("https://example.org/a.zip", dest),
    paste0(
      "the server example.org answered with an error \\(HTTP status 503\\), ",
      "so a.zip cannot be downloaded.*try again later"
    ),
    class = "pastclim_server_down"
  )
  expect_identical(err$host, "example.org")
  # no file is left behind
  expect_false(file.exists(dest))
})

test_that("server_is_down() tells servers that are down from missing files", {
  expect_identical(
    server_is_down(c(0, 200, 302, 403, 404, 408, 429, 500, 502, 503, 504)),
    c(TRUE, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE)
  )
})

test_that("download_failure() explains servers down and missing files", {
  # a server that gives no answer, for two files
  cnd <- download_failure(
    c("https://example.org/a.zip", "https://example.org/b.zip"),
    status_code = c(0, 0),
    error = "Timeout was reached [example.org]"
  )
  expect_s3_class(
    cnd, c("pastclim_server_down", "error", "condition"),
    exact = TRUE
  )
  expect_identical(cnd$host, "example.org")
  expect_match(
    conditionMessage(cnd),
    paste0(
      "^the server example.org cannot be reached, so a.zip \\(and 1 other ",
      "file\\) cannot be downloaded:\nTimeout was reached \\[example.org\\]\n",
      "The server may be down at the moment: try again later.$"
    )
  )
  # a missing file and an error of the server: the error of the server is
  # explained, here as a warning
  cnd <- download_failure(
    c("https://example.org/a.zip", "https://other.org/b.zip"),
    status_code = c(404, 503),
    type = "warning"
  )
  expect_s3_class(
    cnd, c("pastclim_server_down", "warning", "condition"),
    exact = TRUE
  )
  expect_identical(cnd$host, "other.org")
  expect_match(
    conditionMessage(cnd),
    paste0(
      "^the server other.org answered with an error \\(HTTP status 503\\), ",
      "so b.zip \\(and 1 other file\\) cannot be downloaded.\n",
      "The server may be down at the moment: try again later.$"
    )
  )
  # a missing file alone: the server works, so it is not down, and the url
  # is given (the name of the file without the query)
  url <- "https://example.org/records/1/files/a.nc?download=1"
  cnd <- download_failure(url, status_code = 404)
  expect_s3_class(cnd, c("error", "condition"), exact = TRUE)
  expect_identical(
    conditionMessage(cnd),
    paste0(
      "a.nc cannot be downloaded: the server example.org answered with ",
      "HTTP status 404 for ", url,
      " (the file is not on the server: it may have moved)"
    )
  )
})

test_that("url checks skip servers that are down, but not moved files", {
  skip_if_not_checking_urls()
  # a file missing from a server that answers still fails the check
  expect_false(url_is_valid_retry(
    "https://zenodo.org/records/23208896/files/no_such_file.nc",
    tries = 1
  ))
  # a server that cannot be reached skips the test that checks it
  expect_condition(
    url_is_valid_retry("https://pastclim-test.invalid/file.zip", tries = 1),
    "the server pastclim-test.invalid is not responding",
    class = "skip"
  )
})

test_that("url checks skip servers that answer with errors of their own", {
  # url_status() is mocked, so that no request is made
  local_mocked_bindings(
    url_status = function(urls, ...) {
      data.frame(url = urls, status_code = 503L, error = NA)
    }
  )
  expect_condition(
    url_is_valid_retry("https://example.org/a.zip", tries = 2, wait = 0),
    "the server example.org is not responding \\(HTTP status 503\\)",
    class = "skip"
  )
  # a server that gives no answer is skipped without trying again
  n_requests <- 0
  local_mocked_bindings(
    url_status = function(urls, ...) {
      n_requests <<- n_requests + 1
      data.frame(url = urls, status_code = 0L, error = "Timeout was reached")
    }
  )
  expect_condition(
    url_is_valid_retry("https://example.org/a.zip", tries = 3, wait = 0),
    "the server example.org is not responding \\(Timeout was reached\\)",
    class = "skip"
  )
  expect_identical(n_requests, 1)
  # a file that is not on the server fails the check, after all the attempts
  n_requests <- 0
  local_mocked_bindings(
    url_status = function(urls, ...) {
      n_requests <<- n_requests + 1
      data.frame(url = urls, status_code = 404L, error = NA)
    }
  )
  expect_false(
    url_is_valid_retry("https://example.org/a.zip", tries = 2, wait = 0)
  )
  expect_identical(n_requests, 2)
  # the errors of pastclim for a server that is down skip the test; other
  # errors are raised
  expect_condition(
    skip_on_server_down(stop(download_failure("https://example.org/a", 503))),
    "the server example.org is not responding",
    class = "skip"
  )
  expect_error(
    skip_on_server_down(stop(download_failure("https://example.org/a", 404))),
    "HTTP status 404"
  )
  expect_identical(skip_on_server_down(1 + 1), 2)
})

test_that("check_downloads catches http errors and removes their files", {
  files <- file.path(tempdir(), paste0("check_downloads_", 1:4, ".txt"))
  file.create(files)
  # a good download, an error page (503), a server that could not be reached
  # (status 0: curl never wrote to the file, e.g. an earlier good download,
  # which is kept), a download interrupted after the server answered
  download_res <- data.frame(
    success = c(TRUE, TRUE, FALSE, NA),
    status_code = c(200, 503, 0, 200),
    destfile = files
  )
  expect_identical(check_downloads(download_res), c(FALSE, TRUE, TRUE, TRUE))
  expect_identical(file.exists(files), c(TRUE, FALSE, TRUE, FALSE))
  # resumed downloads: 206 and 416 are good; a partial file left by a network
  # error is kept, to be resumed; an error page is removed
  file.create(files)
  download_res$success <- c(TRUE, TRUE, FALSE, TRUE)
  download_res$status_code <- c(206, 416, 0, 503)
  expect_identical(
    check_downloads(download_res, resume = TRUE),
    c(FALSE, FALSE, TRUE, TRUE)
  )
  expect_identical(file.exists(files), c(TRUE, TRUE, TRUE, FALSE))
  # a resumed download cut short after the server answered with an error
  # page: the file ends with part of the page, and is removed
  file.create(files[1])
  download_res <- data.frame(
    success = FALSE, status_code = 503, destfile = files[1]
  )
  expect_true(check_downloads(download_res, resume = TRUE))
  expect_false(file.exists(files[1]))
  unlink(files)
})

test_that("check_downloads explains failures, naming the server", {
  files <- file.path(tempdir(), paste0("check_downloads_", 1:2, ".txt"))
  # a good download, and a server that cannot be reached (curl writes no file)
  file.create(files[1])
  download_res <- data.frame(
    success = c(TRUE, FALSE),
    status_code = c(200, 0),
    url = c("https://example.org/a.nc", "https://example.org/b.nc"),
    error = c(NA, "Could not resolve host: example.org"),
    destfile = files
  )
  expect_error(
    check_downloads(download_res, on_failure = "error"),
    paste0(
      "the server example.org cannot be reached, so b.nc cannot be ",
      "downloaded:\nCould not resolve host: example.org.*try again later"
    ),
    class = "pastclim_server_down"
  )
  expect_true(file.exists(files[1]))
  # a server that stops answering during the transfer: the partial file is
  # removed all the same
  file.create(files)
  download_res$status_code <- c(200, 200)
  download_res$error <- c(NA, "Timeout was reached [example.org]")
  expect_error(
    check_downloads(download_res, on_failure = "error"),
    paste0(
      "the server example.org stopped answering, so b.nc cannot be ",
      "downloaded:\nTimeout was reached.*try again later"
    ),
    class = "pastclim_server_down"
  )
  expect_identical(file.exists(files), c(TRUE, FALSE))
  # an error page of the server (503), as a warning
  file.create(files)
  download_res$success <- c(TRUE, TRUE)
  download_res$status_code <- c(200, 503)
  download_res$error <- NA
  expect_warning(
    failed <- check_downloads(download_res, on_failure = "warning"),
    "the server example.org answered with an error \\(HTTP status 503\\)",
    class = "pastclim_server_down"
  )
  expect_identical(failed, c(FALSE, TRUE))
  expect_identical(file.exists(files), c(TRUE, FALSE))
  # a file missing from the server is not a server that is down
  file.create(files)
  download_res$status_code <- c(200, 404)
  err <- expect_error(
    check_downloads(download_res, on_failure = "error"),
    paste0(
      "b.nc cannot be downloaded: the server example.org answered with HTTP ",
      "status 404"
    )
  )
  expect_false(inherits(err, "pastclim_server_down"))
  unlink(files)
})

test_that("url_status reports servers that give no answer, without an error", {
  skip_on_cran()
  # nothing listens on port 9 of this machine, so the connection is refused
  status <- url_status(c("http://127.0.0.1:9/a.tif", "http://127.0.0.1:9/b"))
  expect_identical(names(status), c("url", "status_code", "error"))
  expect_identical(status$status_code, c(0L, 0L))
  expect_true(all(!is.na(status$error)))
  expect_identical(nrow(url_status(character(0))), 0L)
})

test_that("check_urls explains urls that cannot be reached", {
  urls <- c("https://example.org/a.tif", "https://example.org/b.tif")
  # all the files can be reached
  local_mocked_bindings(
    url_status = function(urls, ...) {
      data.frame(url = urls, status_code = c(200L, 302L), error = NA)
    }
  )
  expect_true(check_urls(urls))
  # the server does not answer
  local_mocked_bindings(
    url_status = function(urls, ...) {
      data.frame(
        url = urls, status_code = 0L,
        error = "Timeout was reached [example.org]"
      )
    }
  )
  expect_error(
    check_urls(urls),
    paste0(
      "the server example.org cannot be reached, so a.tif \\(and 1 other ",
      "file\\) cannot be read:\nTimeout was reached.*try again later"
    ),
    class = "pastclim_server_down"
  )
  # a file has moved
  local_mocked_bindings(
    url_status = function(urls, ...) {
      data.frame(url = urls, status_code = c(200L, 404L), error = NA)
    }
  )
  err <- expect_error(
    check_urls(urls),
    paste0(
      "b.tif cannot be read: the server example.org answered with HTTP ",
      "status 404 for https://example.org/b.tif"
    )
  )
  expect_false(inherits(err, "pastclim_server_down"))
})
