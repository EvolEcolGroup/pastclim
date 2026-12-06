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

testthat::test_that("get ice mask", {
  # get multiple times
  my_times <- c(-10000, 0)
  this_mask <- get_ice_mask(time_bp = my_times, dataset = "Example")
  expect_true(terra::nlyr(this_mask) == 2)
  expect_true(all(time_bp(this_mask) == my_times))
  # get single time
  my_times <- c(-20000)
  this_mask <- get_ice_mask(time_bp = my_times, dataset = "Example")
  expect_true(terra::nlyr(this_mask) == 1)
  expect_true(all(time_bp(this_mask) == my_times))
  # full series
  this_mask <- get_ice_mask(dataset = "Example")
  expect_true(all(time_bp(this_mask) == get_time_bp_steps(dataset = "Example")))
  # ice (1) is biome 28, everything else is NA
  biome <- terra::values(
    region_series(bio_variables = "biome", dataset = "Example")[[1]]
  )
  mask_values <- as.vector(terra::values(this_mask))
  # missing cells can be NaN or NA
  mask_values[is.na(mask_values)] <- NA_real_
  expect_identical(
    mask_values,
    as.vector(ifelse(biome == 28, 1, NA_real_))
  )
  # time_ce support (matching get_land_mask)
  my_times_ce <- c(-8050, 1950)
  this_mask_ce <- get_ice_mask(time_ce = my_times_ce, dataset = "Example")
  expect_true(terra::nlyr(this_mask_ce) == 2)
  expect_true(all(time_bp(this_mask_ce) == c(-10000, 0)))
  expect_equal(names(this_mask_ce), paste("ice_mask", my_times_ce, sep = "_"))
  expect_error(
    get_ice_mask(time_bp = 0, time_ce = 1950, dataset = "Example"),
    "both time_bp and time_ce"
  )
  # incorrect dataset
  expect_error(get_ice_mask(dataset = "blah"), "this function only works")
})

################################################################################
# clean up for the next test
unlink(data_path, recursive = TRUE)
