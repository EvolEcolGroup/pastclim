#' Extract and set time in years before present for SpatRaster and
#' SpatRasterDataset
#'
#' This functions extracts and sets time in years BP (i.e. from 1950) for a
#' [`terra::SpatRaster`] or  a [`terra::SpatRasterDataset`]. In a
#' [`terra::SpatRaster`] object, time is stored with unit "years", which are
#' years from 0AD. This means that, when a summary of the [`terra::SpatRaster`]
#' is inspected, the times will appear as `time_bp`+1950. The same applies when
#' the function [terra::time()] is used instead of [time_bp()].
#'
#' @param x a [`terra::SpatRaster`]
#' @param value a numeric vector of times in years BP
#' @returns a date in years BP (where negative numbers indicate a date in the
#'   past)
#' @rdname time_bp
#' @import methods
#' @examples
#' \dontshow{
#' old_path <- getOption("pastclim.data_path")
#' set_data_path(on_CRAN = TRUE)
#' }
#' europe_series <- region_series(
#'   time_bp = c(-20000, -10000, 0),
#'   bio_variables = c("bio01", "bio12"),
#'   dataset = "Example",
#'   ext = region_extent$Europe
#' )
#' time_bp(europe_series)
#' bio01 <- europe_series$bio01
#' time_bp(bio01) <- c(-21000, -11000, 0)
#' time_bp(bio01)
#' \dontshow{
#' options(pastclim.data_path = old_path)
#' }
#' @export

setGeneric("time_bp", function(x) {
  standardGeneric("time_bp")
})

#' @rdname time_bp
#' @export
setMethod(
  "time_bp", signature(x = "SpatRaster"),
  function(x) {
    if (timeInfo(x)$step == "years") {
      time_bp <- terra::time(x) - 1950
    } else if (any(
      inherits(terra::time(x), "POSIXct"),
      inherits(terra::time(x), "Date")
    )) {
      time_bp <- date2ybp(terra::time(x))
    } else {
      # as of 1.7.18, the bug in terra setting years to negative has ben fixed
      stop(
        "The time units of SpatRaster are not 'years' or a 'days'.\n",
        "It might be a problem with the time units not being properly ",
        "set in the original nc file.\n",
        "Set time units correctly with time_bp(x)<-c(-10000,-400).\n",
        "NOTE do NOT use terra:time, as that terra measures years ",
        "from 0AD, not BP"
      )
    }

    return(time_bp)
  }
)

#' @rdname time_bp
#' @export
setMethod(
  "time_bp", signature(x = "SpatRasterDataset"),
  function(x) {
    if (!is_region_series(x)) {
      stop(
        "this is not a valid region series; it should be a ",
        "SpatRasterDataset where each dataset (i.e. variable) has ",
        "the same time steps"
      )
    }
    time_bp(x[[1]])
  }
)


#' @rdname time_bp
#' @export
setGeneric("time_bp<-", function(x, value) {
  standardGeneric("time_bp<-")
})

#' @rdname time_bp
#' @export
setMethod(
  "time_bp<-", signature(x = "SpatRaster"),
  function(x, value) {
    value_bp <- value + 1950
    time(x, tstep = "years") <- value_bp
    return(x)
  }
)

#' @rdname time_bp
#' @export
setMethod(
  "time_bp<-", signature(x = "SpatRasterDataset"),
  function(x, value) {
    if (!is_region_series(x)) {
      stop(
        "this is not a valid region series; it should be a ",
        "SpatRasterDataset where each dataset (i.e. variable) has ",
        "the same time steps"
      )
    }
    # convert yrs BP to yrs AD for terra
    value_bp <- value + 1950
    for (i in seq_along(x)) {
      time(x[i], tstep = "years") <- value_bp
    }
    return(x)
  }
)
