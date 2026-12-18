test_that("with_vsi_gdal_opts sets defaults, restores, and respects user", {
  opts <- vsi_gdal_opts()
  # record current values and clear them for a deterministic test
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

  inside <- with_vsi_gdal_opts({
    vapply(names(opts), function(k) terra::getGDALconfig(k), character(1))
  })
  expect_equal(inside, opts)

  # restored after exit
  after <- vapply(
    names(opts),
    function(k) terra::getGDALconfig(k),
    character(1)
  )
  expect_true(all(!nzchar(after)))

  # user-configured values are respected and kept intact
  terra::setGDALconfig("GDAL_DISABLE_READDIR_ON_OPEN", "NO")
  inside_user <- unname(with_vsi_gdal_opts(
    terra::getGDALconfig("GDAL_DISABLE_READDIR_ON_OPEN")
  ))
  expect_equal(inside_user, "NO")
  expect_equal(
    unname(terra::getGDALconfig("GDAL_DISABLE_READDIR_ON_OPEN")),
    "NO"
  )

  # options are still restored if the expression errors
  terra::setGDALconfig("GDAL_DISABLE_READDIR_ON_OPEN", "")
  expect_error(
    with_vsi_gdal_opts(stop("boom")),
    "boom"
  )
  expect_equal(
    unname(terra::getGDALconfig("GDAL_DISABLE_READDIR_ON_OPEN")),
    ""
  )
})

test_that("vsi_worker_gdal_opts keeps the values set by the user", {
  opts <- vsi_gdal_opts()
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
  # the defaults when the user has set nothing
  expect_identical(vsi_worker_gdal_opts(), opts)
  # the user's value replaces its default
  terra::setGDALconfig("VSI_CACHE", "FALSE")
  expected <- opts
  expected[["VSI_CACHE"]] <- "FALSE"
  expect_identical(vsi_worker_gdal_opts(), expected)
})

test_that("validate_n_cores checks inputs", {
  expect_equal(validate_n_cores(1), 1L)
  expect_equal(validate_n_cores(4L), 4L)
  expect_error(validate_n_cores(0), "n_cores must be")
  expect_error(validate_n_cores(-2), "n_cores must be")
  expect_error(validate_n_cores(1.5), "n_cores must be")
  expect_error(validate_n_cores(c(1, 2)), "n_cores must be")
  expect_error(validate_n_cores("2"), "n_cores must be")
  expect_error(validate_n_cores(NA), "n_cores must be")
  # above the largest integer (as.integer() would give NA)
  expect_identical(validate_n_cores(.Machine$integer.max), .Machine$integer.max)
  expect_error(validate_n_cores(2^31), "n_cores must be")
})

test_that("parallel VRT crop and point extraction match serial offline", {
  tmp <- file.path(tempdir(), "pastclim_vrt_par_offline")
  unlink(tmp, recursive = TRUE)
  dir.create(tmp, recursive = TRUE)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)

  # create a small 4-band local VRT (no network needed)
  tifs <- character(4)
  for (i in seq_len(4)) {
    r <- terra::rast(
      nrows = 10, ncols = 10,
      xmin = 0, xmax = 10, ymin = 40, ymax = 50,
      crs = "EPSG:4326",
      vals = seq_len(100) + (i - 1) * 100
    )
    tifs[i] <- file.path(tmp, paste0("b", i, ".tif"))
    terra::writeRaster(r, tifs[i], overwrite = TRUE)
  }
  vrt_file <- file.path(tmp, "local_4band.vrt")
  build_vrt_from_template(tifs, vrt_file)
  vrt_set_meta(
    vrt_file,
    description = "bio01",
    time_vector = c(-300, -200, -100, 0),
    time_bp = TRUE
  )

  # 1. crop_vrt_parallel() matches serial crop + mask
  r_full <- pastclim_rast(vrt_file, "bio01", "bio01", "mean temp", "deg C")
  ext_box <- terra::ext(2, 8, 42, 48)
  poly <- terra::as.polygons(terra::ext(3, 7, 43, 47), crs = "EPSG:4326")

  r_ser <- terra::crop(r_full[[c(1, 3, 4)]], ext_box)
  r_ser <- terra::crop(r_ser, poly, mask = TRUE)

  r_par <- crop_vrt_parallel(
    vrt_file = vrt_file,
    band_indices = c(1L, 3L, 4L),
    var_times = c(-300, -100, 0),
    var_names = c("bio01_-300", "bio01_-100", "bio01_0"),
    bio_var_pastclim = "bio01",
    var_longname = "mean temp",
    var_units = "deg C",
    ext = ext_box,
    crop = poly,
    n_cores = 2L
  )

  expect_equal(as.vector(terra::values(r_par)), as.vector(terra::values(r_ser)))
  expect_equal(time_bp(r_par), time_bp(r_ser))
  expect_equal(names(r_par), names(r_ser))
  expect_true(all(terra::varnames(r_par) == "bio01"))
  expect_true(all(terra::longnames(r_par) == "mean temp"))

  # 2. extract_cell_layer(..., n_cores = 2L) matches serial (full & subset VRT)
  cells <- c(12, 45, 78, 12, 45, 78, 12, 45, 78)
  layers <- c(1L, 1L, 1L, 3L, 3L, 3L, 4L, 4L, 4L)

  v_ser <- extract_cell_layer(r_full, cells = cells, layers = layers,
                              n_cores = 1L)
  v_par <- extract_cell_layer(r_full, cells = cells, layers = layers,
                              n_cores = 2L)
  expect_equal(v_par, v_ser)

  # pre-subsetted VRT maps back to original VRT band indices correctly
  r_sub <- r_full[[c(2, 4)]]
  sub_cells <- c(12, 45, 12, 45)
  sub_layers <- c(1L, 1L, 2L, 2L)
  expect_equal(
    extract_cell_layer(r_sub, sub_cells, sub_layers, n_cores = 2L),
    extract_cell_layer(r_sub, sub_cells, sub_layers, n_cores = 1L)
  )

  # the bands are found from the sources, not from the time steps, which
  # can be changed (here reversed) without changing the bands read
  r_relab <- r_full
  time_bp(r_relab) <- rev(time_bp(r_full))
  expect_equal(
    extract_cell_layer(r_relab, cells, layers, n_cores = 2L),
    v_ser
  )

  # a missing-value flag, or a scale and offset, set on the raster (not in
  # the VRT, which the workers reopen) are applied with n_cores > 1 too;
  # NAflag<- changes every copy of a raster (terra 1.9-60), so r_flag is
  # opened on its own
  r_flag <- terra::rast(vrt_file)
  terra::NAflag(r_flag) <- 12
  expect_equal(
    extract_cell_layer(r_flag, cells, layers, n_cores = 2L),
    replace(v_ser, v_ser == 12, NA)
  )
  r_scaled <- r_full
  terra::scoff(r_scaled) <- cbind(2, 1)
  expect_equal(
    extract_cell_layer(r_scaled, cells, layers, n_cores = 2L),
    v_ser * 2 + 1
  )

  # a raster made from two sources (here two layers of the VRT) uses the
  # serial path with n_cores > 1, rather than stopping with an error
  r_two <- c(r_full[[1]], r_full[[3]])
  expect_length(terra::sources(r_two), 2L)
  expect_equal(
    extract_cell_layer(r_two, c(12, 45, 12), c(1L, 2L, 2L), n_cores = 2L),
    c(12, 245, 212)
  )

  # 3. the workers keep a GDAL option set by the user
  opts <- vsi_gdal_opts()
  orig <- vapply(
    names(opts),
    function(k) terra::getGDALconfig(k),
    character(1)
  )
  on.exit(
    for (k in names(orig)) terra::setGDALconfig(k, orig[[k]]),
    add = TRUE
  )
  terra::setGDALconfig("VSI_CACHE", "FALSE")
  # run the workers in this process, to see the options that they set (and
  # count the parallel runs, to check that the parallel paths are taken)
  n_parallel <- 0L
  local_mocked_bindings(
    parallel_lapply = function(x, fun, n_cores = 1L) {
      n_parallel <<- n_parallel + 1L
      lapply(x, fun)
    }
  )
  crop_vrt_parallel(
    vrt_file = vrt_file,
    band_indices = c(1L, 3L),
    var_times = c(-300, -100),
    var_names = c("bio01_-300", "bio01_-100"),
    bio_var_pastclim = "bio01",
    ext = ext_box,
    n_cores = 2L
  )
  expect_identical(unname(terra::getGDALconfig("VSI_CACHE")), "FALSE")
  extract_cell_layer(r_full, cells = cells, layers = layers, n_cores = 2L)
  expect_identical(unname(terra::getGDALconfig("VSI_CACHE")), "FALSE")

  # 4. each call of a parallel worker reads at most max_values values (here
  # 3 cells in one layer, rather than 3 cells in the 2 layers of a worker)
  extract_orig <- terra::extract
  n_read <- numeric(0)
  local_mocked_bindings(
    extract = function(x, y, ...) {
      n_read <<- c(n_read, length(y) * terra::nlyr(x))
      extract_orig(x, y, ...)
    },
    .package = "terra"
  )
  expect_equal(
    extract_cell_layer(r_full, cells, layers, max_values = 4, n_cores = 2L),
    v_ser
  )
  expect_length(n_read, 3L)
  expect_true(all(n_read <= 4))
  # crop_vrt_parallel() and the two extract_cell_layer() calls ran workers
  expect_identical(n_parallel, 3L)

  # 5. the function sent to the workers does not carry the locations (PSOCK
  # clusters receive it with its environment)
  fun_size <- numeric(0)
  local_mocked_bindings(
    parallel_lapply = function(x, fun, n_cores = 1L) {
      fun_size <<- c(fun_size, length(serialize(fun, NULL)))
      lapply(x, fun)
    }
  )
  extract_cell_layer(r_full, cells, layers, n_cores = 2L)
  extract_cell_layer(r_full, rep(cells, 1000), rep(layers, 1000), n_cores = 2L)
  expect_length(fun_size, 2L)
  expect_identical(fun_size[2], fun_size[1])
  # nor does the function sent by crop_vrt_parallel() carry the frame of its
  # caller (here one holding a large object)
  fun_size <- numeric(0)
  for (n in c(1, 1e5)) {
    local({
      big <- numeric(n)
      this_file <- vrt_file
      crop_vrt_parallel(
        vrt_file = this_file,
        band_indices = c(1L, 3L),
        var_times = c(-300, -100),
        var_names = c("bio01_-300", "bio01_-100"),
        bio_var_pastclim = "bio01",
        ext = ext_box,
        n_cores = 2L
      )
    })
  }
  expect_length(fun_size, 2L)
  expect_identical(fun_size[2], fun_size[1])
  # nor the terra objects given as ext and crop (a SpatExtent or a
  # SpatVector serialises to about 40 MB, with terra's Rcpp module)
  fun_size <- numeric(0)
  crop_vrt_parallel(
    vrt_file = vrt_file,
    band_indices = c(1L, 3L),
    var_times = c(-300, -100),
    var_names = c("bio01_-300", "bio01_-100"),
    bio_var_pastclim = "bio01",
    ext = ext_box,
    crop = poly,
    n_cores = 2L
  )
  expect_length(fun_size, 1L)
  # 24 kB installed, but the source references of the function (with
  # load_all(), or a package installed with R_KEEP_PKG_SOURCE=yes, as on
  # CI) can add about 1 MB
  expect_lt(fun_size, 1e7)

  # 6. crops written to disk by the workers go to terra's temporary folder
  # (here one set with terraOptions(), and todisk = TRUE to write them); the
  # workers run in this process (parallel_lapply() is still mocked), so they
  # see these options
  terra_tmp <- file.path(tmp, "terra_tmp")
  dir.create(terra_tmp)
  old_terra_opts <- terra::terraOptions(print = FALSE)[c("tempdir", "todisk")]
  on.exit(
    terra::terraOptions(
      tempdir = old_terra_opts$tempdir,
      todisk = old_terra_opts$todisk
    ),
    add = TRUE
  )
  terra::terraOptions(tempdir = terra_tmp, todisk = TRUE)
  r_disk <- crop_vrt_parallel(
    vrt_file = vrt_file,
    band_indices = c(1L, 3L),
    var_times = c(-300, -100),
    var_names = c("bio01_-300", "bio01_-100"),
    bio_var_pastclim = "bio01",
    ext = ext_box,
    n_cores = 2L
  )
  disk_files <- terra::sources(r_disk)
  expect_length(disk_files, 2L)
  # each crop is written once (by terra, in the folder it shares with this
  # process)
  expect_length(list.files(terra_tmp), 2L)
  expect_identical(
    unique(normalizePath(dirname(disk_files))),
    normalizePath(terra_tmp)
  )
  # named like terra's temporary files, so that terra::tmpFiles() finds them
  expect_true(all(
    normalizePath(disk_files) %in%
      normalizePath(terra::tmpFiles(current = TRUE))
  ))
  expect_equal(
    as.vector(terra::values(r_disk)),
    as.vector(terra::values(terra::crop(r_full[[c(1, 3)]], ext_box)))
  )

  # 7. a worker that writes in its own temporary folder (a PSOCK worker on
  # Windows, whose folder is removed when the cluster stops) copies its
  # crops to terra's temporary folder of this process
  worker_tmp <- file.path(tmp, "worker_tmp")
  dir.create(worker_tmp)
  local_mocked_bindings(
    parallel_lapply = function(x, fun, n_cores = 1L) {
      terra::terraOptions(tempdir = worker_tmp)
      on.exit(terra::terraOptions(tempdir = terra_tmp))
      lapply(x, fun)
    }
  )
  r_psock <- crop_vrt_parallel(
    vrt_file = vrt_file,
    band_indices = c(1L, 3L),
    var_times = c(-300, -100),
    var_names = c("bio01_-300", "bio01_-100"),
    bio_var_pastclim = "bio01",
    ext = ext_box,
    n_cores = 2L
  )
  unlink(worker_tmp, recursive = TRUE)
  expect_identical(
    unique(normalizePath(dirname(terra::sources(r_psock)))),
    normalizePath(terra_tmp)
  )
  expect_equal(
    as.vector(terra::values(r_psock)),
    as.vector(terra::values(r_disk))
  )
})

test_that("parallel_lapply() forked workers write without GDAL's threads", {
  skip_on_cran()
  # the workers are forked processes on Linux and macOS only
  skip_on_os("windows")
  tmp <- file.path(tempdir(), "pastclim_fork_write")
  unlink(tmp, recursive = TRUE)
  dir.create(tmp, recursive = TRUE)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)

  # fill GDAL's pool of threads in this process: with terra's default,
  # parallel = TRUE, each compressed block of a write starts a thread, up to
  # terra's 16 threads
  terra::writeRaster(
    terra::rast(nrows = 100, ncols = 200, nlyrs = 4, vals = 1),
    file.path(tmp, "pool.tif")
  )
  old_parallel <- terra::terraOptions(print = FALSE)$parallel
  # each forked worker writes a compressed GeoTIFF, as the workers of
  # crop_vrt_parallel() and make_custom_nc() do when a crop or a resample is
  # too large for memory; this never returned when they wrote with GDAL's
  # threads
  write_in_worker <- function(i) {
    out_f <- file.path(tmp, paste0("worker_", i, ".tif"))
    terra::writeRaster(
      terra::rast(nrows = 100, ncols = 200, nlyrs = 4, vals = i),
      out_f
    )
    out_f
  }
  out_files <- parallel_lapply(1:2, write_in_worker, n_cores = 2L)
  expect_identical(
    vapply(out_files, function(f) max(terra::values(terra::rast(f))), 1),
    c(1, 2)
  )
  # terra's option is unchanged in this process
  expect_identical(terra::terraOptions(print = FALSE)$parallel, old_parallel)

  # the same with GDAL_NUM_THREADS set by the user, which GDAL also uses to
  # write GeoTIFFs with its threads
  old_gdal_threads <- terra::getGDALconfig("GDAL_NUM_THREADS")
  on.exit(
    terra::setGDALconfig("GDAL_NUM_THREADS", old_gdal_threads),
    add = TRUE
  )
  terra::setGDALconfig("GDAL_NUM_THREADS", "ALL_CPUS")
  out_files <- parallel_lapply(3:4, write_in_worker, n_cores = 2L)
  expect_identical(
    vapply(out_files, function(f) max(terra::values(terra::rast(f))), 1),
    c(3, 4)
  )
  # the option is unchanged in this process
  expect_identical(
    unname(terra::getGDALconfig("GDAL_NUM_THREADS")),
    "ALL_CPUS"
  )
})

test_that("forked workers write their crops to disk without hanging", {
  skip_on_cran()
  # the workers are forked processes on Linux and macOS only
  skip_on_os("windows")
  tmp <- file.path(tempdir(), "pastclim_vrt_par_fork")
  unlink(tmp, recursive = TRUE)
  dir.create(tmp, recursive = TRUE)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)

  # writing a compressed GeoTIFF of several blocks makes GDAL start its pool
  # of threads in this process (with terra's default, parallel = TRUE)
  src <- file.path(tmp, "src.tif")
  terra::writeRaster(
    terra::rast(nrows = 100, ncols = 200, nlyrs = 4, vals = 1),
    src
  )
  # the crops are written to disk by the forked workers, in terra's
  # temporary folder
  terra_tmp <- file.path(tmp, "terra_tmp")
  dir.create(terra_tmp)
  old_terra_opts <- terra::terraOptions(print = FALSE)[c("tempdir", "todisk")]
  on.exit(
    terra::terraOptions(
      tempdir = old_terra_opts$tempdir,
      todisk = old_terra_opts$todisk
    ),
    add = TRUE
  )
  terra::terraOptions(tempdir = terra_tmp, todisk = TRUE)
  ext_box <- terra::ext(-120, 80, -50, 60)
  # when the workers wrote with GDAL's threads, this call never returned
  r_fork <- crop_vrt_parallel(
    vrt_file = src,
    band_indices = 1:4,
    var_times = 1:4,
    var_names = paste0("b", 1:4),
    bio_var_pastclim = "bio01",
    ext = ext_box,
    n_cores = 2L
  )
  expect_true(all(
    normalizePath(dirname(terra::sources(r_fork))) == normalizePath(terra_tmp)
  ))
  # the files of the forked workers are used as they are, not copied
  expect_length(list.files(terra_tmp), length(unique(terra::sources(r_fork))))
  expect_equal(
    as.vector(terra::values(r_fork)),
    as.vector(terra::values(terra::crop(terra::rast(src), ext_box)))
  )
})

test_that("parallel n_cores matches serial on tiny live CHELSA VSI chunks", {
  skip_on_cran()
  skip_if_offline()

  data_path <- file.path(tempdir(), "pastclim_vsi_par_live")
  unlink(data_path, recursive = TRUE)
  on.exit(unlink(data_path, recursive = TRUE), add = TRUE)
  # set_data_path() changes the option for the session: restore it on exit
  old_data_path <- getOption("pastclim.data_path")
  on.exit(options(pastclim.data_path = old_data_path), add = TRUE)
  set_data_path(
    path_to_nc = data_path,
    ask = FALSE,
    write_config = FALSE,
    copy_example = FALSE
  )

  tiny_ext <- c(10.0, 10.05, 46.0, 46.05)

  # (skipping the test if a server of CHELSA does not respond)
  skip_on_server_down({
    # 1. make_custom_nc parallel across variables (CHELSA 2.1 present, 1 step)
    out_ser <- file.path(data_path, "c21_ser.nc")
    out_par <- file.path(data_path, "c21_par.nc")
    make_custom_nc(
      bio_variables = c("bio01", "bio12"),
      dataset = "CHELSA_2.1_0.5m_vsi",
      path_to_nc = out_ser,
      ext = tiny_ext,
      n_cores = 1L,
      overwrite = TRUE,
      verbose = FALSE
    )
    make_custom_nc(
      bio_variables = c("bio01", "bio12"),
      dataset = "CHELSA_2.1_0.5m_vsi",
      path_to_nc = out_par,
      ext = tiny_ext,
      n_cores = 2L,
      overwrite = TRUE,
      verbose = FALSE
    )
    expect_true(validate_nc(out_par))
    rs_s <- region_series(
      bio_variables = c("bio01", "bio12"),
      dataset = "custom",
      path_to_nc = out_ser
    )
    rs_p <- region_series(
      bio_variables = c("bio01", "bio12"),
      dataset = "custom",
      path_to_nc = out_par
    )
    expect_equal(
      as.vector(terra::values(rs_p$bio01)),
      as.vector(terra::values(rs_s$bio01))
    )
    expect_equal(
      as.vector(terra::values(rs_p$bio12)),
      as.vector(terra::values(rs_s$bio12))
    )

    # 2. region_series and location_series parallel across bands (TraCE21k)
    download_dataset("CHELSA_trace21k_1.0_0.5m_vsi", bio_variables = "bio01")
    rs_tr_s <- region_series(
      time_bp = c(-100, 0),
      bio_variables = "bio01",
      dataset = "CHELSA_trace21k_1.0_0.5m_vsi",
      ext = tiny_ext,
      n_cores = 1L
    )
    rs_tr_p <- region_series(
      time_bp = c(-100, 0),
      bio_variables = "bio01",
      dataset = "CHELSA_trace21k_1.0_0.5m_vsi",
      ext = tiny_ext,
      n_cores = 2L
    )
    expect_equal(
      as.vector(terra::values(rs_tr_p$bio01)),
      as.vector(terra::values(rs_tr_s$bio01))
    )
    expect_equal(time_bp(rs_tr_p), time_bp(rs_tr_s))

    pts <- data.frame(longitude = c(10.01, 10.03), latitude = c(46.01, 46.03))
    ls_tr_s <- location_series(
      pts,
      time_bp = c(-100, 0),
      bio_variables = "bio01",
      dataset = "CHELSA_trace21k_1.0_0.5m_vsi",
      n_cores = 1L
    )
    ls_tr_p <- location_series(
      pts,
      time_bp = c(-100, 0),
      bio_variables = "bio01",
      dataset = "CHELSA_trace21k_1.0_0.5m_vsi",
      n_cores = 2L
    )
    expect_equal(ls_tr_p, ls_tr_s)
  })
})

test_that("CHELSA 2.1 coarse VSI overview datasets work end-to-end", {
  skip_on_cran()
  skip_if_offline()

  data_path <- file.path(tempdir(), "pastclim_chelsa_ov_live")
  unlink(data_path, recursive = TRUE)
  on.exit(unlink(data_path, recursive = TRUE), add = TRUE)
  # set_data_path() changes the option for the session: restore it on exit
  old_data_path <- getOption("pastclim.data_path")
  on.exit(options(pastclim.data_path = old_data_path), add = TRUE)
  set_data_path(
    path_to_nc = data_path,
    ask = FALSE,
    write_config = FALSE,
    copy_example = FALSE
  )

  # (skipping the test if the server of CHELSA does not respond)
  skip_on_server_down({
    # present 8m_vsi: bio01 + monthly temperature_01 (checks -273.15 C offset)
    expect_true(download_dataset(
      "CHELSA_2.1_8m_vsi",
      bio_variables = c("bio01", "temperature_01")
    ))
    expect_equal(
      get_resolution("CHELSA_2.1_8m_vsi"),
      c(8 / 60, 8 / 60),
      tolerance = 1e-4
    )
    rs_8m <- region_series(
      bio_variables = c("bio01", "temperature_01"),
      dataset = "CHELSA_2.1_8m_vsi",
      ext = c(-2, 12, 45, 53)
    )
    expect_true(all(terra::values(rs_8m$bio01) > -40 &
                      terra::values(rs_8m$bio01) < 40))
    expect_true(all(terra::values(rs_8m$temperature_01) > -40 &
                      terra::values(rs_8m$temperature_01) < 40))

    # future 8m_vsi (3 time slices)
    ds_fut <- "CHELSA_2.1_GFDL-ESM4_ssp126_8m_vsi"
    expect_true(download_dataset(ds_fut, bio_variables = "temperature_01"))
    expect_equal(get_time_ce_steps(ds_fut), c(2025, 2055, 2075))
    pts <- data.frame(longitude = c(0.1, 8.5), latitude = c(51.5, 46.5))
    ls_fut <- location_slice(
      pts,
      time_ce = 2055,
      bio_variables = "temperature_01",
      dataset = ds_fut
    )
    expect_true(all(ls_fut$temperature_01 > -30 & ls_fut$temperature_01 < 30))
  })
})

test_that("with_vrt_check() explains reads of VRTs whose files have moved", {
  # a VRT of two bands from a small local file
  tif_file <- tempfile(fileext = ".tif")
  vrt_file <- tempfile(fileext = ".vrt")
  on.exit(unlink(c(tif_file, vrt_file)), add = TRUE)
  r <- terra::rast(nrows = 4, ncols = 4, vals = 1:16)
  terra::writeRaster(r, tif_file)
  build_vrt_from_template(c(tif_file, tif_file), vrt_file)
  # a VRT of local files has no remote source
  expect_null(vrt_first_remote_source(vrt_file))
  # a read that works is returned unchanged, without any request
  expect_identical(with_vrt_check(1:3, vrt_file), 1:3)
  # without remote sources, the original error is raised again
  expect_error(with_vrt_check(stop("local failure"), vrt_file), "local failure")

  # point the bands to the url of CHELSA-TraCE21k used by pastclim 2.2.0,
  # which no longer exists
  old_url <- paste0(
    "https://os.zhdk.cloud.switch.ch/envicloud/chelsa/chelsa_V1/",
    "chelsa_trace/bio/CHELSA_TraCE21k_bio01_20_V1.0.tif"
  )
  vrt_xml <- xml2::read_xml(vrt_file)
  for (src_node in xml2::xml_find_all(vrt_xml, ".//SourceFilename")) {
    xml2::xml_text(src_node) <- paste0("/vsicurl/", old_url)
    xml2::xml_set_attr(src_node, "relativeToVRT", "0")
  }
  xml2::write_xml(vrt_xml, vrt_file)
  expect_identical(vrt_first_remote_source(vrt_file), old_url)

  # a failed read, with the status of the remote file mocked (no request is
  # made)
  read_with_status <- function(status_code, error = NA) {
    with_mocked_bindings(
      with_vrt_check(stop("cannot read values"), vrt_file),
      url_status = function(urls, ...) {
        data.frame(url = urls, status_code = status_code, error = error)
      }
    )
  }
  # a server that does not answer, or answers with an error of its own, may
  # be down: the error names it and says to try again later
  err <- expect_error(
    read_with_status(0L, "Timeout was reached [os.zhdk.cloud.switch.ch]"),
    paste0(
      "^the remote files of .* cannot be read:\nthe server ",
      "os.zhdk.cloud.switch.ch cannot be reached.*Timeout was reached.*",
      "try again later.*The original error was: cannot read values$"
    ),
    class = "pastclim_server_down"
  )
  expect_no_match(conditionMessage(err), "clean_data_path")
  expect_error(
    read_with_status(503L),
    "answered with an error \\(HTTP status 503\\).*try again later",
    class = "pastclim_server_down"
  )
  # a file that is not on the server: the VRT is obsolete
  err <- expect_error(
    read_with_status(404L),
    paste0(
      "HTTP status 404.*restart R.*clean_data_path.*download_dataset",
      ".*cannot read values"
    )
  )
  expect_false(inherits(err, "pastclim_server_down"))
  # a file that can be reached: the original error
  expect_error(read_with_status(200L), "^cannot read values$")

  skip_if_not_checking_urls()
  # the server of the old url is that of the current files: skip the test if
  # it does not respond (the old url gives 404, a server that works)
  skip_if_server_down(
    sub("envicloud/chelsa/chelsa_V1", "chelsav1", old_url)
  )
  # the failed read is explained, and the original error kept
  expect_error(
    with_vrt_check(stop("cannot read values"), vrt_file),
    paste0(
      "HTTP status 404.*restart R.*clean_data_path.*download_dataset",
      ".*cannot read values"
    )
  )
  # also when extracting locations from a series of the old VRT
  old_series <- terra::sds(list(bio01 = terra::rast(vrt_file)))
  time_bp(old_series) <- c(0, -100)
  expect_error(
    suppressWarnings(location_slice_from_region_series(
      x = data.frame(longitude = 0, latitude = 0),
      time_bp = 0,
      region_series = old_series,
      nn_interpol = FALSE
    )),
    "HTTP status 404"
  )
  # a source that can be reached gives the original error
  vrt_xml <- xml2::read_xml(vrt_file)
  for (src_node in xml2::xml_find_all(vrt_xml, ".//SourceFilename")) {
    xml2::xml_text(src_node) <- paste0(
      "/vsicurl/", sub("envicloud/chelsa/chelsa_V1", "chelsav1", old_url)
    )
  }
  xml2::write_xml(vrt_xml, vrt_file)
  expect_error(
    with_vrt_check(stop("another failure"), vrt_file),
    "^another failure$"
  )
})
