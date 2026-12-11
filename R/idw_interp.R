#' Interpolate x to match mask y
#'
#' Fill in x to match cells available in y, using inverse distance weighted
#' interpolation from the `nmax` nearest cells of x that have values.
#'
#' @details
#' Each cell of `y` that has no value in `x` gets the weighted mean of the
#' values of its nearest cells in `x`, with weights `1 / distance^idp`
#' (Shepard 1968). Distances are Euclidean in the units of the coordinates
#' (degrees for longitude/latitude rasters), as in [gstat::gstat()].
#'
#' With `method = "nn"` (the default), the nearest cells are found with a k-d
#' tree ([FNN::get.knnx()]), which takes seconds for hundreds of thousands of
#' cells. On a regular grid, several cells are often at the same distance as
#' the `nmax`-th nearest one: all of them are used, so that the result does not
#' depend on the order in which tied cells are found.
#'
#' With `method = "gstat"`, the interpolation is fitted with [gstat::gstat()],
#' as in pastclim up to version 2.2.0. It uses exactly `nmax` cells, picking
#' among tied cells arbitrarily, and is much slower for large rasters (hours
#' for a gap of 640,000 cells at 5 arc-minutes). Further arguments (`...`) and
#' the `set` commands of gstat other than `idp` are only used by this method.
#'
#' @param x the [`terra::SpatRaster`] of the variable of interest
#' @param y the [`terra::SpatRaster`] the reference mask defining which
#' cells should have values
#' @param nmax the number of nearest cells with values used to interpolate
#'  each cell; with `method = "nn"`, cells at the same distance as the
#'  `nmax`-th nearest one are also used
#' @param set named list of parameters for the interpolation: `idp`, the
#' inverse distance power (2 if not given, as in gstat); with
#' `method = "gstat"`, any set command of gstat (see the gstat manual for
#' gstat stand-alone, URL and more details in the [gstat::gstat()] help page)
#' @param method the interpolation method: `"nn"` (k-d tree, the default) or
#'  `"gstat"`
#' @param ... further parameters to be passed to [gstat::gstat()] (only with
#'  `method = "gstat"`)
#' @returns a [`terra::SpatRaster`] of the interpolated version of *x*
#' @references Shepard D. (1968) A two-dimensional interpolation function for
#'  irregularly-spaced data. Proceedings of the 1968 23rd ACM National
#'  Conference, 517-524. \doi{10.1145/800186.810616}
#'
#' @keywords internal

idw_interp <- function(x, y, nmax = 7, set = list(idp = .5),
                       method = c("nn", "gstat"), ...) {
  method <- match.arg(method)
  # first mask x with y (i.e. remove parts of y not found in the mask y)
  x <- terra::mask(x, y)
  x_bin <- make_binary_mask(x)
  y_bin <- make_binary_mask(y)
  # x gap (pixels for which we don't have a x values)
  x_gap <- y_bin - x_bin
  x_gap[x_gap == 0] <- NA
  if (method == "gstat") {
    return(idw_interp_gstat(x, x_gap, nmax = nmax, set = set, ...))
  }
  # the other options of gstat can not be used with the k-d tree
  if (...length() > 0) {
    stop("further arguments (...) are only used with method = \"gstat\"")
  }
  if (length(setdiff(names(set), "idp")) > 0) {
    stop(
      "set commands other than 'idp' are only used with method = \"gstat\""
    )
  }
  # inverse distance power, with the default of gstat
  idp <- if (is.null(set$idp)) 2 else set$idp
  # cells with values, and gaps to fill, with their cell numbers
  x_df <- terra::as.data.frame(x, xy = TRUE, cells = TRUE, na.rm = TRUE)
  x_gap_df <- terra::as.data.frame(x_gap, xy = TRUE, cells = TRUE,
    na.rm = TRUE
  )
  # if there is not gap between the values and the mask, just return the values
  if (nrow(x_gap_df) == 0) {
    return(x)
  }
  if (nrow(x_df) == 0) {
    stop("x has no values within the mask y to interpolate from")
  }
  # interpolate the gaps from the nearest cells with values
  gap_values <- idw_nn(
    data_xy = as.matrix(x_df[, c("x", "y")]),
    data_values = x_df[[4]],
    query_xy = as.matrix(x_gap_df[, c("x", "y")]),
    nmax = nmax, idp = idp
  )
  # and put them in the gaps of x (with setValues(), as x[cells] <- values
  # would round them if x has integer values)
  return(fill_cells(x, x_gap_df$cell, gap_values))
}

#' Set the values of some cells of a raster
#'
#' @param x a single-layer [`terra::SpatRaster`]
#' @param cells the cell numbers to set
#' @param values the values for those cells
#' @returns a [`terra::SpatRaster`] with the new values (stored as doubles,
#'   also when x had integer values)
#' @examples
#' \dontrun{
#' pastclim:::fill_cells(x, cells = c(1, 5), values = c(0.5, 1.5))
#' }
#' @keywords internal

fill_cells <- function(x, cells, values) {
  x_values <- terra::values(x, mat = FALSE)
  # replacing with doubles makes the vector double, also if it was integer
  x_values[cells] <- values
  terra::setValues(x, x_values)
}

#' Inverse distance weighted interpolation from the nearest neighbours
#'
#' Interpolate values at query points from the `nmax` nearest data points
#' (found with a k-d tree), plus any point at the same distance as the
#' `nmax`-th nearest one.
#'
#' @param data_xy a matrix with the coordinates of the data points (2 columns)
#' @param data_values a vector of the values at the data points
#' @param query_xy a matrix with the coordinates of the query points
#' @param nmax the number of nearest data points to use
#' @param idp the inverse distance power
#' @param chunk_size the number of query points processed at once (to limit
#'   the memory used)
#' @returns a vector of interpolated values, one per query point
#' @examples
#' \dontrun{
#' pastclim:::idw_nn(
#'   data_xy = cbind(c(0, 1, 0, 1), c(0, 0, 1, 1)), data_values = 1:4,
#'   query_xy = cbind(0.5, 0.5), nmax = 2, idp = 1
#' )
#' }
#' @keywords internal

idw_nn <- function(data_xy, data_values, query_xy, nmax, idp,
                   chunk_size = 1e6) {
  n_data <- nrow(data_xy)
  nmax <- min(nmax, n_data)
  pred <- numeric(nrow(query_xy))
  # process the query points in chunks, to limit the memory used by the
  # matrices of neighbours
  chunk_starts <- seq(1, nrow(query_xy), by = chunk_size)
  for (chunk_start in chunk_starts) {
    rows <- chunk_start:min(chunk_start + chunk_size - 1, nrow(query_xy))
    # ask for more neighbours than nmax, to find the points tied with the
    # nmax-th nearest one (on a regular grid, up to 8 points can be at the
    # same distance); if all of them are tied for some query point, ask for
    # more
    k <- min(n_data, 2 * nmax + 2)
    repeat {
      nn <- FNN::get.knnx(
        data = data_xy, query = query_xy[rows, , drop = FALSE], k = k
      )
      # distance of the nmax-th neighbour, with a tolerance for rounding
      d_nmax <- nn$nn.dist[, nmax]
      within <- nn$nn.dist <= d_nmax * (1 + sqrt(.Machine$double.eps))
      if (k == n_data || !any(within[, k])) {
        break
      }
      k <- min(n_data, 2 * k)
    }
    # inverse distance weights for the neighbours used, relative to the
    # nearest one (the scale cancels out, and 1 / d^idp would overflow to Inf
    # for small distances and large powers)
    weights <- (nn$nn.dist[, 1] / nn$nn.dist)^idp
    weights[!within] <- 0
    neighbour_values <- matrix(data_values[nn$nn.index], nrow = length(rows))
    chunk_pred <- rowSums(weights * neighbour_values) / rowSums(weights)
    # a query point on a data point takes its value (as in gstat)
    on_data <- nn$nn.dist[, 1] == 0
    chunk_pred[on_data] <- neighbour_values[on_data, 1]
    pred[rows] <- chunk_pred
  }
  pred
}

#' Interpolate the gaps of x with gstat
#'
#' The inverse distance weighted interpolation of [idw_interp()] with
#' `method = "gstat"`, fitted with [gstat::gstat()] (the method used up to
#' pastclim 2.2.0).
#'
#' @param x the [`terra::SpatRaster`] of the variable of interest, masked by y
#' @param x_gap a [`terra::SpatRaster`] with 1 for the cells to fill, and `NA`
#'   elsewhere
#' @param nmax the number of nearest observations used by [gstat::gstat()]
#' @param set named list with parameters to be passed to gstat
#' @param ... further parameters to be passed to [gstat::gstat()]
#' @returns a [`terra::SpatRaster`] of the interpolated version of *x*
#' @examples
#' \dontrun{
#' pastclim:::idw_interp_gstat(x, x_gap, nmax = 7, set = list(idp = .5))
#' }
#' @keywords internal

idw_interp_gstat <- function(x, x_gap, nmax, set, ...) {
  x_df <- terra::as.data.frame(x, xy = TRUE, na.rm = TRUE)
  x_gap_df <- terra::as.data.frame(x_gap, xy = TRUE, cells = TRUE,
    na.rm = TRUE
  )
  # if there is not gap between the values and the mask, just return the values
  if (nrow(x_gap_df) == 0) {
    return(x)
  }
  names(x_df)[3] <- "this_var"
  idw_obj <- gstat::gstat(
    formula = this_var ~ 1, locations = ~ x + y,
    data = x_df, nmax = nmax,
    set = set, ...
  )
  idw_pred <- predict(idw_obj,
    newdata = x_gap_df[, c("x", "y")],
    debug.level = 0
  )
  # put the predictions in the gaps of x, by cell (rebuilding a raster from
  # their coordinates failed when the gaps were all in one row or column);
  # the predictions are the third column (x, y, <id>.pred, <id>.var), whose
  # name depends on the id given to gstat
  return(fill_cells(x, x_gap_df$cell, idw_pred[[3]]))
}
