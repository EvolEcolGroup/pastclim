# set up data path for this test
data_path <- file.path(tempdir(), "pastclim_data")
# it should not exist, but remove it just in case
unlink(data_path, recursive = TRUE)
# set data path
set_data_path(
  path_to_nc = data_path,
  ask = FALSE,
  write_config = FALSE,
  copy_example = TRUE
)
################################################################################

test_that("download_paleoclim stops if the download fails", {
  # this masks curl::multi_download to simulate a failed download (a network
  # error, status 0), with the columns of the data frame it returns
  local_mocked_bindings(
    multi_download = function(urls, destfiles, ...) {
      data.frame(
        success = c(FALSE, rep(TRUE, length(urls) - 1)),
        status_code = c(0, rep(200, length(urls) - 1)),
        url = urls,
        error = c(
          "Failed to connect to sdmtoolbox.org port 80",
          rep(NA, length(urls) - 1)
        ),
        destfile = destfiles
      )
    },
    .package = "curl"
  )
  dataset <- "paleoclim_1.0_10m"
  # the error names the server, and says to try again later
  expect_error(
    download_paleoclim(
      # here using the masked multi_download function
      dataset = dataset, bio_var = "bio01",
      filename = file.path(
        get_data_path(),
        get_var_meta("bio01", dataset)$file_name
      )
    ),
    paste0(
      "the server sdmtoolbox.org cannot be reached, so ",
      "CHELSA_cur_V1_2B_r10m.zip cannot be downloaded:\n",
      "Failed to connect.*try again later"
    ),
    class = "pastclim_server_down"
  )
})

test_that("download_paleoclim removes the error pages of the server", {
  # the server answers with an error page (503, Service Unavailable), which
  # curl saves as the file
  local_mocked_bindings(
    multi_download = function(urls, destfiles, ...) {
      for (destfile in destfiles) {
        writeLines("<html>503 Service Unavailable</html>", destfile)
      }
      data.frame(
        success = TRUE, status_code = 503, url = urls, error = NA,
        destfile = destfiles
      )
    },
    .package = "curl"
  )
  dataset <- "paleoclim_1.0_10m"
  expect_error(
    download_paleoclim(
      dataset = dataset, bio_var = "bio01",
      filename = file.path(
        get_data_path(),
        get_var_meta("bio01", dataset)$file_name
      )
    ),
    paste0(
      "the server sdmtoolbox.org answered with an error \\(HTTP status ",
      "503\\), so CHELSA_cur_V1_2B_r10m.zip \\(and 8 other files\\) ",
      "cannot be downloaded.*try again later"
    ),
    class = "pastclim_server_down"
  )
  # no error page is left, to be taken for the data
  expect_length(list.files(file.path(get_data_path(), "paleoclim_1.0")), 0)
})

################################################################################
# clean up for the next test
unlink(data_path, recursive = TRUE)
