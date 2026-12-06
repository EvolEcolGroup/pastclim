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

test_that("location_slice", {
  locations <- data.frame(
    name = c("A", "B", "C", "D"),
    longitude = c(0, 90, -120, -9), latitude = c(20, 45, 60, 37),
    time_bp = c(0, -10000, -20000, -10000)
  )

  this_series <- region_series(
    bio_variables = c("bio01", "bio12"),
    dataset = "Example"
  )

  # using a data frame of locations and a separate vector of
  this_climate <- location_slice_from_region_series(
    x = locations[, c("longitude", "latitude")],
    time_bp = locations$time_bp, region_series = this_series,
    nn_interpol = FALSE
  )
  expect_false(is.na(this_climate[1, "bio01"]))
  expect_true(is.na(this_climate[3, "bio01"]))
  expect_true(is.na(this_climate[4, "bio01"]))

  # this function is more thoroughly tested in locations_slice, which is a
  # wrapper around this function with added code to generate the region series
})

test_that("buffer keeps coordinates, names and times", {
  locations <- data.frame(
    name = c("A", "B", "C", "D"),
    longitude = c(0, 90, -120, -9), latitude = c(20, 45, 60, 37),
    time_bp = c(0, -10000, -20000, -10000)
  )
  this_series <- region_series(
    bio_variables = c("bio01", "bio12"),
    dataset = "Example"
  )
  this_climate <- location_slice_from_region_series(
    x = locations, region_series = this_series, buffer = TRUE
  )
  expect_identical(this_climate$name, locations$name)
  expect_identical(this_climate$longitude, locations$longitude)
  expect_identical(this_climate$latitude, locations$latitude)
  expect_identical(this_climate$time_bp, locations$time_bp)
  expect_identical(this_climate$time_bp_slice, locations$time_bp)
  expect_false(is.na(this_climate[1, "bio01"]))
  # time_ce should also be preserved
  locations_ce <- locations
  locations_ce$time_ce <- locations_ce$time_bp + 1950
  locations_ce$time_bp <- NULL
  this_climate_ce <- location_slice_from_region_series(
    x = locations_ce, region_series = this_series, buffer = TRUE
  )
  expect_identical(this_climate_ce$time_ce, locations_ce$time_ce)
  expect_equal(this_climate_ce$bio01, this_climate$bio01)
})

test_that("NAs in other columns do not trigger nn_interpol", {
  locations <- data.frame(
    name = c("A", "B", "C", "D"),
    longitude = c(0, 90, -120, -9), latitude = c(20, 45, 60, 37),
    time_bp = c(0, -10000, -20000, -10000)
  )
  this_series <- region_series(
    bio_variables = c("bio01", "bio12"),
    dataset = "Example"
  )
  this_climate <- location_slice_from_region_series(
    x = locations, region_series = this_series, nn_interpol = TRUE
  )
  locations_extra <- locations
  locations_extra$notes <- NA
  this_climate_extra <- location_slice_from_region_series(
    x = locations_extra, region_series = this_series, nn_interpol = TRUE
  )
  expect_equal(
    this_climate_extra[, c("bio01", "bio12")],
    this_climate[, c("bio01", "bio12")]
  )
  # also with a single variable
  this_climate_single <- location_slice_from_region_series(
    x = locations_extra,
    region_series = region_series(bio_variables = "bio01", dataset = "Example"),
    nn_interpol = TRUE
  )
  expect_equal(this_climate_single$bio01, this_climate$bio01)
})

test_that("location_slice_from_region_series works with cell numbers", {
  locations <- data.frame(
    longitude = c(0, 90, -9), latitude = c(20, 45, 37),
    time_bp = c(0, -10000, -10000)
  )
  this_series <- region_series(
    bio_variables = c("bio01", "bio12"),
    dataset = "Example"
  )
  cells <- terra::cellFromXY(
    this_series[[1]],
    as.matrix(locations[, c("longitude", "latitude")])
  )
  by_coords <- location_slice_from_region_series(
    x = locations, region_series = this_series, nn_interpol = TRUE
  )
  by_cells <- location_slice_from_region_series(
    x = cells, time_bp = locations$time_bp, region_series = this_series,
    nn_interpol = TRUE
  )
  expect_identical(by_cells$cell_number, cells)
  expect_equal(
    by_cells[, c("bio01", "bio12")],
    by_coords[, c("bio01", "bio12")]
  )
  # integer cell numbers are also accepted
  by_cells_int <- location_slice_from_region_series(
    x = as.integer(cells), time_bp = locations$time_bp,
    region_series = this_series, nn_interpol = TRUE
  )
  expect_equal(by_cells_int$bio01, by_cells$bio01)
  expect_error(
    location_slice_from_region_series(
      x = "a", time_bp = 0, region_series = this_series
    ),
    "x should be either a data.frame or a numeric vector"
  )
})

test_that("extract_cell_layer reads each cell in its own layer", {
  this_series <- region_series(
    bio_variables = c("bio01", "biome"),
    dataset = "Example"
  )
  # repeated cells, a cell outside the raster (NA), and several layers
  cells <- c(10000, 10000, 20000, NA, 30000, 10000, 45000)
  layers <- c(1, 2, 1, 3, 5, 1, 4)
  for (var in c("bio01", "biome")) {
    # reference: the raw values of each cell (row) in its layer (column)
    expected <- terra::values(this_series[[var]])[cbind(cells, layers)]
    expect_identical(
      extract_cell_layer(this_series[[var]], cells, layers),
      as.numeric(expected)
    )
    # same values when the layers are read in chunks of one layer
    expect_identical(
      extract_cell_layer(this_series[[var]], cells, layers, max_values = 1),
      as.numeric(expected)
    )
  }
  # all locations outside the raster
  expect_identical(
    extract_cell_layer(this_series[["bio01"]], c(NA, NA), c(1, 2)),
    c(NA_real_, NA_real_)
  )
})

test_that("non-numeric coordinates give an error", {
  this_series <- region_series(bio_variables = "bio01", dataset = "Example")
  locations <- data.frame(
    longitude = c("0", "90"), latitude = c("20", "45"),
    time_bp = c(0, -10000)
  )
  # with or without a buffer
  for (this_buffer in c(FALSE, TRUE)) {
    expect_error(
      location_slice_from_region_series(
        x = locations, region_series = this_series, buffer = this_buffer
      ),
      "coordinates must be numeric"
    )
  }
})

test_that("locations outside the raster stay NA with nn_interpol or buffer", {
  # a cropped series, whose first cell has data at time 0 (the last layer)
  this_series <- region_series(
    bio_variables = "bio01", dataset = "Example",
    ext = c(10, 40, 40, 60)
  )
  expect_false(is.na(terra::values(this_series[[1]])[1, 5]))
  locations <- data.frame(
    longitude = c(20, 100, NA), latitude = c(50, 0, 50),
    time_bp = c(0, 0, 0)
  )
  for (this_buffer in c(FALSE, TRUE)) {
    this_climate <- location_slice_from_region_series(
      x = locations, region_series = this_series, nn_interpol = TRUE,
      buffer = this_buffer
    )
    expect_false(is.na(this_climate$bio01[1]))
    expect_true(all(is.na(this_climate$bio01[2:3])))
    # also for cell numbers outside the raster
    this_climate_cells <- location_slice_from_region_series(
      x = c(0, terra::ncell(this_series[[1]]) + 1), time_bp = c(0, 0),
      region_series = this_series, nn_interpol = TRUE, buffer = this_buffer
    )
    expect_true(all(is.na(this_climate_cells$bio01)))
  }
})

test_that("longitude/latitude are projected to the CRS of a projected series", {
  # a small series in Web Mercator (EPSG:3857), with three time steps
  this_rast <- terra::rast(
    nrows = 30, ncols = 20, xmin = 1e6, xmax = 1.2e6,
    ymin = 6.3e6, ymax = 6.6e6, crs = "EPSG:3857", nlyrs = 3
  )
  # the same location as 10E 50N (longitude/latitude) and in the native CRS,
  # at two times
  locations_ll <- data.frame(
    longitude = 10, latitude = 50, time_bp = c(-1000, 0)
  )
  locations_xy <- data.frame(x = 1113195, y = 6446276, time_bp = c(-1000, 0))
  focal_cell <- terra::cellFromXY(this_rast, as.matrix(locations_xy[1, 1:2]))
  # no data in the focal cell at -1000 (the second layer), so that
  # nn_interpol has to use the neighbours; data at 0 (the third layer)
  rast_values <- matrix(seq_len(terra::ncell(this_rast) * 3), ncol = 3)
  rast_values[focal_cell, 2] <- NA
  terra::values(this_rast) <- rast_values
  terra::time(this_rast, tstep = "years") <- c(-2000, -1000, 0) + 1950
  this_series <- terra::sds(this_rast)
  names(this_series) <- "bio01"
  for (this_buffer in c(FALSE, TRUE)) {
    expect_warning(
      climate_ll <- location_slice_from_region_series(
        x = locations_ll, region_series = this_series, nn_interpol = TRUE,
        buffer = this_buffer
      ),
      "transforming longitude/latitude coordinates"
    )
    climate_xy <- location_slice_from_region_series(
      x = locations_xy, region_series = this_series, nn_interpol = TRUE,
      buffer = this_buffer
    )
    expect_false(anyNA(climate_ll$bio01))
    expect_identical(climate_ll$bio01, climate_xy$bio01)
  }
  # without nn_interpol, the value of the focal cell (no data at -1000)
  expect_warning(
    climate_ll <- location_slice_from_region_series(
      x = locations_ll, region_series = this_series, nn_interpol = FALSE
    ),
    "transforming longitude/latitude coordinates"
  )
  expect_identical(
    climate_ll$bio01,
    as.numeric(c(NA, rast_values[focal_cell, 3]))
  )
})

test_that("nn_interpol with biome keeps numeric variables numeric", {
  locations <- data.frame(
    name = c("A", "B", "C", "D"),
    longitude = c(0, 90, -120, -9), latitude = c(20, 45, 60, 37),
    time_bp = c(0, -10000, -20000, -10000)
  )
  this_series <- region_series(
    bio_variables = c("bio01", "bio12", "biome"),
    dataset = "Example"
  )
  for (this_buffer in c(FALSE, TRUE)) {
    this_climate <- location_slice_from_region_series(
      x = locations, region_series = this_series, nn_interpol = TRUE,
      buffer = this_buffer
    )
    expect_true(is.numeric(this_climate$bio01))
    expect_true(is.numeric(this_climate$bio12))
    expect_true(is.factor(this_climate$biome))
    expect_false(is.na(this_climate$bio01[4]))
    expect_false(is.na(this_climate$biome[4]))
  }
  # values for numeric variables should match those without biome
  this_climate_no_biome <- location_slice_from_region_series(
    x = locations,
    region_series = region_series(
      bio_variables = c("bio01", "bio12"),
      dataset = "Example"
    ),
    nn_interpol = TRUE, buffer = TRUE
  )
  expect_equal(this_climate$bio01, this_climate_no_biome$bio01)
})

test_that("buffer includes the focal cell", {
  # 3x3 raster: focal centre cell = 100, all 8 neighbours = 1
  r_full <- terra::rast(
    nrows = 3, ncols = 3, xmin = 0, xmax = 3, ymin = 0, ymax = 3, crs = "lonlat"
  )
  terra::values(r_full) <- c(1, 1, 1, 1, 100, 1, 1, 1, 1)
  time_bp(r_full) <- 0
  # isolated land cell surrounded by NA
  r_island <- terra::rast(r_full)
  terra::values(r_island) <- c(NA, NA, NA, NA, 42, NA, NA, NA, NA)
  time_bp(r_island) <- 0
  # NA focal cell surrounded by valid neighbours
  r_water <- terra::rast(r_full)
  terra::values(r_water) <- c(2, 2, 2, 2, NA, 2, 2, 2, 2)
  time_bp(r_water) <- 0

  centre <- data.frame(longitude = 1.5, latitude = 1.5, time_bp = 0)

  sds_full <- terra::sds(r_full)
  names(sds_full) <- "bio01"
  res_full <- location_slice_from_region_series(
    x = centre, region_series = sds_full, buffer = TRUE, directions = 8
  )
  expect_equal(res_full$bio01, mean(c(100, rep(1, 8))))

  sds_island <- terra::sds(r_island)
  names(sds_island) <- "bio01"
  res_island <- location_slice_from_region_series(
    x = centre, region_series = sds_island, buffer = TRUE, directions = 8
  )
  expect_equal(res_island$bio01, 42)

  sds_water <- terra::sds(r_water)
  names(sds_water) <- "bio01"
  res_water_buf <- location_slice_from_region_series(
    x = centre, region_series = sds_water, buffer = TRUE, directions = 8
  )
  res_water_nn <- location_slice_from_region_series(
    x = centre, region_series = sds_water, nn_interpol = TRUE,
    buffer = FALSE, directions = 8
  )
  expect_equal(res_water_buf$bio01, 2)
  expect_equal(res_water_buf$bio01, res_water_nn$bio01)
})

test_that("mode breaks ties at random", {
  expect_equal(mode(c(1, 2, 2, NA)), 2)
  expect_true(is.na(mode(c(NA, NA))))
  set.seed(42)
  draws <- replicate(50, mode(c(1, 2)))
  expect_true(all(draws %in% c(1, 2)))
  expect_true(1 %in% draws && 2 %in% draws)
})

################################################################################
# clean up for the next test
unlink(data_path, recursive = TRUE)
