#' Extract a time series of bioclimatic variables for one or more locations.
#'
#' This function extract a time series of local climate for a set of locations.
#' Note that this function does not apply any interpolation (as opposed to
#' [location_slice()]). If you have a coastal location that just falls into the
#' water for the reconstructions, you will have to amend the coordinates to put
#' it more firmly on land.
#'
#' @param x a data.frame with columns of x and y coordinates (and an optional
#'   `name` column), or a vector of cell numbers. See `coords` for standard
#'   coordinate names, or how to use custom ones.
#' @param time_bp time slices in years before present (negative values represent
#'   time before present, positive values time in the future). This parameter
#'   can be a vector of times (the slices need to exist in the dataset), a list
#'   with a min and max element setting the range of values, or left to NULL to
#'   retrieve all time steps. To check which slices are available, you can use
#'   [get_time_bp_steps()].
#' @param time_ce time slice in years CE (see `time_bp` for options). For
#'   available time slices in years CE, use [get_time_ce_steps()]. Only one of
#'   `time_bp` or `time_ce` should be used.
#' @param coords a vector of length two giving the names of the "x" and "y"
#'   coordinates, as found in `data`. If left to NULL, the function will try to
#'   guess the columns based on standard names `c("x", "y")`, `c("X","Y")`,
#'   `c("longitude", "latitude")`, or `c("lon", "lat")`. Coordinates whose
#'   names contain "lon" and "lat" (e.g. `longitude` and `latitude`), with
#'   values within the ranges of longitude and latitude, are taken as
#'   geographic, and projected (with a warning) to the coordinate reference
#'   system of the climate data if it is projected.
#' @param bio_variables vector of names of variables to be extracted.
#' @param dataset string defining the dataset to use. If set to "custom", then a
#'   single nc file is used from "path_to_nc"
#' @param path_to_nc the path to the custom nc file containing the palaeoclimate
#'   reconstructions. All the variables of interest need to be included in this
#'   file.
#' @param nn_interpol boolean determining whether nearest neighbour
#'   interpolation is used to estimate climate for cells that lack such
#'   information (i.e. they are under water or ice). By default, interpolation
#'   is only performed from the first ring of nearest neighbours; if climate is
#'   not available, NA will be returned for that location. The number of
#'   neighbours can be changed with the argument `directions`. `nn_interpol`
#'   defaults to FALSE (this is DIFFERENT from [location_slice()]).
#' @param buffer boolean determining whether the variable will be returned as
#'   the mean (or modal category for `biome`) of a buffer that includes the
#'   focal cell and its neighbours, applied to all locations (including those
#'   with valid data in the focal cell). If set to TRUE, it overrides
#'   `nn_interpol` (which only interpolates from neighbours when the focal cell
#'   is NA, giving the same estimate as `buffer` for those NA cells). The
#'   neighbours included in the buffer are determined by the argument
#'   `directions`. `buffer` defaults to FALSE.
#' @param directions character or matrix to indicate the directions in which
#'   cells are considered connected when using `nn_interpol` or `buffer`. The
#'   following character values are allowed: "rook" or "4" for the horizontal
#'   and vertical neighbours; "bishop" to get the diagonal neighbours; "queen"
#'   or "8" to get the vertical, horizontal and diagonal neighbours; or "16" for
#'   knight and one-cell queen move neighbours. If directions is a matrix it
#'   should have odd dimensions and have logical (or 0, 1) values.
#' @param n_cores positive integer giving the number of parallel worker
#'   processes used when extracting from multi-band virtual (`.vrt`) datasets
#'   such as CHELSA `*_vsi` (default `1`, sequential). Ignored for non-VRT
#'   datasets.
#' @returns a data.frame with the climatic variables of interest
#' @examples
#' \dontshow{
#' old_path <- getOption("pastclim.data_path")
#' set_data_path(on_CRAN = TRUE)
#' }
#' locations <- data.frame(
#'   name = c("Iho Eleru", "La Riera", "Chaiyaphum"),
#'   longitude = c(5, -4, 101), latitude = c(7, 44, 16),
#'   time_bp = c(-11200, -18738, -10227)
#' )
#' location_series(
#'   x = locations[, c("name", "longitude", "latitude")],
#'   bio_variables = c("bio01", "bio12"),
#'   dataset = "Example"
#' )
#' \dontshow{
#' options(pastclim.data_path = old_path)
#' }
#' @export

location_series <-
  function(x,
           time_bp = NULL,
           time_ce = NULL,
           coords = NULL,
           bio_variables,
           dataset,
           path_to_nc = NULL,
           nn_interpol = FALSE,
           buffer = FALSE,
           directions = 8,
           n_cores = 1L) {
    n_cores <- validate_n_cores(n_cores)
    time_bp <- check_time_vars(time_bp = time_bp, time_ce = time_ce)

    check_dataset_path(dataset = dataset, path_to_nc = path_to_nc)

    # get the region series for this dataset
    climate_brick <- region_series(
      bio_variables = bio_variables,
      dataset = dataset,
      path_to_nc = path_to_nc
    )

    # get all available times
    times <- time_bp(climate_brick)

    # if time_bp is NULL, get all times from the region series
    if (is.null(time_bp)) {
      time_bp <- time_bp(climate_brick)
    }

    time_bp_i <- time_bp_to_i_series(
      time_bp = time_bp,
      time_steps = times
    )
    if (is.null(time_bp_i)) {
      time_bp <- times
    } else {
      time_bp <- times[time_bp_i]
    }

    # check coordinates data frame
    if (inherits(x, "data.frame")) {
      coords <- check_coords_names(x, coords)

      # if names does not exist, add it
      if (!"name" %in% names(x)) {
        x$name <- as.character(seq_len(nrow(x)))
      }
      x <- x[, match(c("name", coords), names(x))]
      n_loc <- nrow(x)
      # now repeat it for each time step
      x <- x[rep(seq_len(nrow(x)), length(time_bp)), ]
    } else if (is.numeric(x) && is.null(dim(x))) {
      # a vector of cell numbers (double or integer); a matrix (e.g. of
      # coordinates) is not a vector of cell numbers
      n_loc <- length(x)
      x <- rep(x, length(time_bp))
    } else {
      stop("x should be either a data.frame or a numeric vector")
    }

    # now copy over the times to match the coordinates
    time_bp <- rep(time_bp, each = n_loc)

    # now simply wrap around location_slice_from_region_series
    location_ts <- location_slice_from_region_series(
      x = x,
      time_bp = time_bp,
      time_ce = NULL,
      coords = coords,
      region_series = climate_brick,
      nn_interpol = nn_interpol,
      buffer = buffer,
      directions = directions,
      n_cores = n_cores
    )

    # if we had time_ce, we should convert back from time_bp
    if (!is.null(time_ce)) {
      location_ts$time_ce <- location_ts$time_bp + 1950
      # remove the time_bp column
      location_ts <- location_ts[, !names(location_ts) %in% "time_bp"]
    }

    return(location_ts[, !names(location_ts) %in% "time_bp_slice"])
  }


#' Extract a time series of bioclimatic variables for one or more locations.
#'
#' Deprecated version of [location_series()]
#'
#' @param ... arguments to be passed to [location_series()]
#' @returns a data.frame with the climatic variables of interest
#'
#' @examples
#' \dontshow{
#' old_path <- getOption("pastclim.data_path")
#' set_data_path(on_CRAN = TRUE)
#' }
#' # deprecated: use location_series() instead
#' location_series(
#'   x = data.frame(longitude = 5, latitude = 7),
#'   bio_variables = "bio01", dataset = "Example"
#' )
#' \dontshow{
#' options(pastclim.data_path = old_path)
#' }
#' @export

time_series_for_locations <- function(...) {
  warning("DEPRECATED: use 'location_series' instead")
  # if (!is.null(path_to_nc)) {
  #   stop(
  #     "the use of pastclimData is now deprecated",
  #     "use 'set_path_data' instead"
  #   )
  # }
  location_series(...)
}
