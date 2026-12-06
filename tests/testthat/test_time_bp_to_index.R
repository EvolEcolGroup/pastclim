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

test_that("time_bp_to_index returns correct values", {
  time_bp <- c(-10000, -8500, -3000)
  time_steps <- c(-10000, -5000, 0)
  expect_true(
    all(
      time_bp_to_index(time_bp = time_bp, time_steps = time_steps) ==
        c(1, 1, 2)
    )
  )
  time_bp <- c(-10000, -3000, -8500)
  expect_true(
    all(
      time_bp_to_index(time_bp = time_bp, time_steps = time_steps) ==
        c(1, 2, 1)
    )
  )
  time_bp <- c(-10000, -3000, 8500)
  expect_warning(
    time_bp_to_index(time_bp = time_bp, time_steps = time_steps),
    "Some dates are"
  )
})

test_that("time_bp_to_index picks the closest time step as which.min does", {
  # unsorted time steps, with a duplicated value
  time_steps <- c(0, -10000, -5000, -10000, -2000)
  time_bp <- c(-10000, -7500, -6000, -3500, -1000, 0, -12000, 500, -2000)
  # reference: the first time step with the smallest distance
  expected <- sapply(time_bp, function(a) which.min(abs(a - time_steps)))
  expect_identical(
    suppressWarnings(time_bp_to_index(time_bp, time_steps)),
    expected
  )
  # ties go to the time step that comes first in time_steps
  expect_identical(
    time_bp_to_index(c(-7500, -3500), c(-2000, 0, -10000, -5000)),
    c(3L, 1L)
  )
})

test_that("time_bp_to_index gives a clear error for NA dates", {
  expect_error(
    time_bp_to_index(c(NA, -1000), c(-10000, -5000, 0)),
    "should not contain NA values"
  )
  # also when another date is out of range, or with a single time step
  expect_error(
    time_bp_to_index(c(NA, 5000), c(-10000, -5000, 0)),
    "should not contain NA values"
  )
  expect_error(
    time_bp_to_index(c(NA, 0), 0),
    "should not contain NA values"
  )
})

################################################################################
# clean up for the next test
unlink(data_path, recursive = TRUE)
