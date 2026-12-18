#' Get the ice mask for a dataset.
#'
#' Get the ice mask for a dataset, either for the whole series or for specific
#' time points.
#'
#' Note that not all datasets have ice information.
#'
#' @param time_bp time slices in years before present (negative values represent
#' time before present, positive values time in the future). This parameter can
#' be a vector of times (the slices need
#' to exist in the dataset), a list with a min and max element setting the
#' range of values, or left to NULL to retrieve all time steps.
#' To check which slices are available, you can use
#' [get_time_bp_steps()].
#' @param time_ce time in years CE as an alternative to `time_bp`. Only one of
#'   `time_bp` or `time_ce` should be used. For available time slices in years
#'   CE, use [get_time_ce_steps()].
#' @param dataset string defining dataset to be downloaded (a list of possible
#' values can be obtained with [list_available_datasets()]). This function
#' will not work on custom datasets.
#' @returns a binary [`terra::SpatRaster`] with the ice mask as 1s
#'
#' @import terra
#' @examples
#' \dontshow{
#' old_path <- getOption("pastclim.data_path")
#' set_data_path(on_CRAN = TRUE)
#' }
#' get_ice_mask(time_bp = c(-20000, 0), dataset = "Example")
#' \dontshow{
#' options(pastclim.data_path = old_path)
#' }
#' @export

get_ice_mask <- function(time_bp = NULL, time_ce = NULL, dataset) {
  time_bp <- check_time_vars(time_bp = time_bp, time_ce = time_ce)
  if (!dataset %in% list_available_datasets()) {
    stop(
      "this function only works on the defaults datasets in pastclim\n",
      "you can get a list with `list_available_datasets()`"
    )
  }
  if (dataset %in% c("Example", "Beyer2020", "Krapp2021")) {
    climate_series <- region_series(
      time_bp = time_bp, bio_variables = "biome",
      dataset = dataset
    )
    ice_mask <- climate_series["biome"]
    # set land ice (28) to 1 and any other value to NA, in a single pass over
    # the raster; missing cells stay missing (NaN, as they were in the input)
    ice_mask <- terra::classify(ice_mask,
      rcl = rbind(c(28, 1), c(NA, NaN)),
      others = NA
    )
    # sort out categories
    # we pass a list so that each level if turned into a categorical variable
    levels(ice_mask) <-
      rep(
        list(data.frame(id = 1, category = c("ice"))),
        terra::nlyr(ice_mask)
      )
    terra::coltab(ice_mask) <- rep(list(
      data.frame(
        values = c(1),
        cols = c("#B5D1E0")
      )
    ), terra::nlyr(ice_mask))

    if (is.null(time_ce)) {
      names(ice_mask) <- paste("ice_mask", time_bp(ice_mask), sep = "_")
    } else {
      names(ice_mask) <- paste("ice_mask", time(ice_mask), sep = "_")
    }
    varnames(ice_mask) <- "ice_mask"
    return(ice_mask)
  } else {
    stop("ice masks are not available for this dataset")
  }
}
