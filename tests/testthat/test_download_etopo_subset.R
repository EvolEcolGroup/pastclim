test_that("download_etopo_subset requires square cells", {
  rast_template <- terra::rast(
    nrows = 10, ncols = 10,
    xmin = 0, xmax = 10, ymin = 0, ymax = 5
  )
  expect_error(
    download_etopo_subset(rast_template),
    "rast_template should have identical vertical and horizontal resolution"
  )
})

test_that("bathy_to_spatraster aligns cell centres to bathy coordinates", {
  lon <- c(0, 1, 2, 3)
  lat <- c(10, 12, 14)
  b <- matrix(
    seq_len(length(lon) * length(lat)),
    nrow = length(lon),
    ncol = length(lat),
    dimnames = list(as.character(lon), as.character(lat))
  )
  class(b) <- "bathy"

  r <- bathy_to_spatraster(b)
  expect_s4_class(r, "SpatRaster")
  expect_equal(terra::res(r), c(1, 2))
  expect_equal(
    as.vector(terra::ext(r)),
    c(xmin = -0.5, xmax = 3.5, ymin = 9, ymax = 15)
  )
  expect_equal(terra::xFromCol(r, seq_along(lon)), lon)
  expect_equal(rev(terra::yFromRow(r, seq_along(lat))), lat)

  # verify each cell centre extracts the matching bathy value
  pts <- expand.grid(lon = lon, lat = lat)
  expect_equal(terra::extract(r, as.matrix(pts))[, 1], as.vector(b))
})

test_that("download_etopo does not keep an error page of the server (#116)", {
  etopo_dir <- file.path(tempdir(), "etopo_error_page")
  dir.create(etopo_dir, showWarnings = FALSE)
  # the server answers with an error page, which curl saves as the file
  local_mocked_bindings(
    multi_download = function(urls, destfiles, ...) {
      writeLines("<html>503 Service Unavailable</html>", destfiles)
      data.frame(
        success = TRUE, status_code = 503, url = urls, error = NA,
        destfile = destfiles
      )
    },
    .package = "curl"
  )
  expect_warning(download_etopo(etopo_dir), "HTTP status 503")
  expect_false(file.exists(file.path(etopo_dir, "etopo2022_1m_v1.nc")))
  unlink(etopo_dir, recursive = TRUE)
})

test_that("download_etopo explains a server that cannot be reached", {
  etopo_dir <- file.path(tempdir(), "etopo_no_server")
  dir.create(etopo_dir, showWarnings = FALSE)
  # the server does not answer (so curl writes no file)
  local_mocked_bindings(
    multi_download = function(urls, destfiles, ...) {
      data.frame(
        success = FALSE, status_code = 0, url = urls,
        error = "Timeout was reached [www.ngdc.noaa.gov]",
        destfile = destfiles
      )
    },
    .package = "curl"
  )
  expect_warning(
    download_etopo(etopo_dir),
    paste0(
      "the server www.ngdc.noaa.gov cannot be reached, so ",
      "ETOPO_2022_v1_60s_N90W180_bed.nc cannot be downloaded:\n",
      "Timeout was reached.*try again later"
    ),
    class = "pastclim_server_down"
  )
  # no file is left behind
  expect_false(file.exists(file.path(etopo_dir, "etopo2022_1m_v1.nc")))
  unlink(etopo_dir, recursive = TRUE)
})
