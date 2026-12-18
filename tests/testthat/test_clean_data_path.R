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

test_that("clean data path", {
  files_in_data_path <- list.files(get_data_path())
  expect_message(
    clean_data_path(ask = FALSE),
    "Everything is"
  )
  # the files should not be touched
  expect_equal(files_in_data_path, list.files(get_data_path()))
  # now create a spurious file
  file_to_add <- "example_climate_v0.0.1.nc"
  write.csv("blash", file.path(get_data_path(), file_to_add))
  # now the extra file is there
  expect_true(file_to_add %in% list.files(get_data_path()))
  expect_true(clean_data_path(ask = FALSE))
  # now it's gone
  expect_false(file_to_add %in% list.files(get_data_path()))

  # dataset cache directories (worldclim_2.1, paleoclim_1.0, chelsa_2.1)
  # must not be flagged as obsolete
  cache_dirs <- c("worldclim_2.1", "paleoclim_1.0", "chelsa_2.1")
  for (d in cache_dirs) {
    dir.create(file.path(get_data_path(), d))
  }
  expect_message(
    clean_data_path(ask = FALSE),
    "Everything is"
  )
  for (d in cache_dirs) {
    expect_true(dir.exists(file.path(get_data_path(), d)))
  }

  # VRTs of virtual CHELSA datasets built by pastclim 2.2.0 (v1.0.0), and
  # those of CHELSA 2.1 built by its development versions (v1.1.0), point to
  # urls that no longer exist, so they are obsolete; the current ones are kept
  old_vrts <- c(
    "CHELSA_2.1_0.5m_bio01_v1.0.0_vsi.vrt",
    "CHELSA_2.1_0.5m_bio01_v1.1.0_vsi.vrt",
    "CHELSA_trace21k_1.0_0.5m_bio01_v1.0.0.vrt"
  )
  new_vrts <- c(
    "CHELSA_2.1_0.5m_bio01_v1.2.0_vsi.vrt",
    "CHELSA_trace21k_1.0_0.5m_bio01_v1.1.0.vrt"
  )
  for (this_vrt in c(old_vrts, new_vrts)) {
    writeLines("<VRTDataset/>", file.path(get_data_path(), this_vrt))
  }
  expect_true(clean_data_path(ask = FALSE))
  expect_false(any(old_vrts %in% list.files(get_data_path())))
  expect_true(all(new_vrts %in% list.files(get_data_path())))
})

################################################################################
# clean up for the next test
unlink(data_path, recursive = TRUE)
