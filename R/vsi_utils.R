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
#' @noRd
parallel_lapply <- function(x, fun, n_cores = 1L) {
  n_workers <- min(as.integer(n_cores), length(x))
  if (n_workers <= 1L) {
    return(lapply(x, fun))
  }
  if (.Platform$OS.type != "windows") {
    res <- parallel::mclapply(x, fun, mc.cores = n_workers)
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
