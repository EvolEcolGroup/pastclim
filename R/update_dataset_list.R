#' Update the dataset list
#'
#' If a newer dataset list (which includes all the information about the files
#' storing the data for pastclim), download it and start using it as
#' 'dataset_list_included.csv' in
#' `tools::R_user_dir("pastclim","config")`. If the latter is present, the last
#' column, named 'dataset_list_v', provides the version of this table, and the
#' most advanced table is used.
#'
#' If the server of the list (GitHub) does not respond, it stops with an error
#' that names the server and says to try again later.
#'
#' @param on_cran boolean to make this function run on ci tests using tempdir
#' @returns TRUE if the dataset was updated
#' @examples
#' \dontrun{
#' # get the latest list of datasets from the pastclim repository
#' update_dataset_list()
#' }
#' @export

update_dataset_list <- function(on_cran = FALSE) {
  downloaded_table <- tempfile(fileext = ".csv")
  on.exit(unlink(downloaded_table))
  # download the list from github (explaining the error if the server does
  # not respond)
  download_or_explain("https://raw.githubusercontent.com/EvolEcolGroup/pastclim/dataset_list/dataset_list_included.csv", # nolint
    destfile = downloaded_table,
    quiet = FALSE
  )
  new_table_github <- utils::read.csv(downloaded_table)
  # if the github version is more recent, copy it into config
  if (utils::compareVersion(
    new_table_github$dataset_list_v[1],
    getOption("pastclim.dataset_list")$dataset_list_v[1]
  ) == 1) {
    # set the config directory (we use the tempdir if we are on CRAN)
    if (!on_cran) {
      config_dir <- tools::R_user_dir("pastclim", "config")
    } else {
      config_dir <- tempdir()
    }
    if (!dir.exists(config_dir)) {
      dir.create(config_dir, recursive = TRUE)
    }
    copied <- file.copy(
      from = downloaded_table,
      to = file.path(config_dir, "dataset_list_included.csv"),
      overwrite = TRUE
    )
    # stop if the new list could not be saved
    if (!copied) {
      stop("A newer dataset list was found, but it could not be saved to ",
           config_dir, ".")
    }
    # update the list used in this session
    options(pastclim.dataset_list = load_dataset_list(on_cran = on_cran))
    message("The dataset list was updated.")
    return(TRUE)
  } else {
    message(
      "The dataset list currently installed is already ",
      "the latest version."
    )
    return(FALSE)
  }
}
