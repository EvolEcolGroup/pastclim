#' Cast `bathy` to `SpatRaster`
#'
#' This function converts a `marmap::bathy` object to
#' a [`terra::SpatRaster`].
#'
#' @param bathy a `marmap::bathy` to convert
#' @returns a [`terra::SpatRaster`] with the relief for the chosen region
#'
#' @keywords internal


bathy_to_spatraster <- function(bathy) {
  if (!inherits(bathy, "bathy")) stop("Object is not of class bathy")

  lat <- as.numeric(colnames(bathy))
  lon <- as.numeric(rownames(bathy))
  if (length(lon) < 2L || length(lat) < 2L) {
    stop("bathy must have at least two longitudes and two latitudes")
  }
  # rownames and colnames of a bathy object are cell centres; expand by half a
  # cell on each side so raster cell centres match lon and lat exactly
  dx <- (max(lon) - min(lon)) / (length(lon) - 1)
  dy <- (max(lat) - min(lat)) / (length(lat) - 1)

  r <- terra::rast(
    ncol = nrow(bathy), nrow = ncol(bathy),
    xmin = min(lon) - dx / 2, xmax = max(lon) + dx / 2,
    ymin = min(lat) - dy / 2, ymax = max(lat) + dy / 2,
    crs = "+proj=longlat +datum=WGS84"
  )
  terra::values(r) <- as.vector(bathy[, rev(seq_len(ncol(bathy)))])

  return(r)
}
