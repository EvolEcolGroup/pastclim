#' Get the land mask for a dataset.
#'
#' Get the land mask for a dataset, either for the whole series or for specific
#' time points.
#'
#' For `Example`, `Beyer2020`, and `Krapp2021`, the land mask is derived from
#' the `biome` variable (excluding water and land ice, `biome == 28`), so
#' `biome` must be downloaded. For `WorldClim`, `paleoclim`, and `Barreto2023`
#' datasets, the land mask is derived from the non-`NA` cells of any downloaded
#' variable (preferring `bio01`, then other non-ratio climate variables if
#' available), so at least one variable of the dataset must be downloaded.
#'
#' @param time_bp time slices in years before present (negative values represent
#'   time before present, positive values time in the future). This parameter
#'   can be a vector of times (the slices need to exist in the dataset), a list
#'   with a min and max element setting the range of values, or left to NULL to
#'   retrieve all time steps. To check which slices are available, you can use
#'   [get_time_bp_steps()].
#' @param time_ce time in years CE as an alternative to `time_bp`.Only one of
#'   `time_bp` or `time_ce` should be used. For available time slices in years
#'   CE, use [get_time_ce_steps()].
#' @param dataset string defining dataset to be downloaded (a list of possible
#'   values can be obtained with [list_available_datasets()]). This function
#'   will not work on custom datasets.
#' @returns a binary [`terra::SpatRaster`] with the land mask as 1s
#'
#' @import terra
#' @examples
#' \dontshow{
#' old_path <- getOption("pastclim.data_path")
#' set_data_path(on_CRAN = TRUE)
#' }
#' get_land_mask(time_bp = c(-20000, 0), dataset = "Example")
#' \dontshow{
#' options(pastclim.data_path = old_path)
#' }
#' @export

get_land_mask <- function(time_bp = NULL, time_ce = NULL, dataset) {
  time_bp <- check_time_vars(time_bp = time_bp, time_ce = time_ce)
  if (!dataset %in% list_available_datasets()) {
    stop(
      "this function only works on the defaults datasets in pastclim\n",
      "you can get a list with `list_available_datasets()`"
    )
  }

  if (dataset %in% c("Example", "Beyer2020", "Krapp2021")) {
    if (!"biome" %in% get_downloaded_datasets()[[dataset]]) {
      stop(
        "The land mask for ", dataset, " is derived from the 'biome' ",
        "variable, which is not yet downloaded. Use ",
        "`download_dataset(dataset = \"", dataset,
        "\", bio_variables = \"biome\")`."
      )
    }
    climate_series <- region_series(
      time_bp = time_bp, bio_variables = "biome",
      dataset = dataset
    )
    land_mask <- climate_series["biome"]
    # land is any valid biome (>= 0, as negative values are water) other than
    # land ice (28): set negative values and 28 to NA, and any other value to
    # 1, in a single pass over the raster (with right = FALSE, the intervals
    # are [-Inf, 0) and, with include.lowest = TRUE, [28, 28])
    land_mask <- terra::classify(land_mask,
      rcl = rbind(c(-Inf, 0, NA), c(28, 28, NA)),
      include.lowest = TRUE, right = FALSE, others = 1
    )
  } else if (any(
    grepl("WorldClim", dataset),
    grepl("paleoclim", dataset),
    grepl("Barreto2023", dataset)
  )) {
    downloaded_vars <- get_downloaded_datasets()[[dataset]]
    if (length(downloaded_vars) == 0L) {
      default_var <- get_vars_for_dataset(dataset)[1]
      stop(
        "No variables for ", dataset, " have been downloaded yet. ",
        "The land mask for this dataset is derived from any downloaded ",
        "variable; download at least one variable (e.g. '", default_var,
        "') with `download_dataset(dataset = \"", dataset,
        "\", bio_variables = \"", default_var, "\")`."
      )
    }
    mask_var <- choose_land_mask_var(downloaded_vars, dataset)
    climate_series <- region_series(
      time_bp = time_bp,
      bio_variables = mask_var,
      dataset = dataset
    )
    land_mask <- climate_series[[1]]
    land_mask[!is.na(land_mask)] <- 1
  } else {
    stop("this method has not been yet developed for this dataset")
  }
  # sort out categories
  # we pass a list so that each level if turned into a categorical variable
  levels(land_mask) <-
    rep(
      list(data.frame(id = 1, category = c("land"))),
      terra::nlyr(land_mask)
    )
  terra::coltab(land_mask) <- rep(list(
    data.frame(
      values = c(1),
      cols = c("#1C540F")
    )
  ), terra::nlyr(land_mask))


  if (is.null(time_ce)) {
    names(land_mask) <- paste("land_mask", time_bp(land_mask), sep = "_")
  } else {
    names(land_mask) <- paste("land_mask", time(land_mask), sep = "_")
  }
  varnames(land_mask) <- "land_mask"
  return(land_mask)
}


#' Choose a downloaded variable to derive a land mask
#'
#' Selects an already-downloaded variable from `downloaded_vars` for deriving a
#' non-`NA` land mask. Prefers the dataset's default variable (typically
#' `bio01`), then non-ratio climate variables (avoiding `bio03`, `bio15`, and
#' `altitude` when other variables are present), and falls back to the first
#' downloaded variable.
#'
#' @param downloaded_vars character vector of variables already downloaded for
#'   `dataset`
#' @param dataset dataset name
#' @returns a single variable name
#' @keywords internal

choose_land_mask_var <- function(downloaded_vars, dataset) {
  default_var <- get_vars_for_dataset(dataset)[1]
  if (default_var %in% downloaded_vars) {
    return(default_var)
  }
  # avoid ratio bioclim vars (bio03/bio15 can have extra NAs where denominator
  # is zero) and altitude when other climate variables are available
  avoid_vars <- c("bio03", "bio15", "bio03_sd", "bio15_sd", "altitude")
  preferred <- downloaded_vars[!downloaded_vars %in% avoid_vars]
  if (length(preferred) > 0L) {
    return(preferred[1])
  }
  downloaded_vars[1]
}
