#' Compute a delta raster.
#'
#' This function generates a delta (difference) raster, computed as the
#' difference between model estimates (`x`) and some observations
#' (`high_res_obs`). `x` is a [`terra::SpatRaster`] of the variable we want to
#' downscale, and it can contain multiple time steps. `ref_time` sets the time
#' slice for which the delta should be computed.
#'
#' If `obs` has a higher resolution than `x`, the latter is interpolated using a
#' bilinear algorithm. For areas that are present in some time slices, but not
#' in the observations (e.g. due to sea level change), the delta map is extended
#' to cover the maximum cumulative land mask (over all time steps) using inverse
#' distance weighted interpolation.
#'
#' @param x a [`terra::SpatRaster`] for the variable of interest, with all time
#'   steps of interest
#' @param ref_time the time (BP) of the slice that is used to compute the delta
#' @param obs the observations
#' @param max_land a [`terra::SpatRaster`] with the maximum land extent
#' @param nmax the number of nearest cells used to interpolate the delta
#'  outside the observations (see the details of [delta_downscale()])
#' @param set named list of parameters for the interpolation: `idp`, the
#' inverse distance power (with `method = "gstat"`, any set command of gstat)
#' @param method the interpolation method: `"nn"` (k-d tree, the default) or
#'  `"gstat"` (see the details of [delta_downscale()])
#' @param ... further parameters to be passed to [gstat::gstat()] (only with
#'  `method = "gstat"`)
#' @returns a [`terra::SpatRaster`] of the delta
#' @export

delta_compute <- function(x, ref_time, obs, max_land = NULL,
                          nmax = 7, set = list(idp = .5),
                          method = c("nn", "gstat"), ...) {
  method <- match.arg(method)
  ref_index <- which(time_bp(x) == ref_time)
  if (length(ref_index) != 1) {
    stop("ref_time should be a time in x")
  }
  x_modern <- x[[ref_index]]
  if (terra::nlyr(obs) > 1) {
    stop("obs should only contain one layer of observations")
  }
  # TODO we could check if it is possible to disagg, or whether we need to
  # resample
  x_modern_high <- resample(x_modern, obs)

  # compute anomalies against the modern
  delta <- obs - x_modern_high
  # mask for maximum land extent
  if (is.null(max_land)) {
    max_land <- max(x, na.rm = TRUE)
    max_land <- resample(max_land, obs)
  }
  delta_interp <- idw_interp(delta, max_land,
    nmax = nmax, set = set, method = method, ...
  )
  return(delta_interp)
}
