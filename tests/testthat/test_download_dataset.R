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

test_that("download_dataset", {
  expect_error(
    suppressMessages(download_dataset("Beyer")),
    "Invalid 'dataset',"
  )
  expect_error(
    download_dataset("Beyer2020",
      bio_variables = "foo"
    ),
    "^foo not available "
  )
  # only the unavailable variables are reported, once
  expect_error(
    download_dataset("Beyer2020",
      bio_variables = c("bio01", "foo", "bar")
    ),
    "^foo, bar not available for Beyer2020; available variables are"
  )
  # check that only the example climate is in the data directory
  example_filename <- getOption("pastclim.dataset_list")$file_name[
    getOption("pastclim.dataset_list")$dataset == "Example"
  ][1]
  expect_true(example_filename %in% list.files(get_data_path()))
  # expect no error as the dataset exists
  expect_error(download_dataset("Example"), NA)
})

test_that("download_dataset() rebuilds the VRTs of virtual CHELSA datasets", {
  skip_if_not_checking_urls()
  # a VRT built by pastclim 2.2.0, which points to a url that no longer exists
  old_vrt <- file.path(get_data_path(), "CHELSA_2.1_0.5m_bio01_v1.0.0_vsi.vrt")
  writeLines("<VRTDataset/>", old_vrt)
  # (skipping the test if the server of CHELSA does not respond)
  expect_true(skip_on_server_down(
    download_dataset("CHELSA_2.1_0.5m_vsi", bio_variables = "bio01")
  ))
  # the VRT is rebuilt under its new name, pointing to the current server
  new_vrt <- file.path(get_data_path(), "CHELSA_2.1_0.5m_bio01_v1.2.0_vsi.vrt")
  expect_true(file.exists(new_vrt))
  expect_match(
    vrt_first_remote_source(new_vrt),
    "^https://zhc-c.s3.cloud.switch.ch/chelsa02/"
  )
  # and the old one is obsolete
  expect_true(clean_data_path(ask = FALSE))
  expect_false(file.exists(old_vrt))
  expect_true(file.exists(new_vrt))
})

test_that("download_worldclim_future names monthly VRTs correctly", {
  # build a tiny 12-band GeoTIFF locally to mock curl::curl_download offline
  mock_tif <- function(url, destfile, quiet = FALSE, ...) {
    r <- terra::rast(nrows = 2, ncols = 2, nlyrs = 12, vals = seq_len(48))
    terra::writeRaster(r, destfile, overwrite = TRUE)
    destfile
  }
  testthat::local_mocked_bindings(
    curl_download = mock_tif,
    .package = "curl"
  )
  ds <- "WorldClim_2.1_HadGEM3-GC31-LL_ssp245_10m"
  expect_true(download_dataset(ds, bio_variables = "temperature_min_01"))
  expected_vrt <- file.path(
    get_data_path(),
    paste0(ds, "_temperature_min_01_v2.0.0.vrt")
  )
  expect_true(file.exists(expected_vrt))
  expect_true(file.exists(
    file.path(get_data_path(), paste0(ds, "_temperature_min_12_v2.0.0.vrt"))
  ))
  # misnamed VRTs (e.g. _0101_) must not be created
  expect_false(file.exists(
    file.path(get_data_path(), paste0(ds, "_0101_v2.0.0.vrt"))
  ))
})

test_that("download_worldclim_present detects incomplete zip archives", {
  # mock download and unzip to simulate a zip with only 2 of 19 bioclim files
  testthat::local_mocked_bindings(
    curl_download = function(url, destfile, quiet = FALSE, ...) {
      writeLines("dummy", destfile)
      destfile
    },
    .package = "curl"
  )
  testthat::local_mocked_bindings(
    unzip = function(zipfile, list = FALSE, ...) {
      data.frame(Name = c("wc2.1_10m_bio_1.tif", "wc2.1_10m_bio_2.tif"))
    },
    .package = "utils"
  )
  expect_error(
    download_dataset("WorldClim_2.1_10m", bio_variables = "bio01"),
    "some files are missing from the downloaded archive"
  )
})

test_that("download_dataset() explains failed downloads of CHELSA files", {
  chelsa_dir <- file.path(get_data_path(), "chelsa_2.1")
  # the server stops answering after part of the file was written
  local_mocked_bindings(
    multi_download = function(urls, destfiles, ...) {
      writeLines("partial", destfiles)
      data.frame(
        success = FALSE, status_code = 200, url = urls,
        error = "Timeout was reached [zhc-c.s3.cloud.switch.ch]",
        destfile = destfiles
      )
    },
    .package = "curl"
  )
  expect_error(
    download_dataset("CHELSA_2.1_0.5m", bio_variables = "bio01"),
    paste0(
      "the server zhc-c.s3.cloud.switch.ch stopped answering, so ",
      "CHELSA_bio01_.*\\.tif cannot be downloaded:\nTimeout was reached",
      ".*try again later"
    ),
    class = "pastclim_server_down"
  )
  # the partial file is kept, to be resumed, but no VRT is built
  partial_file <- list.files(chelsa_dir, full.names = TRUE)
  expect_length(partial_file, 1)
  expect_false(file.exists(file.path(
    get_data_path(), get_var_meta("bio01", "CHELSA_2.1_0.5m")$file_name
  )))
  unlink(partial_file)

  # the server of CHELSA-TraCE21k answers with an error page, which curl
  # appends to the file
  local_mocked_bindings(
    multi_download = function(urls, destfiles, ...) {
      for (destfile in destfiles) {
        cat("<html>503 Service Unavailable</html>", file = destfile,
            append = TRUE)
      }
      data.frame(
        success = TRUE, status_code = 503, url = urls, error = NA,
        destfile = destfiles
      )
    },
    .package = "curl"
  )
  trace_vrt <- file.path(get_data_path(), "trace21k_bio01.vrt")
  expect_error(
    download_chelsa_trace21k(
      "CHELSA_trace21k_1.0_0.5m",
      bio_var = "bio01", filename = trace_vrt, time_bp = c(-100, 0)
    ),
    paste0(
      "the server os.zhdk.cloud.switch.ch answered with an error \\(HTTP ",
      "status 503\\), so CHELSA_TraCE21k_bio01_.*\\.tif \\(and 1 other ",
      "file\\) cannot be downloaded.*try again later"
    ),
    class = "pastclim_server_down"
  )
  # the error pages are removed, and no VRT is built
  expect_length(list.files(chelsa_dir), 0)
  expect_false(file.exists(trace_vrt))
})

test_that("download_dataset() explains virtual datasets whose server is down", {
  # remove the VRTs that other tests may have built, so that they are built
  # again
  vrt_files <- file.path(get_data_path(), c(
    get_var_meta("bio01", "CHELSA_2.1_0.5m_vsi")$file_name,
    get_var_meta("bio01", "CHELSA_trace21k_1.0_0.5m_vsi")$file_name
  ))
  unlink(vrt_files)
  # the server of CHELSA answers with an error of its own
  local_mocked_bindings(
    url_status = function(urls, ...) {
      data.frame(url = urls, status_code = 503L, error = NA)
    }
  )
  expect_error(
    download_dataset("CHELSA_2.1_0.5m_vsi", bio_variables = "bio01"),
    paste0(
      "the server zhc-c.s3.cloud.switch.ch answered with an error \\(HTTP ",
      "status 503\\), so CHELSA_bio01_.*\\.tif cannot be read.*try again later"
    ),
    class = "pastclim_server_down"
  )
  # no VRT is built
  expect_false(file.exists(file.path(
    get_data_path(), get_var_meta("bio01", "CHELSA_2.1_0.5m_vsi")$file_name
  )))
  # the server of CHELSA-TraCE21k cannot be reached
  local_mocked_bindings(
    url_status = function(urls, ...) {
      data.frame(
        url = urls, status_code = 0L,
        error = "Could not resolve host: os.zhdk.cloud.switch.ch"
      )
    }
  )
  expect_error(
    download_dataset("CHELSA_trace21k_1.0_0.5m_vsi", bio_variables = "bio01"),
    paste0(
      "the server os.zhdk.cloud.switch.ch cannot be reached, so ",
      "CHELSA_TraCE21k_bio01_.*\\.tif \\(and 220 other files\\) cannot be ",
      "read:\nCould not resolve host.*try again later"
    ),
    class = "pastclim_server_down"
  )
  expect_false(file.exists(file.path(
    get_data_path(),
    get_var_meta("bio01", "CHELSA_trace21k_1.0_0.5m_vsi")$file_name
  )))
})

################################################################################
# clean up for the next test
unlink(data_path, recursive = TRUE)
