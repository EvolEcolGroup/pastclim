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

testthat::test_that("get land mask", {
  # get multiple times
  my_times <- c(-10000, 0)
  this_mask <- get_land_mask(time_bp = my_times, dataset = "Example")
  expect_true(terra::nlyr(this_mask) == 2)
  expect_true(all(time_bp(this_mask) == my_times))
  # get single time
  my_times <- c(-20000)
  this_mask <- get_land_mask(time_bp = my_times, dataset = "Example")
  expect_true(terra::nlyr(this_mask) == 1)
  expect_true(all(time_bp(this_mask) == my_times))
  # full series
  this_mask <- get_land_mask(dataset = "Example")
  expect_true(all(time_bp(this_mask) == get_time_bp_steps(dataset = "Example")))
  # land (1) is any biome other than water (negative or NA) and ice (28)
  biome <- terra::values(
    region_series(bio_variables = "biome", dataset = "Example")[[1]]
  )
  mask_values <- as.vector(terra::values(this_mask))
  # missing cells can be NaN or NA
  mask_values[is.na(mask_values)] <- NA_real_
  expect_identical(
    mask_values,
    as.vector(ifelse(biome >= 0 & biome != 28, 1, NA_real_))
  )
  # incorrect dataset
  expect_error(get_land_mask(dataset = "blah"), "this function only works")
})

testthat::test_that("choose_land_mask_var prefers bio01 then non-ratio vars", {
  expect_equal(
    choose_land_mask_var(c("bio15", "temperature_07", "bio01"), "Barreto2023"),
    "bio01"
  )
  expect_equal(
    choose_land_mask_var(c("bio15", "temperature_07"), "Barreto2023"),
    "temperature_07"
  )
  expect_equal(
    choose_land_mask_var(c("altitude", "bio03", "bio12"), "WorldClim_2.1_10m"),
    "bio12"
  )
  expect_equal(
    choose_land_mask_var("bio15", "Barreto2023"),
    "bio15"
  )
})

testthat::test_that("get_land_mask uses any downloaded var for Barreto2023", {
  r <- terra::rast(
    nrows = 2, ncols = 2, xmin = 0, xmax = 2, ymin = 0, ymax = 2, crs = "lonlat"
  )
  terra::values(r) <- c(15.2, NA, 0.0, -3.5)
  time_bp(r) <- -5000000
  sds_fake <- terra::sds(r)
  names(sds_fake) <- "temperature_07"

  requested_var <- NULL
  testthat::local_mocked_bindings(
    get_downloaded_datasets = function(...) {
      list(Barreto2023 = "temperature_07")
    },
    region_series = function(time_bp = NULL, bio_variables, dataset, ...) {
      requested_var <<- bio_variables
      sds_fake
    }
  )

  lm <- get_land_mask(time_bp = -5000000, dataset = "Barreto2023")
  expect_equal(requested_var, "temperature_07")
  expect_equal(as.numeric(terra::values(lm)), c(1, NA, 1, 1))
  expect_equal(names(lm), "land_mask_-5e+06")
})

testthat::test_that("get_land_mask gives clear errors when variables missing", {
  testthat::local_mocked_bindings(
    get_downloaded_datasets = function(...) list()
  )
  expect_error(
    get_land_mask(time_bp = -5000000, dataset = "Barreto2023"),
    "No variables for Barreto2023 have been downloaded yet.*land mask"
  )
  expect_error(
    get_land_mask(dataset = "Beyer2020"),
    "land mask for Beyer2020 is derived from the 'biome' variable"
  )
})

################################################################################
# clean up for the next test
unlink(data_path, recursive = TRUE)
