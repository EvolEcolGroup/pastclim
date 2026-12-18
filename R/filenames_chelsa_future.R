#' Generate file names to download the chelsa future dataset
#'
#' This function creates a vector of paths needed to download the CHELSA future
#' dataset
#' @param dataset the name of the dataset of interest
#' @param bio_var the variable of interest
#' @returns a vector of times, one per band
#'
#' @keywords internal

filenames_chelsa_future <- function(dataset, bio_var) {
  # split the dataset name: model is element 3 and scenario element 4
  dataset_parsed <- unlist(strsplit(dataset, "_"))
  gcm <- dataset_parsed[3]
  ssp <- dataset_parsed[4]
  var_index <- substr(bio_var, nchar(bio_var) - 1, nchar(bio_var))

  time_steps <- c("2011-2040", "2041-2070", "2071-2100")
  # chelsa02 hosts 512x512 tiled Cloud-Optimized GeoTIFFs (COGs)
  chelsa_root <- "https://zhc-c.s3.cloud.switch.ch/chelsa02/chelsa/global/"

  if (substr(bio_var, 1, 3) == "bio" || grepl("npp", bio_var)) {
    var_name <- if (grepl("npp", bio_var)) "npp" else paste0("bio", var_index)
    chelsa_files <- paste0(
      chelsa_root, "bioclim/", var_name, "/", time_steps, "/",
      gcm, "/", ssp, "/CHELSA_", tolower(gcm), "_", ssp, "_",
      var_name, "_", time_steps, "_V.2.1.tif"
    )
    return(chelsa_files)
  }

  if (grepl("temperature_min", bio_var)) {
    var_prefix <- "tasmin"
  } else if (grepl("temperature_max", bio_var)) {
    var_prefix <- "tasmax"
  } else if (substr(bio_var, 1, 3) == "tem") {
    var_prefix <- "tas"
  } else if (substr(bio_var, 1, 3) == "pre") {
    var_prefix <- "pr"
  }
  chelsa_files <- paste0(
    chelsa_root, "climatologies/", var_prefix, "/", time_steps, "/",
    gcm, "/", ssp, "/CHELSA_", tolower(gcm), "_r1i1p1f1_w5e5_",
    ssp, "_", var_prefix, "_", var_index, "_", time_steps, "_V.2.1.tif"
  )
  return(chelsa_files)
}
