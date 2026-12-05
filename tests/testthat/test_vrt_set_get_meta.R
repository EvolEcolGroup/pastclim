# this file tests the setting and getting of metadata from a vrt file
# we work in the temp directory
skip_on_cran()
# buildvrt from gdal is not properly installed on the linux machine on CRAN
test_that("setting and getting vrt meta", {
  vrt_path <- file.path(tempdir(), "test.vrt")
  tif_files <- list.files(
    system.file("extdata/CHELSA_bio01",
      package = "pastclim"
    ),
    full.names = TRUE
  )
  if (file.exists(vrt_path)) {
    file.remove(vrt_path)
  }

  sf::gdal_utils(
    util = "buildvrt",
    source = tif_files,
    destination = vrt_path,
    options = c("-separate")
  )


  description <- "band_name_1"
  time_vector <- c(0, -10, -1000)
  expect_true(vrt_set_meta(vrt_path, description, time_vector))
  # check we have the correct description in the file
  vrt_rast <- terra::rast(vrt_path)
  expect_true(
    identical(names(vrt_rast), paste(description, time_vector, sep = "_"))
  )
  vrt_meta <- vrt_get_meta(vrt_path = vrt_path)
  expect_true(identical(vrt_meta$time_bp, time_vector))
  expect_true(identical(vrt_meta$description, description))
  # check that get_time_bp_steps works with a vrt file
  expect_true(identical(
    get_time_bp_steps(dataset = "custom", path_to_nc = vrt_path), time_vector
  ))


  # expect a warning if we try to set the metadata a second time
  expect_warning(
    vrt_res <- vrt_set_meta(vrt_path, description, time_vector),
    "metadata for pastclim is already present"
  )
  expect_false(vrt_res)

  # expect a warning if we pass an incorrect number of times
  if (file.exists(vrt_path)) {
    file.remove(vrt_path)
  }
  sf::gdal_utils(
    util = "buildvrt",
    source = tif_files,
    destination = vrt_path,
    options = c("-separate")
  )
  expect_warning(
    vrt_res <- vrt_set_meta(vrt_path, description, c(time_vector, 4)),
    "the vrt"
  )
  expect_false(vrt_res)
})

test_that("build_vrt_from_template matches gdalbuildvrt output", {
  tif_files <- list.files(
    system.file("extdata/CHELSA_bio01", package = "pastclim"),
    full.names = TRUE
  )
  vrt_ref <- file.path(tempdir(), "test_ref.vrt")
  vrt_tpl <- file.path(tempdir(), "test_tpl.vrt")
  on.exit(unlink(c(vrt_ref, vrt_tpl)), add = TRUE)
  if (file.exists(vrt_ref)) {
    file.remove(vrt_ref)
  }
  sf::gdal_utils(
    util = "buildvrt",
    source = tif_files,
    destination = vrt_ref,
    options = c("-separate")
  )
  build_vrt_from_template(source_urls = tif_files, destination = vrt_tpl)
  expect_identical(
    as.character(xml2::read_xml(vrt_tpl)),
    as.character(xml2::read_xml(vrt_ref))
  )
  expect_equal(
    unname(terra::values(terra::rast(vrt_tpl))),
    unname(terra::values(terra::rast(vrt_ref)))
  )
})

test_that("vrt_set_meta applies optional band offset", {
  tif_files <- list.files(
    system.file("extdata/CHELSA_bio01", package = "pastclim"),
    full.names = TRUE
  )
  vrt_base <- file.path(tempdir(), "test_off_base.vrt")
  vrt_off <- file.path(tempdir(), "test_off_shifted.vrt")
  on.exit(unlink(c(vrt_base, vrt_off)), add = TRUE)
  build_vrt_from_template(source_urls = tif_files, destination = vrt_base)
  build_vrt_from_template(source_urls = tif_files, destination = vrt_off)
  expect_true(vrt_set_meta(vrt_base, "tas", c(0, -10, -1000)))
  expect_true(vrt_set_meta(vrt_off, "tas", c(0, -10, -1000), offset = -273.15))
  v_base <- unname(terra::values(terra::rast(vrt_base)))
  v_off <- unname(terra::values(terra::rast(vrt_off)))
  expect_equal(v_off, v_base - 273.15, tolerance = 1e-6)
})
