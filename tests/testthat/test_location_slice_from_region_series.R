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

test_that("nn_interpol and buffer average the neighbours in each time step", {
  this_series <- region_series(
    bio_variables = c("bio01", "bio12"),
    dataset = "Example"
  )
  # locations on land and at sea, near coasts, at different time steps
  set.seed(123)
  locations <- data.frame(
    longitude = stats::runif(40, -15, 40),
    latitude = stats::runif(40, 30, 70),
    time_bp = sample(time_bp(this_series), 40, replace = TRUE)
  )
  cells <- terra::cellFromXY(
    this_series[[1]],
    as.matrix(locations[, c("longitude", "latitude")])
  )
  layers <- match(locations$time_bp, time_bp(this_series))
  for (directions in c(4, 8)) {
    with_nn <- location_slice_from_region_series(
      x = locations, region_series = this_series, nn_interpol = TRUE,
      directions = directions
    )
    with_buffer <- location_slice_from_region_series(
      x = locations, region_series = this_series, buffer = TRUE,
      directions = directions
    )
    for (var in c("bio01", "bio12")) {
      var_values <- terra::values(this_series[[var]])
      # reference: the cell's own value, or the mean of its neighbours
      # (including the cell itself with a buffer) in its own layer
      expected_nn <- expected_buffer <- rep(NA_real_, nrow(locations))
      for (i in seq_len(nrow(locations))) {
        neighbours <- terra::adjacent(
          this_series[[1]], cells[i],
          directions = directions
        )[1, ]
        own_value <- var_values[cells[i], layers[i]]
        neighbour_values <- var_values[neighbours, layers[i]]
        expected_nn[i] <- if (is.na(own_value)) {
          mean(neighbour_values, na.rm = TRUE)
        } else {
          own_value
        }
        expected_buffer[i] <- mean(
          c(own_value, neighbour_values),
          na.rm = TRUE
        )
      }
      expected_nn[is.nan(expected_nn)] <- NA
      expected_buffer[is.nan(expected_buffer)] <- NA
      expect_equal(with_nn[[var]], expected_nn)
      expect_equal(with_buffer[[var]], expected_buffer)
    }
    # some locations are at sea, so the neighbours were used
    expect_true(any(is.na(var_values[cbind(cells, layers)])))
  }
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
    # same values when the layers are read in windows of one layer
    expect_identical(
      extract_cell_layer(this_series[[var]], cells, layers, max_values = 1),
      as.numeric(expected)
    )
    expect_identical(
      extract_cell_layer(this_series[[var]], cells, layers, max_span = 1),
      as.numeric(expected)
    )
    # of two layers
    expect_identical(
      extract_cell_layer(
        this_series[[var]], cells, layers,
        max_span = 2, call_cost = 1e9
      ),
      as.numeric(expected)
    )
    # and of all layers at once (costly calls)
    expect_identical(
      extract_cell_layer(this_series[[var]], cells, layers, call_cost = 1e9),
      as.numeric(expected)
    )
  }
  # all locations outside the raster
  expect_identical(
    extract_cell_layer(this_series[["bio01"]], c(NA, NA), c(1, 2)),
    c(NA_real_, NA_real_)
  )
  # locations without a layer
  expect_identical(
    extract_cell_layer(this_series[["bio01"]], c(5, 6), c(NA, NA)),
    c(NA_real_, NA_real_)
  )
  expect_identical(
    extract_cell_layer(this_series[["bio01"]], c(10000, 20000), c(NA, 2)),
    c(NA_real_, unname(terra::values(this_series[["bio01"]])[20000, 2]))
  )
})

test_that("extract_cell_layer reads by NetCDF chunks of several time steps", {
  # a small NetCDF file of 7 time steps, in chunks of 3 time steps (as
  # Barreto2023, in chunks of 715)
  nc_file <- tempfile(fileext = ".nc")
  nc_var <- ncdf4::ncvar_def(
    "bio01", "degC",
    list(
      ncdf4::ncdim_def("longitude", "degrees_east", seq(0.5, 9.5, by = 1)),
      ncdf4::ncdim_def("latitude", "degrees_north", seq(0.5, 5.5, by = 1)),
      ncdf4::ncdim_def("time", "years since 1950", -(0:6) * 10)
    ),
    missval = -9999, chunksizes = c(5, 3, 3), compression = 1
  )
  nc_out <- ncdf4::nc_create(nc_file, nc_var, force_v4 = TRUE)
  ncdf4::ncvar_put(nc_out, nc_var, seq_len(10 * 6 * 7))
  ncdf4::nc_close(nc_out)
  this_rast <- terra::rast(nc_file)
  expect_identical(netcdf_time_chunk(this_rast), 3L)
  # repeated cells, NA cells and layers, layers in every chunk
  cells <- c(1, 5, 60, 33, 1, NA, 17, 42)
  layers <- c(1, 4, 7, 3, 6, 2, NA, 5)
  expected <- as.numeric(terra::values(this_rast)[cbind(cells, layers)])
  expect_identical(extract_cell_layer(this_rast, cells, layers), expected)
  # also when the chunks are split by max_values
  expect_identical(
    extract_cell_layer(this_rast, cells, layers, max_values = 2),
    expected
  )
  # and for a subset of layers in another order (their bands give the chunks)
  this_subset <- this_rast[[c(7, 2, 5, 3)]]
  expect_identical(
    extract_cell_layer(this_subset, c(8, 8, 9, 10), c(1, 2, 3, 4)),
    as.numeric(terra::values(this_rast)[cbind(c(8, 8, 9, 10), c(7, 2, 5, 3))])
  )
  # values in memory are not read from a NetCDF file, and give the same values
  this_memory <- this_rast * 1
  expect_true(is.na(netcdf_time_chunk(this_memory)))
  expect_identical(extract_cell_layer(this_memory, cells, layers), expected)
  # NetCDF files in chunks of a single time step (as Krapp2021)
  example_series <- region_series(bio_variables = "bio01", dataset = "Example")
  expect_identical(netcdf_time_chunk(example_series$bio01), 1L)
  # contiguous (unchunked) variables have no time chunk: 1 for a file with a
  # contiguous variable only, and the chunk of the chunked variable for a
  # file with both
  contiguous_file <- tempfile(fileext = ".nc")
  contiguous_var <- ncdf4::ncvar_def(
    "bio12", "mm", nc_var$dim,
    missval = -9999, chunksizes = NA
  )
  nc_out <- ncdf4::nc_create(contiguous_file, contiguous_var, force_v4 = TRUE)
  ncdf4::ncvar_put(nc_out, contiguous_var, seq_len(10 * 6 * 7))
  ncdf4::nc_close(nc_out)
  expect_identical(netcdf_time_chunk(terra::rast(contiguous_file)), 1L)
  mixed_file <- tempfile(fileext = ".nc")
  nc_out <- ncdf4::nc_create(mixed_file, list(contiguous_var, nc_var),
    force_v4 = TRUE
  )
  ncdf4::ncvar_put(nc_out, nc_var, seq_len(10 * 6 * 7))
  ncdf4::nc_close(nc_out)
  expect_identical(
    netcdf_time_chunk(terra::rast(mixed_file, subds = "bio12")),
    3L
  )
  # a variable opened with terra::sds() (as region_series() does for custom
  # datasets) has the source NETCDF:"<file>":<variable>
  sds_var <- terra::sds(mixed_file)[["bio01"]]
  expect_true(startsWith(terra::sources(sds_var), "NETCDF:"))
  expect_identical(netcdf_time_chunk(sds_var), 3L)
  expect_identical(extract_cell_layer(sds_var, cells, layers), expected)
  # NetCDF files with another extension are read by chunk too
  nc4_file <- tempfile(fileext = ".nc4")
  file.copy(nc_file, nc4_file)
  expect_identical(netcdf_time_chunk(terra::rast(nc4_file)), 3L)
  # layers from two files (or from a file and memory) are read in windows of
  # consecutive layers, as their chunks are not known
  two_files <- c(this_rast, terra::rast(nc4_file))
  expect_identical(netcdf_time_chunk(two_files), 1L)
  expect_identical(
    extract_cell_layer(two_files, cells, layers + 7),
    expected
  )
  expect_identical(netcdf_time_chunk(c(this_rast, this_memory)), 1L)
})

test_that("layer_chunk_size balances calls, spans and values read", {
  chunk_size <- function(cells, layers, blocks = rep(0, length(cells)),
                         max_values = 2^24, max_span = 128, call_cost = 1,
                         block_cost = 0) {
    layer_chunk_size(
      cells = cells, layers = layers, blocks = blocks,
      max_values = max_values, max_span = max_span, call_cost = call_cost,
      block_cost = block_cost
    )
  }
  # a different cell in each of 4 layers: windows of 1, 2 and 4 layers mean
  # 4, 2 and 1 calls, reading 4, 8 and 16 values
  expect_identical(chunk_size(1:4, 1:4, call_cost = 1), 1)
  expect_identical(chunk_size(1:4, 1:4, call_cost = 4), 2)
  expect_identical(chunk_size(1:4, 1:4, call_cost = 1e6), 4)
  # windows may not read more than max_values values, nor hold more than
  # max_span layers
  expect_identical(chunk_size(1:4, 1:4, max_values = 4, call_cost = 1e6), 2)
  expect_identical(chunk_size(1:4, 1:4, max_values = 1, call_cost = 1e6), 1)
  expect_identical(chunk_size(1:4, 1:4, max_span = 2, call_cost = 1e6), 2)
  # the same cell in every layer (a time series): one call for all layers
  expect_identical(chunk_size(rep(7, 4), 1:4, call_cost = 2^17), 4)
  # a single layer
  expect_identical(chunk_size(c(3, 5), c(1, 1), call_cost = 2^17), 1)
  # two layers far apart: one window spans 100 layers, whose blocks are all
  # decompressed, so two calls are cheaper unless blocks cost nothing
  expect_identical(
    chunk_size(c(1, 2), c(1, 100), call_cost = 100, block_cost = 10), 1
  )
  expect_identical(chunk_size(c(1, 2), c(1, 100), call_cost = 1e6), 128)
  expect_identical(
    chunk_size(c(1, 2), c(1, 100), max_span = 64, call_cost = 1e6), 1
  )
  # two cells in consecutive layers: one window is cheaper if they share
  # a block, two windows if each needs its own block in both layers
  expect_identical(
    chunk_size(c(1, 2), c(1, 2), c(0, 0), call_cost = 10, block_cost = 10), 2
  )
  expect_identical(
    chunk_size(c(1, 2), c(1, 2), c(0, 1), call_cost = 10, block_cost = 10), 1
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

test_that("neighbours match their locations after a location outside", {
  this_series <- region_series(
    bio_variables = "bio01", dataset = "Example",
    ext = c(10, 40, 40, 60)
  )
  # a location outside the raster, then one at sea next to the coast
  locations <- data.frame(
    longitude = c(100, 19.5), latitude = c(0, 59.5),
    time_bp = c(-20000, 0)
  )
  cell <- terra::cellFromXY(this_series[[1]], cbind(19.5, 59.5))
  layer <- match(0, time_bp(this_series))
  var_values <- terra::values(this_series[[1]])
  neighbours <- terra::adjacent(this_series[[1]], cell, directions = 8)[1, ]
  # the cell is at sea, so nn_interpol uses its neighbours
  expect_true(is.na(var_values[cell, layer]))
  with_nn <- location_slice_from_region_series(
    x = locations, region_series = this_series, nn_interpol = TRUE
  )
  expect_equal(
    with_nn$bio01,
    c(NA, mean(var_values[neighbours, layer], na.rm = TRUE))
  )
  with_buffer <- location_slice_from_region_series(
    x = locations, region_series = this_series, buffer = TRUE
  )
  expect_equal(
    with_buffer$bio01,
    c(NA, mean(var_values[c(cell, neighbours), layer], na.rm = TRUE))
  )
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
