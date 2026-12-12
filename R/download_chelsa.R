#' Download the CHELSA modern and future observations.
#'
#' This function downloads annual and monthly variables from the CHELSA v2.1
#' dataset.
#'
#' If a download fails, its bad file is removed (a partial file is kept, to be
#' resumed), and it stops with an error that names the server, and says to try
#' again later if the server may be down (see [check_downloads()]). For a
#' virtual dataset, nothing is downloaded, but the remote files must be
#' reached: if any cannot, it stops with an error that names the server in the
#' same way (see [check_urls()]), and no VRT is built.
#'
#' @param dataset the name of the dataset
#' @param bio_var the variable name
#' @param filename the filename as stored in the `data_path` of `pastclim`
#'   (includes the full data path)
#' @returns TRUE if the requested CHELSA variable was downloaded successfully
#'
#' @keywords internal

# nolint start
# download_chelsa(dataset = "CHELSA_2.1_0.5m_vsi", bio_var = "bio06",
# filename = file.path(get_data_path(), "CHELSA_2.1_0.5m_bio06_vsi.vrt"))
# download_chelsa(dataset = "CHELSA_2.1_GFDL-ESM4_ssp126_0.5m_vsi", bio_var = "bio06",
# filename = file.path(get_data_path(), "CHELSA_2.1_GFDL-ESM4_ssp126_0.5m_bio06_vsi.vrt"))
# download_chelsa(dataset = "CHELSA_2.1_0.5m", bio_var = "bio06",
# filename = file.path(get_data_path(), "CHELSA_2.1_0.5m_bio06.vrt"))
# nolint end

download_chelsa <- function(dataset, bio_var, filename) {
  # if the last 3 letters are vsi, this is a virtual dataset
  if (substr(dataset, nchar(dataset) - 2, nchar(dataset)) == "vsi") {
    virtual <- TRUE
  } else {
    virtual <- FALSE
  }

  # determine optional COG overview level from dataset resolution token
  ov_level <- chelsa_overview_level(dataset)
  if (!virtual && !is.null(ov_level)) {
    stop(
      "coarser CHELSA 2.1 overview resolutions are only supported for ",
      "virtual ('_vsi') datasets"
    )
  }

  # compose download paths
  # the length of the dataset name determines whether it's present or future
  if (length(unlist(strsplit(dataset, "_"))) < 5) {
    download_url <- filenames_chelsa_present(
      dataset = dataset,
      bio_var = bio_var
    )
    time_vector <- 1990
  } else {
    download_url <- filenames_chelsa_future(
      dataset = dataset,
      bio_var = bio_var
    )
    time_vector <- c(2025, 2055, 2075)
  }


  if (virtual) {
    # check that the remote files can be reached, with an error that names
    # the server (and says to try again later if it may be down) if not
    check_urls(download_url)
    # add prefix for vsi dataset
    chelsa_url <- paste0("/vsicurl/", download_url) # urls of target files
  } else { # download the files
    # if we do not have a directory, create one
    chelsa_dir <- file.path(get_data_path(), "chelsa_2.1")
    if (!dir.exists(chelsa_dir)) {
      dir.create(chelsa_dir)
    }
    # and now download the files (so the url is actually a local file)
    chelsa_url <- file.path(chelsa_dir, basename(download_url))
    download_res <- curl::multi_download(download_url,
      destfiles = chelsa_url, resume = TRUE
    )
    # check the http status too, as an error page of the server is saved as
    # (or appended to) the file; check_downloads() removes a bad file, keeps
    # a partial one that can be resumed, and stops with an error that names
    # the server (and says to try again later if it may be down)
    check_downloads(download_res, resume = TRUE, on_failure = "error")
  }
  # nolint start
  # create the vrt file
  # TODO we should capture a warning here and abort
  # vrt_path <- terra::vrt(x = chelsa_url,
  #                        filename = filename,
  #                        options="-separate",
  #                        overwrite=TRUE, return_filename=TRUE)
  # nolint end
  #############################################
  # workaround
  build_vrt_from_template(
    source_urls = chelsa_url,
    destination = filename,
    overview_level = ov_level
  )

  vrt_path <- filename
  #############################

  # chelsa02 monthly temperature COGs (tas/tasmin/tasmax) are stored in Kelvin
  # (offset 0); apply -273.15 in the VRT so terra reads them in degrees Celsius
  band_offset <- if (grepl("^temperature", bio_var)) -273.15 else NULL

  # edit the vrt metadata
  edit_res <- vrt_set_meta(
    vrt_path = vrt_path, description = bio_var,
    time_vector = time_vector, time_bp = FALSE,
    offset = band_offset
  )
  if (!edit_res) {
    file.remove(vrt_path)
    stop(
      "something went wrong setting up this dataset",
      "\n the dataset will need downloading again"
    )
  }
  return(TRUE)
}


#' Map a CHELSA 2.1 dataset name to its COG overview level
#'
#' Extracts the resolution token (`0.5m`, `1m`, `2m`, `4m`, `8m`) from a
#' CHELSA 2.1 dataset name and returns `NULL` for native `0.5m` or the
#' 0-based GDAL `OVERVIEW_LEVEL` index (`0L`..`3L`) for coarser resolutions.
#'
#' @param dataset CHELSA 2.1 dataset name
#' @returns `NULL` for native `0.5m`, or an integer overview level `0L..3L`
#' @noRd
chelsa_overview_level <- function(dataset) {
  tokens <- strsplit(dataset, "_", fixed = TRUE)[[1L]]
  res_token <- if (identical(tokens[length(tokens)], "vsi")) {
    tokens[length(tokens) - 1L]
  } else {
    tokens[length(tokens)]
  }
  switch(res_token,
    "0.5m" = NULL,
    "1m" = 0L,
    "2m" = 1L,
    "4m" = 2L,
    "8m" = 3L,
    stop(
      "unsupported CHELSA 2.1 resolution '", res_token,
      "' in dataset '", dataset, "'"
    )
  )
}
