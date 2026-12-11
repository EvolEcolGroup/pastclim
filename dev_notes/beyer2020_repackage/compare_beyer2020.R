# Compare the Beyer2020 files made by "repackage_beyer2020 rewrite.R" (v1.3.1)
# with the files pastclim uses (v1.2.2), with each other (uncut vs cut), and
# with the original figshare files.
# Run with: Rscript compare_beyer2020.R <work dir> <pastclim data dir>

args <- commandArgs(trailingOnly = TRUE)
work_dir <- args[1]
ref_dir <- args[2]

new_version <- "1.3.1"
ref_version <- "1.2.2"
new_file <- function(type, uncut = FALSE) {
  file.path(work_dir, paste0(
    "Beyer2020_", if (uncut) "uncut_" else "", type, "_vars_v",
    new_version, ".nc"
  ))
}
ref_file <- function(type) {
  file.path(ref_dir, paste0("Beyer2020_", type, "_vars_v", ref_version, ".nc"))
}

#' Compare two numeric arrays cell by cell
#'
#' @param a,b arrays of the same dimensions (NA for missing cells)
#' @return a one-row tibble with the number of cells missing in only one of
#'   them, the number of cells present in both that differ, and the largest
#'   absolute difference among those
#' @examples
#' compare_arrays(array(1:4), array(c(1, 2, NA, 5)))
compare_arrays <- function(a, b) {
  stopifnot(identical(dim(a), dim(b)))
  na_a <- is.na(a)
  na_b <- is.na(b)
  both <- !na_a & !na_b
  diff_ab <- abs(a[both] - b[both])
  tibble::tibble(
    n_cells_present = sum(both),
    n_na_only_first = sum(na_a & !na_b),
    n_na_only_second = sum(!na_a & na_b),
    n_differ = sum(diff_ab > 0),
    max_abs_diff = if (length(diff_ab) > 0) max(diff_ab) else NA_real_
  )
}

#' Read a variable, with its latitudes and times checked against a reference
#'
#' @param nc an open ncdf4 file
#' @param var the variable name
#' @return the array of values
#' @examples
#' \dontrun{
#' get_var(nc, "bio01")
#' }
get_var <- function(nc, var) {
  ncdf4::ncvar_get(nc, var, collapse_degen = FALSE)
}

#' Compare the shared variables of two files
#'
#' @param file_a,file_b paths to netCDF files
#' @param label a label for the comparison
#' @return a tibble with one row per shared variable
#' @examples
#' \dontrun{
#' compare_files("a.nc", "b.nc", "a vs b")
#' }
compare_files <- function(file_a, file_b, label) {
  nc_a <- ncdf4::nc_open(file_a)
  nc_b <- ncdf4::nc_open(file_b)
  on.exit({
    ncdf4::nc_close(nc_a)
    ncdf4::nc_close(nc_b)
  })
  vars_a <- names(nc_a$var)
  vars_b <- names(nc_b$var)
  cat("\n==", label, "\n")
  cat("only in", basename(file_a), ":", setdiff(vars_a, vars_b), "\n")
  cat("only in", basename(file_b), ":", setdiff(vars_b, vars_a), "\n")
  for (dim_name in c("longitude", "latitude", "time")) {
    cat(
      dim_name, "identical:",
      identical(
        as.numeric(ncdf4::ncvar_get(nc_a, dim_name)),
        as.numeric(ncdf4::ncvar_get(nc_b, dim_name))
      ), "\n"
    )
  }
  shared <- intersect(vars_a, vars_b)
  res <- lapply(shared, function(var) {
    att <- function(nc, name) {
      x <- ncdf4::ncatt_get(nc, var, name)
      if (x$hasatt) x$value else NA_character_
    }
    dplyr::bind_cols(
      tibble::tibble(
        comparison = label, variable = var,
        same_units = identical(att(nc_a, "units"), att(nc_b, "units")),
        same_long_name = identical(
          att(nc_a, "long_name"),
          att(nc_b, "long_name")
        ),
        type_first = nc_a$var[[var]]$prec,
        type_second = nc_b$var[[var]]$prec
      ),
      compare_arrays(get_var(nc_a, var), get_var(nc_b, var))
    )
  })
  dplyr::bind_rows(res)
}

#' Check that an uncut file equals the cut file where the cut file has data
#'
#' Cells present in the uncut file and missing in the cut file are split
#' into ice (biome 28 in the uncut annual file) and other cells (expected:
#' internal seas).
#'
#' @param uncut_path,cut_path paths to the uncut and cut files
#' @param biome the biome array of the uncut annual file
#' @param label a label for the comparison
#' @return a tibble with one row per variable
#' @examples
#' \dontrun{
#' compare_uncut_cut("uncut.nc", "cut.nc", biome, "annual")
#' }
compare_uncut_cut <- function(uncut_path, cut_path, biome, label) {
  nc_u <- ncdf4::nc_open(uncut_path)
  nc_c <- ncdf4::nc_open(cut_path)
  on.exit({
    ncdf4::nc_close(nc_u)
    ncdf4::nc_close(nc_c)
  })
  ice <- !is.na(biome) & biome == 28
  res <- lapply(names(nc_u$var), function(var) {
    u <- get_var(nc_u, var)
    k <- get_var(nc_c, var)
    removed <- !is.na(u) & is.na(k)
    dplyr::bind_cols(
      tibble::tibble(comparison = label, variable = var),
      compare_arrays(u, k),
      tibble::tibble(
        n_removed_ice = sum(removed & ice),
        n_removed_other = sum(removed & !ice)
      )
    )
  })
  dplyr::bind_rows(res)
}

#' Compare the uncut files with the original figshare files
#'
#' @param work_dir the folder with the original and the uncut files
#' @return a tibble with one row per variable
#' @examples
#' \dontrun{
#' compare_with_original("~/work")
#' }
compare_with_original <- function(work_dir) {
  nc_o <- ncdf4::nc_open(file.path(work_dir, "LateQuaternary_Environment.nc"))
  nc_npp <- ncdf4::nc_open(file.path(work_dir, "LateQuaternary_MonthlyNPP.nc"))
  nc_ua <- ncdf4::nc_open(new_file("annual", uncut = TRUE))
  nc_um <- ncdf4::nc_open(new_file("monthly", uncut = TRUE))
  on.exit(lapply(list(nc_o, nc_npp, nc_ua, nc_um), ncdf4::nc_close))
  cat("\n== original vs uncut: dimensions\n")
  cat(
    "latitude identical:",
    identical(
      as.numeric(ncdf4::ncvar_get(nc_o, "latitude")),
      as.numeric(ncdf4::ncvar_get(nc_ua, "latitude"))
    ), "\n"
  )
  cat(
    "time (original - 120000) identical:",
    identical(
      as.numeric(ncdf4::ncvar_get(nc_o, "time")) - 120000,
      as.numeric(ncdf4::ncvar_get(nc_ua, "time"))
    ), "\n"
  )
  annual <- c("biome", "npp", "lai", paste0("BIO", c(1, 4:14, 16:19)))
  new_name <- function(x) {
    bio_number <- suppressWarnings(as.integer(sub("BIO", "", x)))
    ifelse(grepl("^BIO", x), sprintf("bio%02d", bio_number), x)
  }
  res_annual <- lapply(annual, function(var) {
    dplyr::bind_cols(
      tibble::tibble(
        comparison = "original vs uncut annual",
        variable = new_name(var)
      ),
      compare_arrays(get_var(nc_o, var), get_var(nc_ua, new_name(var)))
    )
  })
  monthly <- c(
    "temperature", "precipitation", "cloudiness", "relative_humidity",
    "wind_speed", "mo_npp"
  )
  res_monthly <- lapply(monthly, function(var) {
    nc_src <- if (var == "mo_npp") nc_npp else nc_o
    orig <- get_var(nc_src, var)
    per_month <- lapply(1:12, function(m) {
      compare_arrays(
        orig[, , m, , drop = TRUE],
        get_var(nc_um, sprintf("%s_%02d", var, m))[, , , drop = TRUE]
      )
    })
    per_month <- dplyr::bind_rows(per_month)
    tibble::tibble(
      comparison = "original vs uncut monthly (12 months)",
      variable = var,
      n_cells_present = sum(per_month$n_cells_present),
      n_na_only_first = sum(per_month$n_na_only_first),
      n_na_only_second = sum(per_month$n_na_only_second),
      n_differ = sum(per_month$n_differ),
      max_abs_diff = max(per_month$max_abs_diff)
    )
  })
  dplyr::bind_rows(res_annual, res_monthly)
}

options(width = 200, pillar.width = 200)
print_all <- function(x) print(as.data.frame(x), digits = 4)

# 1. new cut files vs the files pastclim uses
res_ref <- dplyr::bind_rows(
  compare_files(
    new_file("annual"), ref_file("annual"), "annual v1.3.1 vs v1.2.2"
  ),
  compare_files(
    new_file("monthly"), ref_file("monthly"), "monthly v1.3.1 vs v1.2.2"
  )
)
cat("\n== cut v1.3.1 (first) vs pastclim v1.2.2 (second)\n")
print_all(res_ref)

# 2. uncut vs cut
nc_ua <- ncdf4::nc_open(new_file("annual", uncut = TRUE))
biome_uncut <- get_var(nc_ua, "biome")
ncdf4::nc_close(nc_ua)
res_uc <- dplyr::bind_rows(
  compare_uncut_cut(
    new_file("annual", uncut = TRUE), new_file("annual"),
    biome_uncut, "uncut vs cut annual"
  ),
  compare_uncut_cut(
    new_file("monthly", uncut = TRUE), new_file("monthly"),
    biome_uncut, "uncut vs cut monthly"
  )
)
cat("\n== uncut (first) vs cut (second), v1.3.1\n")
print_all(res_uc)

# 3. uncut vs the original figshare files
res_orig <- compare_with_original(work_dir)
cat("\n== original (first) vs uncut (second)\n")
print_all(res_orig)

readr::write_csv(
  dplyr::bind_rows(res_ref, res_uc, res_orig),
  file.path(work_dir, "comparison_beyer2020.csv")
)
