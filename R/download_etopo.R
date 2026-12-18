#' Download the ETOPO Global relief model
#'
#' This function downloads the ETOPO2022 global relief model at 0.5 or 1
#' arc-minute (i.e. 30 or 60 arc-seconds) resolution. This is a large file
#' (>1Gb).
#'
#' If the download fails, the partial or bad file (e.g. an error page of the
#' server) is removed, with a warning that names the server, and says to try
#' again later if the server may be down (it gave no answer, or answered with
#' an error of its own, e.g. HTTP 503).
#'
#' @param path	character. Path where to download the data to. If left NULL, the
#'   data will be downloaded from the directory returned by [get_data_path()],
#'   and automatically named `etopo2022_{resolution}s_v1.nc`
#' @param resolution numeric resolution in arc-minute (one of 0.5, or 1).
#'   Defaults to 1 arc-minute.
#' @param force logical. If TRUE, the file will be downloaded even if it already
#'   exists.
#' @returns a dataframe produced by [curl::multi_download()] with information
#'   about the download (including error codes)
#'
#' @examples
#' \dontrun{
#' # download the global relief at 1 arc-minute (a large file)
#' download_etopo()
#' }
#' @export

download_etopo <- function(path = NULL, resolution = 1, force = FALSE) {
  if (is.null(path)) {
    path <- get_data_path()
  } else {
    if (!dir.exists(path)) {
      stop("the provided path does not exist")
    }
  }

  if (resolution == 0.5) {
    etopo_url <- "https://www.ngdc.noaa.gov/thredds/fileServer/global/ETOPO2022/30s/30s_bed_elev_netcdf/ETOPO_2022_v1_30s_N90W180_bed.nc" # nolint
  } else if (resolution == 1) {
    etopo_url <- "https://www.ngdc.noaa.gov/thredds/fileServer/global/ETOPO2022/60s/60s_bed_elev_netcdf/ETOPO_2022_v1_60s_N90W180_bed.nc" # nolint
  } else {
    stop("resolution should be one of '0.5' or '1' arc-minutes")
  }

  # download the files
  etopo_filename <- file.path(path, paste0("etopo2022_", resolution, "m_v1.nc"))
  # if the file already exists, do not download it again unless we force it
  if (file.exists(etopo_filename) && !force) {
    message("the file already exists; use `force = TRUE` to download it again")
    return(invisible())
  }

  res <- curl::multi_download(etopo_url,
    destfile = etopo_filename
  )
  # check the http status too, as an error page of the server (e.g. 503) is
  # saved as the file; check_downloads() removes a truncated or bad file, and
  # gives a warning that names the server (and says to try again later if it
  # may be down)
  if (!check_downloads(res, on_failure = "warning")) {
    message(
      "the download was successful; access the relief ",
      "data with `load_etopo()`"
    )
  }
  res
}
