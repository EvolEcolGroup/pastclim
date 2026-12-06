# set up data path for this test
data_path <- file.path(tempdir(), "pastclim_data")
# it should not exist, but remove it just in case
unlink(data_path, recursive = TRUE)
# set data path
set_data_path(
  path_to_nc = data_path,
  ask = FALSE,
  write_config = FALSE,
  copy_example = TRUE
)
################################################################################

test_that("load_dataset_list", {
  # now create a file in the tempdir
  new_table <- load_dataset_list(on_cran = TRUE)
  # now update to the version
  new_table$dataset_list_v[1] <- "99.0.0"

  write.csv(new_table,
    file.path(tempdir(), "dataset_list_included.csv"),
    row.names = FALSE
  )
  # now check the version when we reload the dataset
  expect_true(load_dataset_list(on_cran = TRUE)$dataset_list_v[1] == "99.0.0")
})

test_that("dataset_list_included urls and download_function are well-formed", {
  tbl <- pastclim:::dataset_list_included
  # every non-empty download_path must start with http:// or https://
  non_empty_urls <- tbl$download_path[tbl$download_path != ""]
  expect_true(all(grepl("^https?://", non_empty_urls)))
  # every non-empty download_function must name a download_* helper
  non_empty_fns <- tbl$download_function[tbl$download_function != ""]
  expect_true(all(grepl("^download_", non_empty_fns)))
  # for Barreto2023, each url must point to the matching file_name
  barreto <- tbl[tbl$dataset == "Barreto2023", ]
  expect_equal(basename(barreto$download_path), barreto$file_name)

  # CHELSA 2.1 coarse VSI overview tiers (1m, 2m, 4m, 8m): 16 datasets x 44 vars
  for (res in c("1m", "2m", "4m", "8m")) {
    pat <- paste0("^CHELSA_2\\.1.*_", res, "_vsi$")
    sub_tbl <- tbl[grepl(pat, tbl$dataset), ]
    expect_equal(length(unique(sub_tbl$dataset)), 16L)
    expect_equal(nrow(sub_tbl), 16L * 44L)
    expect_true(all(sub_tbl$download_function == "download_chelsa"))
    expect_true(all(grepl(
      paste0("_", res, "_.*_vsi\\.vrt$"),
      sub_tbl$file_name
    )))
  }
})

################################################################################
# clean up for the next test
unlink(data_path, recursive = TRUE)
