# Compare the vegetation variables (biome, npp, lai) of the two Beyer files on
# figshare (article 12293345): LateQuaternary_Environment.nc (2020) and
# LateQuaternary_MonthlyNPP.nc ("Late Quaternary Monthly Vegetation v1.0",
# 2021).
# Run with: Rscript vegetation_2020_vs_2021.R <dir with the figshare files>

work_dir <- commandArgs(trailingOnly = TRUE)[1]

#' Read a whole variable from a netCDF file
#'
#' @param path the file
#' @param var the variable name
#' @return an array (longitude, latitude, time)
#' @examples
#' \dontrun{
#' read_var("file.nc", "npp")
#' }
read_var <- function(path, var) {
  nc <- ncdf4::nc_open(path)
  on.exit(ncdf4::nc_close(nc))
  ncdf4::ncvar_get(nc, var)
}

path_2020 <- file.path(work_dir, "LateQuaternary_Environment.nc")
path_2021 <- file.path(work_dir, "LateQuaternary_MonthlyNPP.nc")
for (d in c("longitude", "latitude", "time")) {
  cat(d, "identical:", identical(
    read_var(path_2020, d),
    read_var(path_2021, d)
  ), "\n")
}
time_bp <- read_var(path_2020, "time")
lat <- read_var(path_2020, "latitude")
biome_2020 <- read_var(path_2020, "biome")
biome_2021 <- read_var(path_2021, "biome")
biome_differs <- !is.na(biome_2020) & biome_2020 != biome_2021
cat(
  "\nbiome: differing cell-timesteps", sum(biome_differs),
  "; of which 2020 'water bodies' (0):", sum(biome_differs & biome_2020 == 0),
  "\n"
)

i0 <- which(time_bp == 0)
lat_band <- cut(lat, c(-60, -30, 0, 30, 60, 90))
for (var in c("npp", "lai")) {
  v_2020 <- read_var(path_2020, var)
  v_2021 <- read_var(path_2021, var)
  ok <- !is.na(v_2020) & !is.na(v_2021)
  differ <- ok & v_2020 != v_2021
  cat("\n==", var, "\n")
  cat(
    "missing only in 2020:", sum(is.na(v_2020) & !is.na(v_2021)),
    "; only in 2021:", sum(!is.na(v_2020) & is.na(v_2021)), "\n"
  )
  cat(
    "differing cell-timesteps:", sum(differ), "of", sum(ok),
    sprintf("(%.1f%%)", 100 * mean(differ[ok])), "\n"
  )
  cat(
    "of which biome also differs:", sum(differ & biome_differs),
    "; biome the same:", sum(differ & !biome_differs), "\n"
  )
  cat(
    "2020 is 0 and 2021 > 0:", sum(ok & v_2020 == 0 & v_2021 > 0),
    "; 2020 > 0 and 2021 is 0:", sum(ok & v_2020 > 0 & v_2021 == 0), "\n"
  )
  delta <- (v_2021 - v_2020)[differ]
  cat("2021 - 2020 where they differ, quantiles:\n")
  print(signif(quantile(delta, c(0, 0.05, 0.25, 0.5, 0.75, 0.95, 1)), 4))
  cat("share with 2021 > 2020:", round(mean(delta > 0), 3), "\n")
  cat(
    "mean 2020:", signif(mean(v_2020[ok]), 4),
    "; mean 2021:", signif(mean(v_2021[ok]), 4),
    "; max abs difference:", signif(max(abs(delta)), 4), "\n"
  )
  share_by_time <- sapply(seq_along(time_bp), function(k) {
    mean(differ[, , k][ok[, , k]])
  })
  cat("percent of cells differing, by time (years BP):\n")
  print(round(100 * stats::setNames(share_by_time, time_bp), 1))
  ok0 <- ok[, , i0]
  cat(
    "time 0: differing", sum(differ[, , i0]), "of", sum(ok0),
    "; mean 2020", signif(mean(v_2020[, , i0][ok0]), 4),
    "; mean 2021", signif(mean(v_2021[, , i0][ok0]), 4), "\n"
  )
  band_array <- array(
    rep(rep(lat_band, each = dim(v_2020)[1]), times = dim(v_2020)[3]),
    dim(v_2020)
  )
  for (band in levels(lat_band)) {
    m <- ok & band_array == band
    cat(
      "  latitude", band, ": % differing", round(100 * mean(differ[m]), 1),
      "; mean 2020", signif(mean(v_2020[m]), 4),
      "; mean 2021", signif(mean(v_2021[m]), 4), "\n"
    )
  }
}
