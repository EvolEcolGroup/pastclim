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
  expect_error(
    download_or_explain("https://example.org/a.zip", dest),
    paste0(
      "the server example.org cannot be reached, so a.zip.*",
      "Timeout was reached.*try again later"
    )
  )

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
    "pastclim-test.invalid cannot be reached",
    class = "skip"
  )
})
