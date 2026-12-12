# set up data path for this test
data_path <- file.path(tempdir(), "pastclim_data_make_custom_nc")
unlink(data_path, recursive = TRUE)
set_data_path(
  path_to_nc = data_path,
  ask = FALSE,
  write_config = FALSE,
  copy_example = TRUE
)
################################################################################

test_that("make_custom_nc keeps verbose in its place for positional calls", {
  out_nc <- file.path(data_path, "positional_test.nc")
  # verbose is the 15th argument, as before n_cores was added after it
  expect_silent(make_custom_nc(
    "bio01", "Example", out_nc, NULL, NULL, NULL, NULL, NULL,
    TRUE, FALSE, NULL, 4, NULL, 5, FALSE
  ))
  expect_true(file.exists(out_nc))
  unlink(out_nc)
})

test_that("make_custom_nc fetches variables concurrently only with 'single'", {
  # "per_variable" (chosen to limit peak memory) fetches one variable at a
  # time, also with several cores and few time steps
  expect_identical(
    choose_fetch_mode("per_variable", n_cores = 4L, is_vsi = TRUE,
                      n_vars = 3L, n_steps = 1L),
    "per_variable"
  )
  expect_identical(
    choose_fetch_mode("single", n_cores = 4L, is_vsi = TRUE,
                      n_vars = 3L, n_steps = 1L),
    "parallel_variables"
  )
  # not with one variable, as many time steps as cores, one core, or a
  # dataset that is not virtual
  expect_identical(choose_fetch_mode("single", 4L, TRUE, 1L, 1L), "single")
  expect_identical(choose_fetch_mode("single", 4L, TRUE, 3L, 4L), "single")
  expect_identical(choose_fetch_mode("single", 1L, TRUE, 3L, 1L), "single")
  expect_identical(choose_fetch_mode("single", 4L, FALSE, 3L, 1L), "single")
})

test_that("make_custom_nc validates inputs", {
  out_nc <- file.path(data_path, "invalid_test.nc")

  expect_error(
    make_custom_nc(character(0), "Example", out_nc),
    "bio_variables must be"
  )
  expect_error(
    make_custom_nc("bio01", "custom", out_nc),
    "dataset cannot be 'custom'"
  )
  expect_error(
    make_custom_nc("bio01", "NotADataset", out_nc),
    "'dataset' must be one of"
  )
  expect_error(
    make_custom_nc("not_a_var", "Example", out_nc),
    "not available for Example"
  )
  expect_error(
    make_custom_nc("bio01", "Example", ""),
    "path_to_nc must be"
  )
  expect_error(
    make_custom_nc("bio01", "Example", out_nc, strategy = "invalid"),
    "strategy must be"
  )
  expect_error(
    make_custom_nc("bio01", "Example", out_nc, target_res = -1),
    "target_res must be"
  )
  expect_error(
    make_custom_nc("bio01", "Example", out_nc, max_mem_gb = 0),
    "max_mem_gb must be"
  )
  expect_error(
    make_custom_nc("bio01", "Example", out_nc, compression = 12),
    "compression must be"
  )
  expect_error(
    make_custom_nc("bio01", "Example", out_nc, ext = c(1, 2, 3)),
    "ext should be"
  )
  expect_error(
    make_custom_nc("bio01", "Example", out_nc, crop = "foo"),
    "crop should be"
  )
  expect_error(
    make_custom_nc(
      "bio01", "Example", out_nc,
      time_bp = 0, time_ce = 1950
    ),
    "both time_bp and time_ce"
  )
  expect_error(
    make_custom_nc("bio01", "Example", out_nc, time_bp = -12345),
    "time_bp should only include"
  )
  expect_error(
    make_custom_nc("bio01", "Krapp2021", out_nc),
    "not yet downloaded"
  )
  # non-overlapping ext and crop
  expect_error(
    make_custom_nc(
      "bio01", "Example", out_nc,
      ext = c(-170, -160, -50, -40),
      crop = region_outline$Europe,
      verbose = FALSE
    ),
    "ext and crop do not overlap"
  )
})

test_that("make_custom_nc builds a valid custom nc from Example", {
  out_nc <- file.path(data_path, "sub", "europe_example.nc")
  meta <- make_custom_nc(
    bio_variables = c("bio01", "bio12", "biome"),
    dataset = "Example",
    path_to_nc = out_nc,
    time_bp = c(-20000, -10000, 0),
    ext = region_extent$Europe,
    verbose = FALSE
  )

  expect_true(file.exists(out_nc))
  expect_true(validate_nc(out_nc))
  expect_equal(meta$path_to_nc, out_nc)
  expect_equal(meta$bio_variables, c("bio01", "bio12", "biome"))
  expect_equal(meta$time_bp, c(-20000, -10000, 0))
  # temp dir removed by default (keep_temp = FALSE)
  expect_false(dir.exists(paste0(tools::file_path_sans_ext(out_nc), "_temp")))

  # variable metadata preserved
  var_details <- get_vars_for_dataset(
    "custom",
    path_to_nc = out_nc,
    details = TRUE
  )
  expect_equal(var_details$variable, c("bio01", "bio12", "biome"))
  expect_true(all(nzchar(var_details$long_name)))
  expect_true(nzchar(var_details$units[var_details$variable == "bio01"]))

  # global provenance attributes written
  nc_in <- ncdf4::nc_open(out_nc)
  on.exit(ncdf4::nc_close(nc_in), add = TRUE)
  expect_equal(
    ncdf4::ncatt_get(nc_in, 0, "created_by")$value,
    "pastclim::make_custom_nc"
  )
  expect_equal(
    ncdf4::ncatt_get(nc_in, 0, "source_dataset")$value,
    "Example"
  )

  # reading back matches direct region_series()
  rs_direct <- region_series(
    time_bp = c(-20000, -10000, 0),
    bio_variables = c("bio01", "bio12", "biome"),
    dataset = "Example",
    ext = region_extent$Europe
  )
  rs_custom <- region_series(
    bio_variables = c("bio01", "bio12", "biome"),
    dataset = "custom",
    path_to_nc = out_nc
  )
  expect_equal(time_bp(rs_custom), time_bp(rs_direct))
  expect_equal(names(rs_custom$bio01), names(rs_direct$bio01))
  expect_equal(
    as.vector(terra::values(rs_custom$bio01)),
    as.vector(terra::values(rs_direct$bio01)),
    tolerance = 1e-5
  )
  expect_equal(
    as.vector(terra::values(rs_custom$bio12)),
    as.vector(terra::values(rs_direct$bio12)),
    tolerance = 1e-5
  )
  expect_true(!is.null(terra::cats(rs_custom$biome[[1]])[[1]]))
  expect_equal(
    as.numeric(terra::values(rs_custom$biome)),
    as.numeric(terra::values(rs_direct$biome))
  )
})

test_that("make_custom_nc handles single time step, time_ce, and time ranges", {
  # single time step via time_ce
  out_single <- file.path(data_path, "single_step.nc")
  make_custom_nc(
    bio_variables = "bio01",
    dataset = "Example",
    path_to_nc = out_single,
    time_ce = 1950,
    ext = region_extent$Europe,
    verbose = FALSE
  )
  expect_true(validate_nc(out_single))
  rs_single <- region_series(
    bio_variables = "bio01",
    dataset = "custom",
    path_to_nc = out_single
  )
  expect_equal(terra::nlyr(rs_single$bio01), 1)
  expect_equal(time_bp(rs_single), 0)

  # list(min, max) time range
  out_range <- file.path(data_path, "range_step.nc")
  make_custom_nc(
    bio_variables = "bio01",
    dataset = "Example",
    path_to_nc = out_range,
    time_bp = list(min = -15000, max = -5000),
    ext = region_extent$Europe,
    verbose = FALSE
  )
  expect_equal(
    get_time_bp_steps("custom", path_to_nc = out_range),
    c(-15000, -10000, -5000)
  )
})

test_that("make_custom_nc works with crop polygons (sfg, sf, SpatVector)", {
  poly_sfg <- region_outline$Europe
  poly_sf <- sf::st_sf(
    name = "Europe",
    geometry = sf::st_sfc(poly_sfg, crs = 4326)
  )

  out_crop <- file.path(data_path, "crop_sf.nc")
  make_custom_nc(
    bio_variables = "bio01",
    dataset = "Example",
    path_to_nc = out_crop,
    time_bp = c(-10000, 0),
    crop = poly_sf,
    verbose = FALSE
  )
  expect_true(validate_nc(out_crop))

  rs_direct <- region_series(
    time_bp = c(-10000, 0),
    bio_variables = "bio01",
    dataset = "Example",
    crop = poly_sfg
  )
  rs_custom <- region_series(
    bio_variables = "bio01",
    dataset = "custom",
    path_to_nc = out_crop
  )
  expect_equal(
    as.vector(terra::values(rs_custom$bio01)),
    as.vector(terra::values(rs_direct$bio01)),
    tolerance = 1e-5
  )
})

test_that("make_custom_nc supports per_variable strategy and target_res", {
  out_pv <- file.path(data_path, "per_var_resamp.nc")
  meta <- make_custom_nc(
    bio_variables = c("bio01", "biome"),
    dataset = "Example",
    path_to_nc = out_pv,
    time_bp = c(-10000, 0),
    ext = region_extent$Europe,
    target_res = 2,
    strategy = "per_variable",
    verbose = FALSE
  )
  expect_equal(meta$fetch_strategy, "per_variable")
  expect_true(validate_nc(out_pv))
  expect_equal(get_resolution("custom", path_to_nc = out_pv), c(2, 2))

  # tiny max_mem_gb triggers automatic per_variable selection
  out_auto <- file.path(data_path, "auto_pv.nc")
  meta_auto <- make_custom_nc(
    bio_variables = c("bio01", "bio12"),
    dataset = "Example",
    path_to_nc = out_auto,
    time_bp = c(-10000, 0),
    ext = region_extent$Europe,
    max_mem_gb = 1e-9,
    verbose = FALSE
  )
  expect_equal(meta_auto$fetch_strategy, "per_variable")

  # target_res finer than or equal to native resolution warns and skips
  out_fine <- file.path(data_path, "fine_res.nc")
  expect_warning(
    make_custom_nc(
      bio_variables = "bio01",
      dataset = "Example",
      path_to_nc = out_fine,
      time_bp = 0,
      ext = region_extent$Europe,
      target_res = 0.5,
      verbose = FALSE
    ),
    "skipping resampling"
  )
  expect_equal(
    get_resolution("custom", path_to_nc = out_fine),
    get_resolution("Example")
  )
})

test_that("make_custom_nc supports keep_temp, resume, append, and overwrite", {
  out_nc <- file.path(data_path, "resume_test.nc")
  t_dir <- file.path(data_path, "resume_temps")

  # step 1: build with bio01 only and keep temp files
  make_custom_nc(
    bio_variables = "bio01",
    dataset = "Example",
    path_to_nc = out_nc,
    time_bp = c(-10000, 0),
    ext = region_extent$Europe,
    keep_temp = TRUE,
    temp_dir = t_dir,
    verbose = FALSE
  )
  expect_true(file.exists(file.path(t_dir, "bio01_resume_test.nc")))
  expect_equal(get_vars_for_dataset("custom", path_to_nc = out_nc), "bio01")

  # step 2: re-running with overwrite = FALSE and same var does nothing
  expect_message(
    make_custom_nc(
      bio_variables = "bio01",
      dataset = "Example",
      path_to_nc = out_nc,
      time_bp = c(-10000, 0),
      ext = region_extent$Europe,
      overwrite = FALSE,
      temp_dir = t_dir,
      verbose = TRUE
    ),
    "already present"
  )

  # step 3: overwrite = FALSE appends missing bio12 while preserving bio01
  make_custom_nc(
    bio_variables = c("bio01", "bio12"),
    dataset = "Example",
    path_to_nc = out_nc,
    time_bp = c(-10000, 0),
    ext = region_extent$Europe,
    overwrite = FALSE,
    keep_temp = FALSE,
    temp_dir = t_dir,
    verbose = FALSE
  )
  expect_true(validate_nc(out_nc))
  expect_equal(
    get_vars_for_dataset("custom", path_to_nc = out_nc),
    c("bio01", "bio12")
  )
  expect_false(file.exists(file.path(t_dir, "bio12_resume_test.nc")))

  # step 4: mismatched time axis with overwrite = FALSE errors cleanly
  expect_error(
    make_custom_nc(
      bio_variables = c("bio01", "bio10"),
      dataset = "Example",
      path_to_nc = out_nc,
      time_bp = 0,
      ext = region_extent$Europe,
      overwrite = FALSE,
      verbose = FALSE
    ),
    "does not match"
  )

  # step 5: overwrite = TRUE rebuilds from scratch with new variables/times
  make_custom_nc(
    bio_variables = "bio10",
    dataset = "Example",
    path_to_nc = out_nc,
    time_bp = 0,
    ext = region_extent$Europe,
    overwrite = TRUE,
    verbose = FALSE
  )
  expect_equal(get_vars_for_dataset("custom", path_to_nc = out_nc), "bio10")
  expect_equal(get_time_bp_steps("custom", path_to_nc = out_nc), 0)
})

test_that("make_custom_nc explains remote files whose server is down", {
  dataset <- "CHELSA_2.1_0.5m_vsi"
  # VRTs of two variables of a virtual dataset, built from a small local file
  # and then pointed to a server that cannot be reached
  tif_file <- tempfile(fileext = ".tif")
  r <- terra::rast(nrows = 4, ncols = 4, xmin = 0, xmax = 4, ymin = 0,
                   ymax = 4, crs = "lonlat", vals = 1:16)
  terra::writeRaster(r, tif_file)
  vrt_files <- file.path(
    data_path,
    c(
      get_var_meta("bio01", dataset)$file_name,
      get_var_meta("bio12", dataset)$file_name
    )
  )
  on.exit(unlink(c(tif_file, vrt_files)), add = TRUE)
  for (i in seq_along(vrt_files)) {
    build_vrt_from_template(tif_file, vrt_files[i])
    vrt_set_meta(
      vrt_files[i],
      description = c("bio01", "bio12")[i], time_vector = 1990,
      time_bp = FALSE
    )
    vrt_xml <- xml2::read_xml(vrt_files[i])
    for (src_node in xml2::xml_find_all(vrt_xml, ".//SourceFilename")) {
      xml2::xml_text(src_node) <- "/vsicurl/https://pastclim-test.invalid/a.tif"
      xml2::xml_set_attr(src_node, "relativeToVRT", "0")
    }
    xml2::write_xml(vrt_xml, vrt_files[i])
  }
  # the server gives no answer (mocked, so that no request is made to check)
  local_mocked_bindings(
    url_status = function(urls, ...) {
      data.frame(
        url = urls, status_code = 0L,
        error = "Could not resolve host: pastclim-test.invalid"
      )
    }
  )
  # the variables are read concurrently, and the error names the server (the
  # warnings of the failed workers are not tested)
  expect_error(
    suppressWarnings(make_custom_nc(
      bio_variables = c("bio01", "bio12"),
      dataset = dataset,
      path_to_nc = file.path(data_path, "server_down.nc"),
      ext = c(0, 2, 0, 2),
      n_cores = 2L,
      verbose = FALSE
    )),
    "the server pastclim-test.invalid cannot be reached.*try again later",
    class = "pastclim_server_down"
  )
  expect_false(file.exists(file.path(data_path, "server_down.nc")))
})

test_that("make_custom_nc downloads a tiny chunk from CHELSA VSI datasets", {
  skip_on_cran()
  skip_if_offline()

  # (skipping the test if a server of CHELSA does not respond)
  skip_on_server_down({
    # 0.05 x 0.05 deg box at 0.5 arcmin = 6 x 6 pixels (very small chunk)
    tiny_ext <- c(10.0, 10.05, 46.0, 46.05)

    # 1. CHELSA 2.1 present (single time step, tiled COG on chelsa02)
    out_c21 <- file.path(data_path, "chelsa_21_tiny.nc")
    make_custom_nc(
      bio_variables = c("bio01", "bio12"),
      dataset = "CHELSA_2.1_0.5m_vsi",
      path_to_nc = out_c21,
      ext = tiny_ext,
      overwrite = TRUE,
      verbose = FALSE
    )
    expect_true(file.exists(out_c21))
    expect_true(validate_nc(out_c21))

    rs_c21_custom <- region_series(
      bio_variables = c("bio01", "bio12"),
      dataset = "custom",
      path_to_nc = out_c21
    )
    rs_c21_direct <- region_series(
      bio_variables = c("bio01", "bio12"),
      dataset = "CHELSA_2.1_0.5m_vsi",
      ext = tiny_ext
    )
    expect_equal(time_bp(rs_c21_custom), time_bp(rs_c21_direct))
    expect_equal(
      as.vector(terra::values(rs_c21_custom$bio01)),
      as.vector(terra::values(rs_c21_direct$bio01)),
      tolerance = 1e-4
    )
    expect_equal(
      as.vector(terra::values(rs_c21_custom$bio12)),
      as.vector(terra::values(rs_c21_direct$bio12)),
      tolerance = 1e-4
    )

    # 2. CHELSA-TraCE21k (two time steps, per_variable strategy)
    out_tr <- file.path(data_path, "chelsa_trace21k_tiny.nc")
    make_custom_nc(
      bio_variables = c("bio01", "bio12"),
      dataset = "CHELSA_trace21k_1.0_0.5m_vsi",
      path_to_nc = out_tr,
      time_bp = c(-100, 0),
      ext = tiny_ext,
      strategy = "per_variable",
      overwrite = TRUE,
      verbose = FALSE
    )
    expect_true(file.exists(out_tr))
    expect_true(validate_nc(out_tr))

    rs_tr_custom <- region_series(
      bio_variables = c("bio01", "bio12"),
      dataset = "custom",
      path_to_nc = out_tr
    )
    expect_equal(time_bp(rs_tr_custom), c(-100, 0))
    expect_equal(terra::nlyr(rs_tr_custom$bio01), 2)
    expect_equal(terra::nlyr(rs_tr_custom$bio12), 2)
    expect_true(all(is.finite(terra::values(rs_tr_custom$bio01))))
  })
})

################################################################################
# clean up for the next test
unlink(data_path, recursive = TRUE)
