#' Generate file names to download the chelsa present dataset
#'
#' This function creates a vector of paths needed to download the CHELSA present
#' dataset
#' @param dataset the name of the dataset of interest (currently unused)
#' @param bio_var the variable of interest
#' @returns a vector of times, one per band
#'
#' @keywords internal
filenames_chelsa_present <- function(dataset, bio_var) {
  var_index <- substr(bio_var, nchar(bio_var) - 1, nchar(bio_var))

  # chelsa02 hosts 512x512 tiled Cloud-Optimized GeoTIFFs (COGs)
  chelsa_root <- "https://zhc-c.s3.cloud.switch.ch/chelsa02/chelsa/global/"
  if (substr(bio_var, 1, 3) == "bio") {
    # bio01..bio19 keep zero-padding on chelsa02
    var_name <- paste0("bio", var_index)
    return(paste0(
      chelsa_root, "bioclim/", var_name, "/1981-2010/CHELSA_",
      var_name, "_1981-2010_V.2.1.tif"
    ))
  } else if (grepl("npp", bio_var)) {
    return(paste0(
      chelsa_root, "bioclim/npp/1981-2010/CHELSA_npp_1981-2010_V.2.1.tif"
    ))
  } else if (grepl("temperature_min", bio_var)) {
    var_prefix <- "tasmin"
  } else if (grepl("temperature_max", bio_var)) {
    var_prefix <- "tasmax"
  } else if (grepl("temperature_", bio_var)) {
    var_prefix <- "tas"
  } else if (substr(bio_var, 1, 3) == "pre") {
    var_prefix <- "pr"
  }
  paste0(
    chelsa_root, "climatologies/", var_prefix, "/1981-2010/CHELSA_",
    var_prefix, "_", var_index, "_1981-2010_V.2.1.tif"
  )
}
