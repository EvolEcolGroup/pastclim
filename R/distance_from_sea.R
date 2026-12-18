#' Compute a raster of distances from the sea for each land pixel.
#'
#' Get the land mask for a dataset at a given time point, and compute distance
#' from the sea for each land pixel.
#'
#' @param time_bp time slice in years before present (negative)
#' @param time_ce time slice in years CE.
#' Only one of `time_bp` or `time_ce` should be used.
#' @param dataset string defining the dataset to use (a list of possible
#' values can be obtained with [list_available_datasets()]). This function
#' will not work on custom datasets.
#' @returns a [`terra::SpatRaster`] of distances from the coastline in km
#'
#' @import terra
#' @examples
#' \dontshow{
#' old_path <- getOption("pastclim.data_path")
#' set_data_path(on_CRAN = TRUE)
#' }
#' distance_from_sea(time_bp = c(-20000, 0), dataset = "Example")
#' \dontshow{
#' options(pastclim.data_path = old_path)
#' }
#' @export

distance_from_sea <- function(time_bp = NULL, time_ce = NULL, dataset) {
  time_bp <- check_time_vars(time_bp = time_bp, time_ce = time_ce)
  times <- get_time_bp_steps(dataset = dataset)
  # if we don't give times, just use all available
  if (is.null(time_bp)) {
    time_bp <- times
  }
  # we use this to correctly convert time_bp
  time_index <- time_bp_to_i_series(
    time_bp = time_bp,
    time_steps = times
  )
  selected_times <- times[time_index]
  # load biome once for all requested time steps instead of twice per step
  biome_series <- region_series(
    time_bp = selected_times,
    bio_variables = "biome",
    dataset = dataset
  )[["biome"]]
  # derive land mask (excluding ocean <0 and ice == 28) and coastline mask
  biome_num <- as.numeric(biome_series)
  land_masks <- terra::ifel(biome_num >= 0 & biome_num != 28, 1, NA)
  coastlines_bin <- make_binary_mask(biome_num)

  n_steps <- terra::nlyr(biome_series)
  distances_list <- vector("list", n_steps)
  for (i in seq_len(n_steps)) {
    distances_rast <- distance(coastlines_bin[[i]], target = 1, unit = "km")
    distances_rast <- terra::mask(distances_rast, land_masks[[i]])
    time_bp(distances_rast) <- selected_times[i]
    names(distances_rast) <- paste("distance_from_sea",
      selected_times[i],
      sep = "_"
    )
    distances_list[[i]] <- distances_rast
  }
  distances_all <- terra::rast(distances_list)
  varnames(distances_all) <- "distance_from_sea"
  return(distances_all)
}
