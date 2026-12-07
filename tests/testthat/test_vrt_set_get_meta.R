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

test_that("build_vrt_from_template keeps the user's GDAL options", {
  opts <- vsi_gdal_opts()
  # record the current values, and restore them at the end
  orig <- vapply(
    names(opts),
    function(k) terra::getGDALconfig(k),
    character(1)
  )
  on.exit(
    for (k in names(orig)) terra::setGDALconfig(k, orig[[k]]),
    add = TRUE
  )
  for (k in names(opts)) {
    terra::setGDALconfig(k, "")
  }
  # the user sets one of the options
  terra::setGDALconfig("GDAL_DISABLE_READDIR_ON_OPEN", "FALSE")
  # record what sf::gdal_utils() is given, and the options while it runs
  seen <- NULL
  local_mocked_bindings(
    gdal_utils = function(util, source, destination, options, ...) {
      seen <<- list(
        dots = list(...),
        gdal = vapply(
          names(opts),
          function(k) terra::getGDALconfig(k),
          character(1)
        )
      )
      invisible(TRUE)
    },
    .package = "sf"
  )
  build_vrt_from_template(
    "/vsicurl/https://example.org/a.tif",
    tempfile(fileext = ".vrt")
  )
  # no config_options (an argument of sf >= 1.0-10 only)
  expect_null(seen$dots$config_options)
  # the user's value is kept during the probe, the others are set
  expect_identical(unname(seen$gdal), c("FALSE", unname(opts[-1])))
  # and afterwards the user's value is still there, the others are unset
  after <- vapply(
    names(opts),
    function(k) terra::getGDALconfig(k),
    character(1)
  )
  expect_identical(unname(after), c("FALSE", "", ""))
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

test_that("build_vrt_from_template supports COG overview_level", {
  tmp <- file.path(tempdir(), "pastclim_cog_ov_test")
  unlink(tmp, recursive = TRUE)
  dir.create(tmp, recursive = TRUE)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)

  # build two tiny 256x256 local COGs with Scale=0.1, Offset=0, NoData=65535
  # and BLOCKSIZE=128 so GDAL generates a 128x128 overview (overview_level = 0)
  cog_files <- character(2)
  for (i in seq_len(2)) {
    raw_tif <- file.path(tmp, paste0("raw_", i, ".tif"))
    cog_tif <- file.path(tmp, paste0("cog_", i, ".tif"))
    # physical values of 280 and 290 K, stored as 2800 and 2900 with a scale
    # of 0.1 (scoff<- on a raster in memory would rescale its values, and
    # write them with a scale of 1)
    r <- terra::rast(
      nrows = 256, ncols = 256,
      xmin = 0, xmax = 25.6, ymin = 40, ymax = 65.6,
      crs = "EPSG:4326",
      vals = rep(280 + (i - 1) * 10, 256L * 256L)
    )
    terra::writeRaster(r, raw_tif, datatype = "INT2U", NAflag = 65535,
                       scale = 0.1, offset = 0, overwrite = TRUE)
    sf::gdal_utils(
      util = "translate",
      source = raw_tif,
      destination = cog_tif,
      options = c(
        "-of", "COG",
        "-co", "BLOCKSIZE=128",
        "-co", "OVERVIEW_RESAMPLING=CUBIC"
      )
    )
    cog_files[i] <- cog_tif
  }

  # the COGs store their values with a scale of 0.1
  expect_equal(unname(terra::scoff(terra::rast(cog_files))[, "scale"]),
               c(0.1, 0.1))

  vrt_ov <- file.path(tmp, "cog_ov0.vrt")
  build_vrt_from_template(
    source_urls = cog_files,
    destination = vrt_ov,
    overview_level = 0L
  )
  expect_true(vrt_set_meta(
    vrt_ov,
    description = "temperature_01",
    time_vector = c(2025, 2055),
    time_bp = FALSE,
    offset = -273.15
  ))

  # XML must include OVERVIEW_LEVEL=0 on every band
  x <- xml2::read_xml(vrt_ov)
  oois <- xml2::xml_find_all(x, ".//OpenOptions/OOI[@key='OVERVIEW_LEVEL']")
  expect_equal(length(oois), 2L)
  expect_equal(xml2::xml_text(oois), c("0", "0"))

  # dimensions halved, resolution doubled, extent preserved, offset/scale kept
  r_ov <- terra::rast(vrt_ov)
  expect_equal(dim(r_ov), c(128L, 128L, 2L))
  expect_equal(terra::res(r_ov), c(0.2, 0.2), tolerance = 1e-6)
  expect_equal(
    as.vector(terra::ext(r_ov)),
    c(xmin = 0, xmax = 25.6, ymin = 40, ymax = 65.6),
    tolerance = 1e-6
  )
  # the overview VRT keeps the scale of 0.1, with the offset of -273.15
  expect_equal(unname(terra::scoff(r_ov)), cbind(c(0.1, 0.1), -273.15))
  # expected values after scale 0.1 and offset -273.15: 6.85 and 16.85 C
  expect_equal(mean(terra::values(r_ov[[1]])), 6.85, tolerance = 1e-4)
  expect_equal(mean(terra::values(r_ov[[2]])), 16.85, tolerance = 1e-4)

  # validation errors on bad overview_level
  expect_error(
    build_vrt_from_template(cog_files, vrt_ov, overview_level = -1),
    "overview_level must be"
  )
  expect_error(
    build_vrt_from_template(cog_files, vrt_ov, overview_level = 1.5),
    "overview_level must be"
  )
  # a level the source does not have, with GDAL's message
  expect_error(
    build_vrt_from_template(cog_files, vrt_ov, overview_level = 5L),
    "overview_level 5 is not available.*Cannot open overview level 5"
  )
  # and no partial VRT is left at the destination
  expect_false(file.exists(vrt_ov))

  # sources with odd sizes (255 x 257): the VRT has the size and the values
  # of the overview that GDAL reads, whether the tool that made it rounds
  # odd sizes down (the COG driver: 127 x 128) or up (gdaladdo: 128 x 129)
  r_odd <- terra::rast(
    nrows = 255, ncols = 257,
    xmin = 0, xmax = 25.7, ymin = 40, ymax = 65.5,
    crs = "EPSG:4326", vals = seq_len(255L * 257L)
  )
  odd_raw <- file.path(tmp, "odd_raw.tif")
  terra::writeRaster(r_odd, odd_raw, datatype = "INT4U", overwrite = TRUE)
  odd_cog <- file.path(tmp, "odd_cog.tif")
  sf::gdal_utils(
    util = "translate", source = odd_raw, destination = odd_cog,
    options = c("-of", "COG", "-co", "BLOCKSIZE=128")
  )
  odd_addo <- file.path(tmp, "odd_addo.tif")
  file.copy(odd_raw, odd_addo)
  sf::gdal_addo(odd_addo, overviews = 2L, method = "AVERAGE")
  for (odd_src in c(odd_cog, odd_addo)) {
    vrt_odd <- file.path(tmp, "odd_ov0.vrt")
    build_vrt_from_template(odd_src, vrt_odd, overview_level = 0L)
    r_vrt <- terra::rast(vrt_odd)
    r_gdal <- terra::rast(odd_src, opts = "OVERVIEW_LEVEL=0")
    expect_equal(dim(r_vrt), dim(r_gdal))
    expect_equal(as.vector(terra::ext(r_vrt)), as.vector(terra::ext(r_gdal)))
    expect_equal(
      as.vector(terra::values(r_vrt)),
      as.vector(terra::values(r_gdal))
    )
  }
})

test_that("chelsa_overview_level maps resolution tokens accurately", {
  expect_null(chelsa_overview_level("CHELSA_2.1_0.5m"))
  expect_null(chelsa_overview_level("CHELSA_2.1_0.5m_vsi"))
  expect_null(chelsa_overview_level("CHELSA_2.1_GFDL-ESM4_ssp126_0.5m_vsi"))
  expect_identical(chelsa_overview_level("CHELSA_2.1_1m_vsi"), 0L)
  expect_identical(chelsa_overview_level("CHELSA_2.1_2m_vsi"), 1L)
  expect_identical(chelsa_overview_level("CHELSA_2.1_4m_vsi"), 2L)
  expect_identical(chelsa_overview_level("CHELSA_2.1_8m_vsi"), 3L)
  expect_identical(
    chelsa_overview_level("CHELSA_2.1_UKESM1-0-LL_ssp585_8m_vsi"),
    3L
  )
  expect_error(
    chelsa_overview_level("CHELSA_2.1_16m_vsi"),
    "unsupported CHELSA 2.1 resolution"
  )
})
