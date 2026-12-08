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
  expect_true(download_dataset("CHELSA_2.1_0.5m_vsi", bio_variables = "bio01"))
  # the VRT is rebuilt under its new name, pointing to the current server
  new_vrt <- file.path(get_data_path(), "CHELSA_2.1_0.5m_bio01_v1.1.0_vsi.vrt")
  expect_true(file.exists(new_vrt))
  expect_match(
    vrt_first_remote_source(new_vrt),
    "^https://os.unil.cloud.switch.ch/chelsa02/"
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

################################################################################
# clean up for the next test
unlink(data_path, recursive = TRUE)
