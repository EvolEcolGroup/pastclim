#' Build a custom local netcdf file for a region
#'
#' Extract a regional subset (and optional time subset or coarser resampling)
#' from a `pastclim` dataset and save all requested variables into a single
#' compressed netcdf-4 file that can be read directly via
#' `dataset = "custom"` in [region_series()], [region_slice()],
#' [location_series()], and [location_slice()]. This is especially useful for
#' large virtual (`*_vsi`) datasets such as CHELSA 2.1 and CHELSA-TraCE21k so
#' that remote tiles are downloaded only once and then queried rapidly from
#' local disk.
#'
#' @param bio_variables character vector of variable names to extract (use
#'   [get_vars_for_dataset()] to list available variables).
#' @param dataset string defining the source dataset (a list of possible values
#'   can be obtained with [list_available_datasets()]). Cannot be `"custom"`.
#'   For virtual (`*_vsi`) datasets, any missing `.vrt` files in
#'   [get_data_path()] are created automatically via [download_dataset()];
#'   non-virtual datasets must already be downloaded.
#' @param path_to_nc path to the output netcdf file (`.nc`) to be created.
#'   Parent directories are created if they do not exist.
#' @param time_bp time slices in years before present (negative values
#'   represent time before present, positive values time in the future). Can be
#'   a numeric vector of times present in the dataset, a list with `min` and
#'   `max` elements setting the range of values, or `NULL` (default) to include
#'   all available time steps. See [get_time_bp_steps()].
#' @param time_ce time slices in years CE (see `time_bp` for options). Only one
#'   of `time_bp` or `time_ce` should be provided. See [get_time_ce_steps()].
#' @param ext an optional extent, coded as a numeric vector of length 4
#'   (`c(xmin, xmax, ymin, ymax)`) or a [terra::SpatExtent] object. If `NULL`,
#'   the full extent (or the extent of `crop`, if provided) is used.
#' @param crop an optional polygon used to crop and mask the reconstructions.
#'   Can be a [terra::SpatVector], [`sf::sf`], [`sf::sfc`], or
#'   [`sf::sfg`][sf::st] object.
#' @param target_res optional positive numeric value (length 1 for square
#'   cells, or length 2 for `c(xres, yres)`), in degrees, to resample the
#'   extracted rasters to a coarser resolution before writing. Continuous
#'   variables are resampled with bilinear interpolation; categorical `biome`
#'   is resampled with nearest neighbour. If `target_res` is finer than or
#'   equal to the native resolution, resampling is skipped with a warning.
#' @param overwrite logical; if `FALSE` (default), an existing `path_to_nc` is
#'   preserved: variables already present in `path_to_nc` are skipped, and any
#'   missing requested variables are fetched and merged alongside the existing
#'   ones (after verifying matching dimensions). Already-downloaded per-variable
#'   temporary files in `temp_dir` are also reused so interrupted runs can
#'   resume. If `TRUE`, any existing `path_to_nc` and matching temporary files
#'   are removed and rebuilt from scratch.
#' @param keep_temp logical; if `FALSE` (default), per-variable temporary
#'   netcdf files are deleted once `path_to_nc` has been successfully written
#'   (and `temp_dir` is removed if empty). If `TRUE`, temporary files are kept
#'   on disk.
#' @param temp_dir optional directory for per-variable temporary `.nc` files.
#'   If `NULL` (default), a sibling directory named
#'   `<path_to_nc_without_ext>_temp` is used so partial downloads persist
#'   across R sessions if a run is interrupted.
#' @param max_mem_gb positive numeric memory budget in gigabytes used when
#'   `strategy = NULL` to decide whether to fetch all variables in a single
#'   [region_series()] call or one variable at a time (default `4`).
#' @param strategy optional character string overriding the automatic fetch
#'   strategy: `NULL` (default, automatic), `"single"` (fetch all missing
#'   variables in one [region_series()] call), or `"per_variable"` (fetch one
#'   variable at a time).
#' @param compression integer between `0` (no compression) and `9` (maximum
#'   deflate compression) for the output netcdf-4 file (default `5`).
#' @param verbose logical; if `TRUE` (default), print progress messages.
#' @param n_cores positive integer giving the number of parallel worker
#'   processes used when fetching from virtual (`.vrt`) datasets such as CHELSA
#'   `*_vsi` (default `1`, sequential). With the `"single"` fetch strategy,
#'   when multiple variables are requested with fewer time steps than
#'   `n_cores` (e.g. CHELSA 2.1 present or future), variables are fetched
#'   concurrently; otherwise time steps within each variable are cropped in
#'   parallel (with `"per_variable"`, one variable at a time, to limit peak
#'   memory). Ignored for non-VRT datasets.
#'
#' @details
#' ## Resuming interrupted runs
#' Each requested variable is written to its own temporary netcdf file in
#' `temp_dir` immediately after extraction (using atomic writes via a `.tmp.nc`
#' file so partial writes are never mistaken for completed variables). If a
#' long download is interrupted, re-running the same `make_custom_nc()` call
#' with `overwrite = FALSE` skips variables whose temporary files already exist
#' and resumes with the remaining ones.
#'
#' ## Fetch strategy
#' When `strategy = NULL`, the function estimates the uncompressed in-memory
#' footprint of the extraction as
#' `n_vars * n_timesteps * n_cells * 4` bytes (32-bit floats, ignoring any
#' polygon mask so the estimate errs on the safe side). If the estimate does
#' not exceed `0.5 * max_mem_gb`, all missing variables are retrieved in a
#' single [region_series()] call (`"single"`); otherwise variables are fetched
#' one at a time (`"per_variable"`) to limit peak memory usage. With
#' `n_cores > 1`, variables are fetched concurrently only with `"single"`,
#' whose memory budget allows all of them at once.
#'
#' ## File structure and metadata
#' Once all per-variable temporary files are available, they are merged in a
#' single pass via `ncdf4` so that all variables share common `longitude`,
#' `latitude`, and `time` dimensions without holding all variables in memory
#' simultaneously. Variable long names and units are copied from `pastclim`'s
#' dataset metadata, and provenance metadata (`created_by`, `pastclim_version`,
#' `source_dataset`, `created_date`, and `target_res` if used) are stored as
#' global netcdf attributes. The resulting file passes [validate_nc()] and can
#' be passed directly to `region_series(dataset = "custom", path_to_nc = ...)`.
#'
#' @returns Invisibly, a list of metadata describing the created file:
#'   `path_to_nc`, `dataset`, `bio_variables`, `time_bp`, `ext`, `target_res`,
#'   `fetch_strategy`, `est_size_gb`, `temp_dir`, and `created`.
#'
#' @seealso [region_series()], [validate_nc()], [download_dataset()],
#'   [get_vars_for_dataset()], [get_time_bp_steps()]
#'
#' @examples
#' \dontshow{
#' old_path <- getOption("pastclim.data_path")
#' tmp_data <- file.path(tempdir(), "pastclim_make_custom_nc_ex")
#' unlink(tmp_data, recursive = TRUE)
#' set_data_path(
#'   path_to_nc = tmp_data,
#'   ask = FALSE,
#'   write_config = FALSE,
#'   copy_example = TRUE
#' )
#' }
#' # Build a regional custom netcdf from the bundled Example dataset
#' out_nc <- file.path(tempdir(), "europe_example.nc")
#' make_custom_nc(
#'   bio_variables = c("bio01", "bio12"),
#'   dataset = "Example",
#'   path_to_nc = out_nc,
#'   time_bp = c(-20000, -10000, 0),
#'   ext = region_extent$Europe,
#'   overwrite = TRUE,
#'   verbose = FALSE
#' )
#'
#' # Read it back as a custom pastclim dataset
#' custom_rs <- region_series(
#'   bio_variables = c("bio01", "bio12"),
#'   dataset = "custom",
#'   path_to_nc = out_nc
#' )
#' custom_rs
#'
#' \dontrun{
#' # Example with a virtual CHELSA dataset (downloads only the cropped extent)
#' chelsa_nc <- file.path(tempdir(), "alps_chelsa.nc")
#' make_custom_nc(
#'   bio_variables = c("bio01", "bio12"),
#'   dataset = "CHELSA_2.1_0.5m_vsi",
#'   path_to_nc = chelsa_nc,
#'   ext = c(10.0, 10.1, 46.0, 46.1),
#'   overwrite = TRUE
#' )
#' unlink(chelsa_nc)
#' }
#' \dontshow{
#' unlink(out_nc)
#' unlink(tmp_data, recursive = TRUE)
#' options(pastclim.data_path = old_path)
#' }
#'
#' @export
make_custom_nc <- function(
  bio_variables,
  dataset,
  path_to_nc,
  time_bp = NULL,
  time_ce = NULL,
  ext = NULL,
  crop = NULL,
  target_res = NULL,
  overwrite = FALSE,
  keep_temp = FALSE,
  temp_dir = NULL,
  max_mem_gb = 4,
  strategy = NULL,
  compression = 5,
  verbose = TRUE,
  n_cores = 1L
) {
  # ---------------------------------------------------------------------------
  # Input validation
  # ---------------------------------------------------------------------------
  n_cores <- validate_n_cores(n_cores)
  if (!is.character(bio_variables) || length(bio_variables) == 0 ||
        any(is.na(bio_variables)) || any(!nzchar(bio_variables))) {
    stop("bio_variables must be a non-empty character vector")
  }
  bio_variables <- unique(bio_variables)

  if (!is.character(dataset) || length(dataset) != 1 || is.na(dataset) ||
        !nzchar(dataset)) {
    stop("dataset must be a single non-empty character string")
  }
  if (identical(dataset, "custom")) {
    stop("dataset cannot be 'custom'; specify a standard pastclim dataset")
  }
  check_available_dataset(dataset)
  check_available_variable(bio_variables, dataset)

  if (!is.character(path_to_nc) || length(path_to_nc) != 1 ||
        is.na(path_to_nc) || !nzchar(path_to_nc)) {
    stop("path_to_nc must be a single non-empty file path")
  }

  if (!is.logical(overwrite) || length(overwrite) != 1 || is.na(overwrite)) {
    stop("overwrite must be TRUE or FALSE")
  }
  if (!is.logical(keep_temp) || length(keep_temp) != 1 || is.na(keep_temp)) {
    stop("keep_temp must be TRUE or FALSE")
  }
  if (!is.logical(verbose) || length(verbose) != 1 || is.na(verbose)) {
    stop("verbose must be TRUE or FALSE")
  }

  if (!is.null(strategy)) {
    if (!is.character(strategy) || length(strategy) != 1 ||
          !strategy %in% c("single", "per_variable")) {
      stop("strategy must be NULL (auto), 'single', or 'per_variable'")
    }
  }

  if (!is.null(target_res)) {
    if (!is.numeric(target_res) || !length(target_res) %in% c(1L, 2L) ||
          any(!is.finite(target_res)) || any(target_res <= 0)) {
      stop(
        "target_res must be a positive numeric value of length 1 or 2 ",
        "(in degrees)"
      )
    }
  }

  if (!is.numeric(max_mem_gb) || length(max_mem_gb) != 1 ||
        !is.finite(max_mem_gb) || max_mem_gb <= 0) {
    stop("max_mem_gb must be a single positive numeric value")
  }

  if (!is.numeric(compression) || length(compression) != 1 ||
        !is.finite(compression) || compression < 0 || compression > 9 ||
        compression != floor(compression)) {
    stop("compression must be an integer between 0 and 9")
  }
  compression <- as.integer(compression)

  time_bp_req <- check_time_vars(time_bp = time_bp, time_ce = time_ce)

  if (!is.null(ext)) {
    if (!any(
      inherits(ext, "SpatExtent"),
      all(is.numeric(ext), length(ext) == 4)
    )) {
      stop(
        "ext should be a numeric vector of length 4 or a ",
        "terra::SpatExtent object created with terra::ext"
      )
    }
    if (is.numeric(ext)) {
      ext <- terra::ext(ext)
    }
  }

  if (!is.null(crop)) {
    if (!any(
      inherits(crop, "SpatVector"),
      inherits(crop, "sf"),
      inherits(crop, "sfc"),
      inherits(crop, "sfg")
    )) {
      stop(
        "crop should be a terra::SpatVector or an sf::sf, sf::sfc, ",
        "or sf::sfg object"
      )
    }
    if (!inherits(crop, "SpatVector")) {
      crop <- terra::vect(crop)
    }
  }

  if (is.null(temp_dir)) {
    temp_dir <- paste0(tools::file_path_sans_ext(path_to_nc), "_temp")
  } else {
    if (!is.character(temp_dir) || length(temp_dir) != 1 ||
          is.na(temp_dir) || !nzchar(temp_dir)) {
      stop("temp_dir must be NULL or a single non-empty directory path")
    }
  }

  # ---------------------------------------------------------------------------
  # Ensure dataset variables are available (auto-create VRTs for *_vsi)
  # ---------------------------------------------------------------------------
  is_vsi <- substr(dataset, nchar(dataset) - 2, nchar(dataset)) == "vsi"
  if (is_vsi) {
    data_path <- get_data_path()
    missing_vrt_vars <- bio_variables[vapply(
      bio_variables,
      function(v) {
        !file.exists(file.path(data_path, get_var_meta(v, dataset)$file_name))
      },
      logical(1)
    )]
    if (length(missing_vrt_vars) > 0) {
      if (verbose) {
        message(
          "Creating virtual raster(s) for ", dataset, ": ",
          paste(missing_vrt_vars, collapse = ", ")
        )
      }
      download_dataset(dataset = dataset, bio_variables = missing_vrt_vars)
    }
  } else {
    check_var_downloaded(bio_variables, dataset)
  }

  # ---------------------------------------------------------------------------
  # Resolve requested time steps upfront (fails fast on invalid times)
  # ---------------------------------------------------------------------------
  avail_times <- get_time_bp_steps(dataset = dataset)
  if (is.null(time_bp_req)) {
    time_steps <- avail_times
  } else {
    time_idx <- time_bp_to_i_series(
      time_bp = time_bp_req,
      time_steps = avail_times
    )
    time_steps <- avail_times[time_idx]
  }

  # ---------------------------------------------------------------------------
  # Prepare output and temporary paths; determine which variables to process
  # ---------------------------------------------------------------------------
  out_dir <- dirname(path_to_nc)
  if (!dir.exists(out_dir)) {
    dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  }

  out_stem <- tools::file_path_sans_ext(basename(path_to_nc))
  temp_paths <- file.path(
    temp_dir,
    paste0(bio_variables, "_", out_stem, ".nc")
  )
  names(temp_paths) <- bio_variables

  if (overwrite) {
    if (file.exists(path_to_nc)) {
      unlink(path_to_nc)
    }
    stale_temps <- temp_paths[file.exists(temp_paths)]
    if (length(stale_temps) > 0) {
      unlink(stale_temps)
    }
    existing_vars <- character(0)
  } else if (file.exists(path_to_nc)) {
    nc_existing <- ncdf4::nc_open(path_to_nc)
    existing_vars <- names(nc_existing$var)
    ncdf4::nc_close(nc_existing)
  } else {
    existing_vars <- character(0)
  }

  vars_needed <- setdiff(bio_variables, existing_vars)

  # Estimate memory footprint and choose fetch strategy
  vars_for_est <- if (length(vars_needed) > 0) vars_needed else bio_variables
  fetch_strategy <- choose_fetch_strategy(
    dataset = dataset,
    bio_variables = vars_for_est,
    time_steps = time_steps,
    ext = ext,
    crop = crop,
    max_mem_gb = max_mem_gb
  )

  if (!is.null(strategy) && strategy != fetch_strategy$strategy) {
    if (verbose) {
      message(sprintf(
        "Auto fetch strategy was '%s' (est. %.2f GB); overridden to '%s'.",
        fetch_strategy$strategy, fetch_strategy$est_gb, strategy
      ))
    }
    fetch_strategy$strategy <- strategy
  }

  if (length(vars_needed) == 0) {
    if (verbose) {
      message(
        "All requested variable(s) already present in ", basename(path_to_nc),
        " (overwrite = FALSE); nothing to do."
      )
    }
    metadata <- list(
      path_to_nc = path_to_nc,
      dataset = dataset,
      bio_variables = existing_vars,
      time_bp = time_steps,
      ext = if (!is.null(ext)) as.vector(ext) else NULL,
      target_res = target_res,
      fetch_strategy = fetch_strategy$strategy,
      est_size_gb = fetch_strategy$est_gb,
      temp_dir = if (keep_temp) temp_dir else NULL,
      created = Sys.time()
    )
    return(invisible(metadata))
  }

  if (verbose) {
    res_label <- if (is.null(target_res)) {
      "native"
    } else {
      paste0(paste(target_res, collapse = " x "), " deg (resampled)")
    }
    message(
      "Creating custom netCDF: ", basename(path_to_nc), "\n",
      "  Dataset:    ", dataset, "\n",
      "  Variables:  ", length(vars_needed), " to add",
      if (length(existing_vars) > 0) {
        paste0(" (", length(existing_vars), " existing)")
      } else {
        ""
      }, "\n",
      "  Time steps: ", length(time_steps), "\n",
      "  Est. size:  ", round(fetch_strategy$est_gb, 2), " GB\n",
      "  Strategy:   ", fetch_strategy$strategy,
      if (!is.null(strategy)) " (manual)" else " (auto)", "\n",
      "  Resolution: ", res_label
    )
  }

  # ---------------------------------------------------------------------------
  # Fetch missing variables into per-variable temporary .nc files
  # ---------------------------------------------------------------------------
  vars_cached <- vars_needed[file.exists(temp_paths[vars_needed])]
  vars_to_fetch <- setdiff(vars_needed, vars_cached)

  if (length(vars_cached) > 0 && verbose) {
    message(sprintf(
      "Skipping %d already-cached temporary variable(s): %s",
      length(vars_cached),
      paste(vars_cached, collapse = ", ")
    ))
  }

  if (length(vars_to_fetch) > 0) {
    if (!dir.exists(temp_dir)) {
      dir.create(temp_dir, recursive = TRUE, showWarnings = FALSE)
    }

    # how to fetch them: concurrently across variables, in a single call, or
    # one variable at a time
    fetch_mode <- choose_fetch_mode(
      strategy = fetch_strategy$strategy,
      n_cores = n_cores,
      is_vsi = is_vsi,
      n_vars = length(vars_to_fetch),
      n_steps = length(time_steps)
    )
    if (fetch_mode == "parallel_variables") {
      # parallelize across variables when each variable has few time steps
      fetch_vars_parallel(
        vars_to_fetch = vars_to_fetch,
        time_steps = time_steps,
        dataset = dataset,
        ext = ext,
        crop = crop,
        temp_paths = temp_paths,
        compression = compression,
        target_res = target_res,
        n_cores = n_cores,
        verbose = verbose
      )
    } else if (fetch_mode == "single") {
      fetch_single_call(
        vars_to_fetch = vars_to_fetch,
        time_steps = time_steps,
        dataset = dataset,
        ext = ext,
        crop = crop,
        temp_paths = temp_paths,
        compression = compression,
        target_res = target_res,
        n_cores = n_cores,
        verbose = verbose
      )
    } else {
      fetch_per_variable(
        vars_to_fetch = vars_to_fetch,
        time_steps = time_steps,
        dataset = dataset,
        ext = ext,
        crop = crop,
        temp_paths = temp_paths,
        compression = compression,
        target_res = target_res,
        n_cores = n_cores,
        verbose = verbose
      )
    }
  }

  # ---------------------------------------------------------------------------
  # Merge per-variable temp files (and any existing vars) into path_to_nc
  # ---------------------------------------------------------------------------
  all_vars <- merge_temp_to_nc(
    vars_needed = vars_needed,
    existing_vars = existing_vars,
    temp_paths = temp_paths,
    path_to_nc = path_to_nc,
    dataset = dataset,
    target_res = target_res,
    compression = compression,
    verbose = verbose
  )

  # ---------------------------------------------------------------------------
  # Clean up temporary files unless keep_temp = TRUE
  # ---------------------------------------------------------------------------
  if (!keep_temp) {
    unlink(temp_paths[file.exists(temp_paths)])
    if (dir.exists(temp_dir) &&
          length(list.files(temp_dir, all.files = TRUE, no.. = TRUE)) == 0) {
      unlink(temp_dir, recursive = TRUE)
    }
  } else if (verbose) {
    message("Temporary per-variable files kept in: ", temp_dir)
  }

  metadata <- list(
    path_to_nc = path_to_nc,
    dataset = dataset,
    bio_variables = all_vars,
    time_bp = time_steps,
    ext = if (!is.null(ext)) as.vector(ext) else NULL,
    target_res = target_res,
    fetch_strategy = fetch_strategy$strategy,
    est_size_gb = fetch_strategy$est_gb,
    temp_dir = if (keep_temp) temp_dir else NULL,
    created = Sys.time()
  )

  invisible(metadata)
}


#' Choose fetch strategy for make_custom_nc()
#'
#' Estimates the uncompressed float32 memory footprint of extracting
#' `bio_variables` across `time_steps` and the target spatial extent, and
#' chooses `"single"` or `"per_variable"` relative to `max_mem_gb`.
#'
#' @noRd
choose_fetch_strategy <- function(
  dataset,
  bio_variables,
  time_steps,
  ext = NULL,
  crop = NULL,
  max_mem_gb = 4,
  threshold_fraction = 0.5
) {
  # dataset resolution (xres, yres) in degrees
  res_xy <- tryCatch(
    as.numeric(get_resolution(dataset)),
    error = function(e) c(0.5, 0.5)
  )
  if (length(res_xy) == 1) {
    res_xy <- c(res_xy, res_xy)
  }
  if (length(res_xy) != 2 || any(!is.finite(res_xy)) || any(res_xy <= 0)) {
    res_xy <- c(0.5, 0.5)
  }

  # determine target bounding box from ext / crop / full dataset extent
  if (!is.null(ext) && !is.null(crop)) {
    bb <- terra::intersect(ext, terra::ext(crop))
    if (is.null(bb)) {
      stop("ext and crop do not overlap")
    }
  } else if (!is.null(ext)) {
    bb <- ext
  } else if (!is.null(crop)) {
    bb <- terra::ext(crop)
  } else {
    bb <- tryCatch(
      {
        first_meta <- get_var_meta(bio_variables[1], dataset)
        first_file <- file.path(get_data_path(), first_meta$file_name)
        terra::ext(terra::rast(first_file, subds = 1))
      },
      error = function(e) terra::ext(-180, 180, -90, 90)
    )
  }

  lon_range <- as.numeric(terra::xmax(bb) - terra::xmin(bb))
  lat_range <- as.numeric(terra::ymax(bb) - terra::ymin(bb))

  n_cells <- max(1, (lon_range / res_xy[1]) * (lat_range / res_xy[2]))
  n_vars <- length(bio_variables)
  n_times <- length(time_steps)

  # estimated uncompressed footprint in GB (float32 = 4 bytes per value)
  est_gb <- as.numeric((n_vars * n_times * n_cells * 4) / (1024^3))
  threshold <- as.numeric(max_mem_gb * threshold_fraction)
  strategy <- if (est_gb <= threshold) "single" else "per_variable"

  list(
    strategy = strategy,
    est_gb = est_gb,
    threshold = threshold,
    n_cells = n_cells
  )
}


#' Choose how make_custom_nc() fetches the missing variables
#'
#' Variables are fetched concurrently (one per worker process) only from
#' virtual datasets, when there are several of them, each with fewer time
#' steps than `n_cores` (so cropping their time steps in parallel would leave
#' workers idle), and when the fetch strategy is `"single"`, whose memory
#' budget allows all the variables at once. `"per_variable"`, chosen
#' automatically or by the user to limit peak memory, always fetches one
#' variable at a time.
#'
#' @param strategy the fetch strategy, `"single"` or `"per_variable"`
#' @param n_cores the number of worker processes
#' @param is_vsi whether the dataset is virtual (`*_vsi`)
#' @param n_vars the number of variables to fetch
#' @param n_steps the number of time steps of each variable
#' @returns `"parallel_variables"`, `"single"` or `"per_variable"`
#' @noRd
choose_fetch_mode <- function(strategy, n_cores, is_vsi, n_vars, n_steps) {
  if (strategy == "single" && n_cores > 1L && is_vsi && n_vars > 1L &&
        n_steps < n_cores) {
    "parallel_variables"
  } else {
    strategy
  }
}


#' Fetch all requested variables in a single region_series() call
#'
#' @noRd
fetch_single_call <- function(
  vars_to_fetch,
  time_steps,
  dataset,
  ext,
  crop,
  temp_paths,
  compression,
  target_res,
  n_cores = 1L,
  verbose = TRUE
) {
  n_total <- length(vars_to_fetch)
  if (verbose) {
    message(sprintf(
      "Fetching %d variable(s) in a single call: %s",
      n_total,
      paste(vars_to_fetch, collapse = ", ")
    ))
  }

  climate_all <- region_series(
    time_bp = time_steps,
    bio_variables = vars_to_fetch,
    dataset = dataset,
    ext = ext,
    crop = crop,
    n_cores = n_cores
  )

  for (i in seq_along(vars_to_fetch)) {
    bio_var <- vars_to_fetch[i]
    write_var_to_temp(
      r = climate_all[[bio_var]],
      bio_var = bio_var,
      dataset = dataset,
      outpath = temp_paths[[bio_var]],
      compression = compression,
      target_res = target_res,
      verbose = verbose
    )
  }
}


#' Fetch requested variables one at a time
#'
#' @noRd
fetch_per_variable <- function(
  vars_to_fetch,
  time_steps,
  dataset,
  ext,
  crop,
  temp_paths,
  compression,
  target_res,
  n_cores = 1L,
  verbose = TRUE
) {
  n_total <- length(vars_to_fetch)

  for (i in seq_along(vars_to_fetch)) {
    bio_var <- vars_to_fetch[i]
    if (verbose) {
      message(sprintf(
        "Fetching variable %d/%d: %s",
        i, n_total, bio_var
      ))
    }

    climate <- region_series(
      time_bp = time_steps,
      bio_variables = bio_var,
      dataset = dataset,
      ext = ext,
      crop = crop,
      n_cores = n_cores
    )

    write_var_to_temp(
      r = climate[[bio_var]],
      bio_var = bio_var,
      dataset = dataset,
      outpath = temp_paths[[bio_var]],
      compression = compression,
      target_res = target_res,
      verbose = verbose
    )

    rm(climate)
    gc()
  }
}


#' Fetch multiple VSI variables concurrently and write each to its temp .nc file
#'
#' If the reads fail because the remote files cannot be reached (e.g. their
#' server is down), the error says why, as in `with_vrt_check()`.
#'
#' @noRd
fetch_vars_parallel <- function(
  vars_to_fetch,
  time_steps,
  dataset,
  ext,
  crop,
  temp_paths,
  compression,
  target_res,
  n_cores,
  verbose = TRUE
) {
  n_workers <- min(as.integer(n_cores), length(vars_to_fetch))
  if (verbose) {
    message(sprintf(
      "Fetching %d variable(s) in parallel across %d worker(s): %s",
      length(vars_to_fetch),
      n_workers,
      paste(vars_to_fetch, collapse = ", ")
    ))
  }

  data_path <- get_data_path()
  ext_vec <- if (!is.null(ext)) as.vector(ext) else NULL
  crop_packed <- if (!is.null(crop)) terra::wrap(crop) else NULL
  # the GDAL options for the workers, keeping any set by the user
  vsi_opts <- vsi_worker_gdal_opts()

  # check target_res against native resolution in parent so warnings surface
  if (!is.null(target_res)) {
    native_res <- get_resolution(dataset)
    target_res_xy <- if (length(target_res) == 1L) {
      c(target_res, target_res)
    } else {
      target_res
    }
    if (any(target_res_xy <= native_res)) {
      warning(sprintf(
        paste0(
          "target_res (%s deg) is finer than or equal to native resolution ",
          "(%.4f x %.4f deg); skipping resampling"
        ),
        paste(round(target_res_xy, 4), collapse = " x "),
        native_res[1], native_res[2]
      ))
      target_res <- NULL
    }
  }

  # assemble plain-data job specs so Windows PSOCK workers need no pastclim
  # options or unexported helpers
  jobs <- lapply(vars_to_fetch, function(v) {
    var_meta <- get_var_meta(v, dataset)
    vrt_file <- file.path(data_path, var_meta$file_name)
    vrt_meta <- vrt_get_meta(vrt_file)
    band_idx <- match(time_steps, vrt_meta$time_bp)
    var_longname <- as.character(var_meta$long_name[1])
    if (is.na(var_longname) || !nzchar(var_longname)) {
      var_longname <- v
    }
    var_units <- as.character(var_meta$units[1])
    if (is.na(var_units)) {
      var_units <- ""
    }
    list(
      bio_var = v,
      vrt_file = vrt_file,
      band_idx = band_idx,
      time_steps = time_steps,
      var_longname = var_longname,
      var_units = var_units,
      outpath = temp_paths[[v]]
    )
  })

  worker_fn <- function(job) {
    for (k in names(vsi_opts)) {
      terra::setGDALconfig(k, vsi_opts[[k]])
    }
    r <- terra::rast(job$vrt_file)[[job$band_idx]]
    if (!is.null(ext_vec)) {
      r <- terra::crop(r, terra::ext(ext_vec))
    }
    if (!is.null(crop_packed)) {
      crop_v <- terra::unwrap(crop_packed)
      terra::crs(crop_v) <- terra::crs(r)
      r <- terra::crop(r, crop_v, mask = TRUE)
    }
    if (!is.null(target_res)) {
      native_res <- terra::res(r)
      target_res_xy <- if (length(target_res) == 1L) {
        c(target_res, target_res)
      } else {
        target_res
      }
      if (!any(target_res_xy <= native_res)) {
        template <- terra::rast(
          extent = terra::ext(r),
          res = target_res_xy,
          crs = terra::crs(r)
        )
        method <- if (job$bio_var == "biome") "near" else "bilinear"
        r <- terra::resample(r, template, method = method)
      }
    }
    # set BP time axis (terra stores years from 0 AD) and layer names
    terra::time(r, tstep = "years") <- job$time_steps + 1950
    names(r) <- paste(job$bio_var, job$time_steps, sep = "_")

    tmp_file <- paste0(tools::file_path_sans_ext(job$outpath), ".tmp.nc")
    on.exit(if (file.exists(tmp_file)) unlink(tmp_file), add = TRUE)
    terra::writeCDF(
      r,
      filename = tmp_file,
      varname = job$bio_var,
      longname = job$var_longname,
      unit = job$var_units,
      overwrite = TRUE,
      compression = compression
    )
    moved <- file.rename(tmp_file, job$outpath)
    if (!moved) {
      ok <- file.copy(tmp_file, job$outpath, overwrite = TRUE)
      unlink(tmp_file)
      if (!ok) {
        stop("Failed to move temporary file to ", job$outpath)
      }
    }
    job$outpath
  }

  # (explaining the error if the remote files of the VRTs cannot be reached,
  # e.g. because their server is down)
  with_vrt_check(
    parallel_lapply(jobs, worker_fn, n_cores = n_workers),
    vrt_file = jobs[[1]]$vrt_file
  )

  if (verbose) {
    for (v in vars_to_fetch) {
      size_mb <- round(file.info(temp_paths[[v]])$size / 1024^2, 2)
      message(sprintf(
        "  Saved %s (%.2f MB)", basename(temp_paths[[v]]), size_mb
      ))
    }
  }
}


#' Write a single variable SpatRaster to a temporary netCDF file
#'
#' Applies optional resampling, preserves CF-compliant time and variable
#' metadata, and writes atomically via a `.tmp.nc` file so interrupted writes
#' cannot be mistaken for completed variables.
#'
#' @noRd
write_var_to_temp <- function(
  r,
  bio_var,
  dataset,
  outpath,
  compression,
  target_res = NULL,
  verbose = TRUE
) {
  # capture time steps before any resampling
  r_time_bp <- time_bp(r)

  if (!is.null(target_res)) {
    native_res <- terra::res(r)
    target_res_xy <- if (length(target_res) == 1) {
      c(target_res, target_res)
    } else {
      target_res
    }
    if (any(target_res_xy <= native_res)) {
      warning(sprintf(
        paste0(
          "target_res (%s deg) is finer than or equal to native resolution ",
          "(%.4f x %.4f deg); skipping resampling for %s"
        ),
        paste(round(target_res_xy, 4), collapse = " x "),
        native_res[1], native_res[2], bio_var
      ))
    } else {
      if (verbose) {
        message(sprintf(
          "  Resampling %s: %.4f x %.4f -> %s deg",
          bio_var, native_res[1], native_res[2],
          paste(round(target_res_xy, 4), collapse = " x ")
        ))
      }
      template <- terra::rast(
        extent = terra::ext(r),
        res = target_res_xy,
        crs = terra::crs(r)
      )
      # use nearest neighbour for categorical biome, bilinear for continuous
      resample_method <- if (bio_var == "biome") "near" else "bilinear"
      r <- terra::resample(r, template, method = resample_method)
    }
  }

  # ensure BP time axis and clean layer names are preserved
  time_bp(r) <- r_time_bp
  names(r) <- paste(bio_var, r_time_bp, sep = "_")

  # retrieve variable long name and units from dataset metadata
  var_meta <- get_var_meta(bio_var, dataset)
  var_longname <- as.character(var_meta$long_name[1])
  if (is.na(var_longname) || !nzchar(var_longname)) {
    var_longname <- bio_var
  }
  var_units <- as.character(var_meta$units[1])
  if (is.na(var_units)) {
    var_units <- ""
  }

  # write to a .tmp.nc file first and rename on success for crash safety
  tmp_file <- paste0(tools::file_path_sans_ext(outpath), ".tmp.nc")
  on.exit(
    if (file.exists(tmp_file)) unlink(tmp_file),
    add = TRUE
  )

  terra::writeCDF(
    r,
    filename = tmp_file,
    varname = bio_var,
    longname = var_longname,
    unit = var_units,
    overwrite = TRUE,
    compression = compression
  )

  moved <- file.rename(tmp_file, outpath)
  if (!moved) {
    ok <- file.copy(tmp_file, outpath, overwrite = TRUE)
    unlink(tmp_file)
    if (!ok) {
      stop("Failed to move temporary file to ", outpath)
    }
  }

  if (verbose) {
    size_mb <- round(file.info(outpath)$size / 1024^2, 2)
    message(sprintf("  Saved %s (%.2f MB)", basename(outpath), size_mb))
  }
}


#' Identify longitude, latitude, and time dimension names in an open ncdf4 file
#'
#' @noRd
get_nc_dim_names <- function(nc_obj) {
  dim_names <- names(nc_obj$dim)
  lon_name <- dim_names[dim_names %in% c("lon", "longitude")][1]
  lat_name <- dim_names[dim_names %in% c("lat", "latitude")][1]
  time_name <- dim_names[dim_names == "time"][1]

  if (any(is.na(c(lon_name, lat_name, time_name)))) {
    stop(sprintf(
      "Could not identify lon/lat/time dimensions in netCDF file. Found: %s",
      paste(dim_names, collapse = ", ")
    ))
  }

  list(lon = lon_name, lat = lat_name, time = time_name)
}


#' Merge per-variable temporary netCDF files into a single custom netCDF file
#'
#' Defines all variables upfront in a single `ncdf4::nc_create()` call (to
#' avoid slow structural rewrites) and copies each variable sequentially so
#' only one variable is held in memory at a time. When `existing_vars` is
#' non-empty (`overwrite = FALSE`), existing variables from `path_to_nc` are
#' verified for grid/time compatibility and preserved alongside the new ones.
#'
#' @noRd
merge_temp_to_nc <- function(
  vars_needed,
  existing_vars,
  temp_paths,
  path_to_nc,
  dataset,
  target_res = NULL,
  compression = 5,
  verbose = TRUE
) {
  # check all required temp files exist
  missing_temps <- vars_needed[!file.exists(temp_paths[vars_needed])]
  if (length(missing_temps) > 0) {
    stop(sprintf(
      "Temporary file(s) missing for: %s",
      paste(missing_temps, collapse = ", ")
    ))
  }

  # build ordered list of all variables and their source files
  all_vars <- c(existing_vars, vars_needed)
  source_files <- c(
    stats::setNames(rep(path_to_nc, length(existing_vars)), existing_vars),
    temp_paths[vars_needed]
  )

  if (verbose) {
    message(sprintf(
      "Merging %d variable(s) into %s...",
      length(all_vars), basename(path_to_nc)
    ))
  }

  # read reference dimensions from the first source file
  ref_nc <- ncdf4::nc_open(source_files[[all_vars[1]]])
  ref_meta <- tryCatch(
    {
      ref_dims <- get_nc_dim_names(ref_nc)
      list(
        dims = ref_dims,
        lon_vals = as.numeric(ncdf4::ncvar_get(ref_nc, ref_dims$lon)),
        lat_vals = as.numeric(ncdf4::ncvar_get(ref_nc, ref_dims$lat)),
        time_vals = as.numeric(ncdf4::ncvar_get(ref_nc, ref_dims$time)),
        time_unit = ref_nc$dim[[ref_dims$time]]$units
      )
    },
    finally = ncdf4::nc_close(ref_nc)
  )
  ref_dims <- ref_meta$dims
  lon_vals <- ref_meta$lon_vals
  lat_vals <- ref_meta$lat_vals
  time_vals <- ref_meta$time_vals
  time_unit <- ref_meta$time_unit

  # collect variable metadata and verify matching grid/time across all sources
  var_info <- lapply(all_vars, function(v) {
    nc_in <- ncdf4::nc_open(source_files[[v]])
    on.exit(ncdf4::nc_close(nc_in), add = TRUE)

    d <- get_nc_dim_names(nc_in)
    v_lon <- as.numeric(ncdf4::ncvar_get(nc_in, d$lon))
    v_lat <- as.numeric(ncdf4::ncvar_get(nc_in, d$lat))
    v_time <- as.numeric(ncdf4::ncvar_get(nc_in, d$time))
    v_time_unit <- nc_in$dim[[d$time]]$units

    same_lon <- length(v_lon) == length(lon_vals) &&
      all(abs(v_lon - lon_vals) <= 1e-6)
    same_lat <- length(v_lat) == length(lat_vals) &&
      all(abs(v_lat - lat_vals) <= 1e-6)
    same_time <- length(v_time) == length(time_vals) &&
      identical(v_time_unit, time_unit) &&
      all(abs(v_time - time_vals) <= 1e-6)

    if (!same_lon || !same_lat || !same_time) {
      stop(
        "Spatial grid or time axis for variable '", v, "' does not match ",
        "the existing file ", basename(path_to_nc), ". ",
        "Use overwrite = TRUE or choose a different path_to_nc."
      )
    }

    var_obj <- nc_in$var[[v]]
    v_longname <- var_obj$longname
    if (is.null(v_longname) || is.na(v_longname) || !nzchar(v_longname)) {
      v_longname <- v
    }
    v_units <- var_obj$units
    if (is.null(v_units) || is.na(v_units)) {
      v_units <- ""
    }
    v_missval <- var_obj$missval
    if (is.null(v_missval) || is.na(v_missval)) {
      v_missval <- -9999
    }

    list(
      name = v,
      longname = v_longname,
      units = v_units,
      missval = v_missval
    )
  })
  names(var_info) <- all_vars

  # define shared dimensions
  nc_lon <- ncdf4::ncdim_def(ref_dims$lon, "degrees_east", lon_vals)
  nc_lat <- ncdf4::ncdim_def(ref_dims$lat, "degrees_north", lat_vals)
  nc_time <- ncdf4::ncdim_def(
    ref_dims$time, time_unit, time_vals,
    unlim = TRUE
  )

  # define all variables upfront so ncdf4 creates the layout once
  nc_var_defs <- lapply(var_info, function(info) {
    ncdf4::ncvar_def(
      name = info$name,
      units = info$units,
      dim = list(nc_lon, nc_lat, nc_time),
      missval = info$missval,
      longname = info$longname,
      prec = "float",
      compression = compression
    )
  })

  # write to a temporary .nc file and atomically replace path_to_nc on success
  tmp_out <- paste0(tools::file_path_sans_ext(path_to_nc), ".tmp.nc")
  on.exit(
    if (file.exists(tmp_out)) unlink(tmp_out),
    add = TRUE
  )

  nc_out <- ncdf4::nc_create(tmp_out, nc_var_defs, force_v4 = TRUE)
  nc_out_open <- TRUE
  on.exit(
    if (nc_out_open) ncdf4::nc_close(nc_out),
    add = TRUE
  )

  # write global provenance attributes
  ncdf4::ncatt_put(nc_out, 0, "created_by", "pastclim::make_custom_nc")
  ncdf4::ncatt_put(
    nc_out, 0, "pastclim_version",
    as.character(utils::packageVersion("pastclim"))
  )
  ncdf4::ncatt_put(nc_out, 0, "source_dataset", dataset)
  ncdf4::ncatt_put(
    nc_out, 0, "created_date",
    format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")
  )
  if (!is.null(target_res)) {
    ncdf4::ncatt_put(
      nc_out, 0, "target_res",
      paste(target_res, collapse = ", ")
    )
  }

  # copy each variable sequentially to keep memory usage low
  for (i in seq_along(all_vars)) {
    bio_var <- all_vars[i]
    if (verbose) {
      message(sprintf(
        "  Writing %s (%d/%d)...",
        bio_var, i, length(all_vars)
      ))
    }

    nc_in <- ncdf4::nc_open(source_files[[bio_var]])
    values <- tryCatch(
      ncdf4::ncvar_get(nc_in, bio_var, collapse_degen = FALSE),
      finally = ncdf4::nc_close(nc_in)
    )
    ncdf4::ncvar_put(nc_out, bio_var, values)

    rm(values)
    gc()
  }

  ncdf4::nc_close(nc_out)
  nc_out_open <- FALSE

  moved <- file.rename(tmp_out, path_to_nc)
  if (!moved) {
    ok <- file.copy(tmp_out, path_to_nc, overwrite = TRUE)
    unlink(tmp_out)
    if (!ok) {
      stop("Failed to move merged netCDF file to ", path_to_nc)
    }
  }

  if (verbose) {
    final_size <- round(file.info(path_to_nc)$size / 1024^2, 2)
    message(sprintf(
      "Done. Output file: %s (%.2f MB)",
      path_to_nc, final_size
    ))
  }

  all_vars
}
