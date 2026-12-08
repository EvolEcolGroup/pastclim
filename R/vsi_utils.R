#' GDAL configuration options tuned for remote `/vsicurl/` VRT reads
#'
#' Suppresses per-band sidecar file probing (`GDAL_DISABLE_READDIR_ON_OPEN =
#' "EMPTY_DIR"`), enables GDAL's in-memory VSI byte cache (`VSI_CACHE =
#' "TRUE"`), and merges adjacent HTTP byte ranges
#' (`GDAL_HTTP_MERGE_CONSECUTIVE_RANGES = "YES"`).
#'
#' @returns named character vector of GDAL configuration options
#' @noRd
vsi_gdal_opts <- function() {
  c(
    GDAL_DISABLE_READDIR_ON_OPEN = "EMPTY_DIR",
    VSI_CACHE = "TRUE",
    GDAL_HTTP_MERGE_CONSECUTIVE_RANGES = "YES"
  )
}


#' GDAL options for worker processes reading VRTs
#'
#' The options of `vsi_gdal_opts()`, with the values set by the user (via
#' `terra::setGDALconfig()`) in place of the defaults. Worker processes set
#' them all: forked workers inherit the options of the parent, but PSOCK
#' workers (on Windows) start without them.
#'
#' @returns named character vector of GDAL configuration options
#' @noRd
vsi_worker_gdal_opts <- function() {
  opts <- vsi_gdal_opts()
  # the values already set (by the user), "" when unset
  user_opts <- vapply(
    names(opts),
    function(k) terra::getGDALconfig(k),
    character(1)
  )
  is_set <- nzchar(user_opts)
  opts[is_set] <- user_opts[is_set]
  opts
}


#' Evaluate an expression with GDAL options tuned for `/vsicurl/` VRT reads
#'
#' Sets each option in `vsi_gdal_opts()` only when it is not already
#' configured by the user, and restores the previous values on exit.
#'
#' @param expr expression to evaluate
#' @returns the result of evaluating `expr`
#' @noRd
with_vsi_gdal_opts <- function(expr) {
  opts <- vsi_gdal_opts()
  old_opts <- vapply(
    names(opts),
    function(k) terra::getGDALconfig(k),
    character(1)
  )
  to_set <- names(opts)[!nzchar(old_opts)]
  if (length(to_set) > 0L) {
    for (k in to_set) {
      terra::setGDALconfig(k, opts[[k]])
    }
    on.exit(
      {
        for (k in to_set) {
          terra::setGDALconfig(k, old_opts[[k]])
        }
      },
      add = TRUE
    )
  }
  force(expr)
}


#' Check whether a file path is a GDAL VRT file
#'
#' @noRd
is_vrt_file <- function(x) {
  is.character(x) && length(x) > 0L &&
    any(grepl("\\.vrt$", x, ignore.case = TRUE))
}


#' Check whether a SpatRaster or SpatRasterDataset is backed by a VRT file
#'
#' @noRd
is_vrt_raster <- function(x) {
  if (inherits(x, "SpatRasterDataset")) {
    if (length(x) == 0L) {
      return(FALSE)
    }
    return(is_vrt_raster(x[[1L]]))
  }
  is_vrt_file(terra::sources(x))
}


#' Validate n_cores argument
#'
#' @noRd
validate_n_cores <- function(n_cores) {
  # values above the largest integer are rejected here, as as.integer()
  # would turn them into NA
  if (!is.numeric(n_cores) || length(n_cores) != 1L || !is.finite(n_cores) ||
        n_cores < 1 || n_cores != floor(n_cores) ||
        n_cores > .Machine$integer.max) {
    stop("n_cores must be a single positive integer")
  }
  as.integer(n_cores)
}


#' Cross-platform parallel lapply for VSI worker tasks
#'
#' Uses `parallel::mclapply()` on Unix-like systems and a PSOCK cluster on
#' Windows. Falls back to plain `lapply()` when `n_cores == 1L` or
#' `length(X) <= 1L`.
#'
#' Forked workers run `fun` with terra's `parallel` option turned off, so
#' that they write GeoTIFFs without GDAL's threads: terra (1.9-60) writes
#' compressed GeoTIFFs with GDAL's `NUM_THREADS` when
#' `terraOptions(parallel = TRUE)`, its default, and GDAL keeps the threads
#' it starts (one per compressed block, up to terra's `threads`, 16) in a
#' pool. A forked process inherits the pool but not its threads: once the
#' pool is full, a forked worker's first such write (e.g. a crop or a
#' resample too large for memory) waits for them for ever. For the same
#' reason, forked workers set GDAL's `GDAL_NUM_THREADS` to 1, which the user
#' may have set to more (e.g. with `terra::setGDALconfig()`).
#'
#' @noRd
parallel_lapply <- function(x, fun, n_cores = 1L) {
  n_workers <- min(as.integer(n_cores), length(x))
  if (n_workers <= 1L) {
    return(lapply(x, fun))
  }
  if (.Platform$OS.type != "windows") {
    # turn off terra's and GDAL's threads in the forked workers only (see
    # above)
    fork_fun <- function(x_i) {
      terra::terraOptions(parallel = FALSE)
      terra::setGDALconfig("GDAL_NUM_THREADS", "1")
      fun(x_i)
    }
    res <- parallel::mclapply(x, fork_fun, mc.cores = n_workers)
    # mclapply catches worker errors as try-error objects; surface the first one
    errs <- vapply(res, inherits, logical(1), what = "try-error")
    if (any(errs)) {
      stop(conditionMessage(attr(res[[which(errs)[1L]]], "condition")))
    }
    return(res)
  }
  cl <- parallel::makeCluster(n_workers)
  on.exit(parallel::stopCluster(cl), add = TRUE)
  parallel::parLapply(cl, x, fun)
}


#' Evaluate a read of a VRT, explaining failures of its remote files
#'
#' Evaluates `expr`, which reads values from `vrt_file`. If the read fails and
#' the first remote (`/vsicurl/`) file of the VRT cannot be reached, it stops
#' with an error that says how to rebuild the VRT (e.g. VRTs built by
#' pastclim 2.2.0 point to CHELSA urls that no longer exist, and terra only
#' says that it cannot read values); otherwise the original error is raised
#' again. The remote file is checked only after a failure, so reads that
#' succeed make no extra requests.
#'
#' @param expr expression that reads values from `vrt_file`
#' @param vrt_file path to the VRT file
#' @returns the result of evaluating `expr`
#' @noRd
with_vrt_check <- function(expr, vrt_file) {
  tryCatch(expr, error = function(e) {
    remote_url <- vrt_first_remote_source(vrt_file)
    # an error of the check itself (e.g. no connection) counts as unreachable
    url_ok <- !is.null(remote_url) &&
      isTRUE(tryCatch(url_is_valid(remote_url), error = function(e2) FALSE))
    if (!is.null(remote_url) && !url_ok) {
      stop(
        "the remote files of ", vrt_file, " cannot be read:\n",
        remote_url, " cannot be reached.\n",
        "Either the server is down at the moment, or the files have moved ",
        "(VRTs built by pastclim 2.2.0 or earlier point to old CHELSA urls). ",
        "If the problem persists, update pastclim and restart R, then remove ",
        "the obsolete VRTs with `clean_data_path()` (or delete this file), ",
        "and rebuild them with `download_dataset()`.\n",
        "The original error was: ", conditionMessage(e),
        call. = FALSE
      )
    }
    # not a problem of the remote files: raise the original error
    stop(e)
  })
}


#' The first remote file of a VRT
#'
#' @param vrt_file path to the VRT file
#' @returns the url (without the `/vsicurl/` prefix) of the first remote
#'   source of the VRT, or `NULL` if it has none (or cannot be parsed)
#' @noRd
vrt_first_remote_source <- function(vrt_file) {
  x <- tryCatch(xml2::read_xml(vrt_file), error = function(e) NULL)
  if (is.null(x)) {
    return(NULL)
  }
  sources <- xml2::xml_text(xml2::xml_find_all(x, ".//SourceFilename"))
  sources <- sources[startsWith(sources, "/vsicurl/")]
  if (length(sources) == 0L) {
    return(NULL)
  }
  sub("^/vsicurl/", "", sources[1L])
}
