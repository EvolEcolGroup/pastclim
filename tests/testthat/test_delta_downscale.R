make_delta_inputs <- function() {
  # low resolution reconstructions with two time steps, with the corner of
  # the landmask missing
  x <- terra::rast(nrows = 4, ncols = 4, nlyrs = 2,
    xmin = 0, xmax = 4, ymin = 0, ymax = 4, crs = "lonlat"
  )
  terra::values(x) <- cbind(1:16, 101:116)
  x[1] <- NA
  time_bp(x) <- c(-1000, 0)
  # high resolution observations for the present
  obs <- terra::rast(nrows = 8, ncols = 8,
    xmin = 0, xmax = 4, ymin = 0, ymax = 4, crs = "lonlat"
  )
  terra::values(obs) <- seq(100, 163)
  # a high resolution landmask that covers the whole region
  landmask_high <- terra::rast(obs, nlyrs = 2)
  terra::values(landmask_high) <- 1
  list(x = x, obs = obs, landmask_high = landmask_high)
}

test_that("delta_downscale fills gaps in every layer", {
  inputs <- make_delta_inputs()
  delta_rast <- delta_compute(
    x = inputs$x, ref_time = 0, obs = inputs$obs,
    max_land = inputs$landmask_high[[1]]
  )
  x_down <- delta_downscale(
    x = inputs$x, delta_rast = delta_rast,
    x_landmask_high = inputs$landmask_high
  )
  expect_equal(terra::nlyr(x_down), 2)
  expect_equal(terra::ncell(x_down), terra::ncell(inputs$obs))
  # all cells in the landmask should have values, for every time step
  expect_equal(sum(is.na(terra::values(x_down))), 0)
})

test_that("delta_downscale works without a high resolution landmask", {
  inputs <- make_delta_inputs()
  delta_rast <- delta_compute(
    x = inputs$x, ref_time = 0, obs = inputs$obs,
    max_land = inputs$landmask_high[[1]]
  )
  x_down <- delta_downscale(x = inputs$x, delta_rast = delta_rast)
  expect_equal(terra::nlyr(x_down), 2)
  expect_equal(terra::ncell(x_down), terra::ncell(inputs$obs))
  # the cells outside the original landmask remain NA
  expect_true(sum(is.na(terra::values(x_down[[1]]))) > 0)
  # range limits are applied
  x_down_lim <- delta_downscale(
    x = inputs$x, delta_rast = delta_rast,
    range_limits = c(110, 150)
  )
  expect_true(min(terra::values(x_down_lim), na.rm = TRUE) >= 110)
  expect_true(max(terra::values(x_down_lim), na.rm = TRUE) <= 150)
})

test_that("delta_downscale accepts partial and reversed range limits", {
  inputs <- make_delta_inputs()
  delta_rast <- delta_compute(
    x = inputs$x, ref_time = 0, obs = inputs$obs,
    max_land = inputs$landmask_high[[1]]
  )
  x_down <- terra::values(
    delta_downscale(x = inputs$x, delta_rast = delta_rast)
  )
  # a missing limit leaves that side unbounded
  x_upper <- delta_downscale(
    x = inputs$x, delta_rast = delta_rast, range_limits = c(NA, 150)
  )
  expect_equal(terra::values(x_upper), pmin(x_down, 150))
  # a single value is a lower limit
  x_lower <- delta_downscale(
    x = inputs$x, delta_rast = delta_rast, range_limits = 110
  )
  expect_equal(terra::values(x_lower), pmax(x_down, 110))
  # two missing limits (as from range() with NAs) leave the values unchanged
  x_none <- delta_downscale(
    x = inputs$x, delta_rast = delta_rast,
    range_limits = c(NA_real_, NA_real_)
  )
  expect_equal(terra::values(x_none), x_down)
  # reversed limits set every value to the upper limit
  x_rev <- delta_downscale(
    x = inputs$x, delta_rast = delta_rast, range_limits = c(150, 110)
  )
  expect_equal(terra::values(x_rev), ifelse(is.na(x_down), NA, 110))
})

make_idw_inputs <- function() {
  # values on a 5x5 grid, with a gap in the middle row, and a mask that covers
  # the whole grid
  x <- terra::rast(nrows = 5, ncols = 5,
    xmin = 0, xmax = 5, ymin = 0, ymax = 5, crs = "lonlat"
  )
  terra::values(x) <- c(1:10, rep(NA, 5), 16:25)
  y <- x
  terra::values(y) <- 1
  list(x = x, y = y)
}

test_that("idw_interp uses every cell tied with the nmax-th nearest", {
  inputs <- make_idw_inputs()
  x_filled <- idw_interp(inputs$x, inputs$y, nmax = 3, set = list(idp = 0.5))
  # expected values by brute force: with nmax = 3, the diagonal neighbours
  # are tied with the third nearest, and all of them are used
  xy <- terra::xyFromCell(inputs$x, 1:25)
  x_values <- terra::values(inputs$x, mat = FALSE)
  has_value <- !is.na(x_values)
  for (cell in 11:15) {
    d <- sqrt(colSums((t(xy[has_value, ]) - xy[cell, ])^2))
    used <- d <= sort(d)[3] + 1e-9
    w <- 1 / d[used]^0.5
    expected <- sum(w * x_values[has_value][used]) / sum(w)
    expect_equal(terra::values(x_filled, mat = FALSE)[cell], expected)
  }
  # the cells with values are unchanged
  expect_equal(
    terra::values(x_filled, mat = FALSE)[has_value], x_values[has_value]
  )
})

test_that("idw_interp methods nn and gstat agree when all cells are used", {
  skip_if_not_installed("gstat")
  inputs <- make_idw_inputs()
  # with nmax above the number of cells with values, there are no ties
  x_nn <- idw_interp(inputs$x, inputs$y, nmax = 30, set = list(idp = 0.5))
  x_gstat <- idw_interp(inputs$x, inputs$y,
    nmax = 30, set = list(idp = 0.5), method = "gstat"
  )
  expect_equal(
    terra::values(x_nn, mat = FALSE), terra::values(x_gstat, mat = FALSE),
    tolerance = 1e-6
  )
})

test_that("idw_interp takes gstat options only with method gstat", {
  inputs <- make_idw_inputs()
  expect_error(
    idw_interp(inputs$x, inputs$y, maxdist = 2),
    "only used with method"
  )
  expect_error(
    idw_interp(inputs$x, inputs$y, set = list(idp = 0.5, debug = 1)),
    "only used with method"
  )
})

test_that("delta_downscale fills gaps with method gstat", {
  skip_if_not_installed("gstat")
  inputs <- make_delta_inputs()
  delta_rast <- delta_compute(
    x = inputs$x, ref_time = 0, obs = inputs$obs,
    max_land = inputs$landmask_high[[1]], method = "gstat"
  )
  x_down <- delta_downscale(
    x = inputs$x, delta_rast = delta_rast,
    x_landmask_high = inputs$landmask_high, method = "gstat"
  )
  expect_equal(sum(is.na(terra::values(x_down))), 0)
})

test_that("idw_interp works with large inverse distance powers", {
  inputs <- make_idw_inputs()
  # 1 / d^200 overflows for distances below 1, unless weights are rescaled
  terra::ext(inputs$x) <- terra::ext(0, 0.05, 0, 0.05)
  terra::ext(inputs$y) <- terra::ext(inputs$x)
  x_filled <- idw_interp(inputs$x, inputs$y, nmax = 3, set = list(idp = 200))
  expect_false(anyNA(terra::values(x_filled, mat = FALSE)))
})

test_that("idw_interp with method gstat accepts an id for gstat", {
  skip_if_not_installed("gstat")
  inputs <- make_idw_inputs()
  x_filled <- idw_interp(inputs$x, inputs$y, method = "gstat", id = "temp")
  expect_false(anyNA(terra::values(x_filled, mat = FALSE)))
})
