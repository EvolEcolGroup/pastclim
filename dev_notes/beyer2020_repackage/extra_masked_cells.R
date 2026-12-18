work_dir <- commandArgs(trailingOnly = TRUE)[1]
ref_dir <- commandArgs(trailingOnly = TRUE)[2]
read_var <- function(path, var) {
  nc <- ncdf4::nc_open(path)
  on.exit(ncdf4::nc_close(nc))
  ncdf4::ncvar_get(nc, var)
}
npp_path <- file.path(work_dir, "LateQuaternary_MonthlyNPP.nc")
nc <- ncdf4::nc_open(npp_path)
cat("variables in MonthlyNPP file:", names(nc$var), "\n")
print(ncdf4::ncatt_get(nc, 0))
if ("biome" %in% names(nc$var)) print(ncdf4::ncatt_get(nc, "biome")[1:3])
ncdf4::nc_close(nc)
uncut_path <- file.path(work_dir, "Beyer2020_uncut_annual_vars_v1.3.1.nc")
uncut <- read_var(uncut_path, "biome")
npp_biome <- read_var(npp_path, "biome")
cat("uncut biome == MonthlyNPP biome (NA-aware):",
    identical(is.na(uncut), is.na(npp_biome)),
    sum(uncut != npp_biome, na.rm = TRUE), "cells differ\n")
# internal seas: cells removed by v1.3.1 but kept by v1.2.2
cut_new <- read_var(file.path(work_dir, "Beyer2020_annual_vars_v1.3.1.nc"), "bio01")
cut_old <- read_var(file.path(ref_dir, "Beyer2020_annual_vars_v1.2.2.nc"), "bio01")
lon <- read_var(uncut_path, "longitude")
lat <- read_var(uncut_path, "latitude")
extra <- is.na(cut_new) & !is.na(cut_old)
idx <- which(extra, arr.ind = TRUE)
orig_biome <- read_var(file.path(work_dir, "LateQuaternary_Environment.nc"), "biome")
cells <- unique(idx[, 1:2])
static <- apply(cells, 1, function(cl) sum(idx[, 1] == cl[1] & idx[, 2] == cl[2]))
cat("cells with extra NA in v1.3.1:", nrow(cells), "\n")
out <- data.frame(lon = lon[cells[, 1]], lat = lat[cells[, 2]], n_time_steps = static)
out$uncut_biome_t72 <- uncut[cbind(cells, 72)]
out$orig_biome_t72 <- orig_biome[cbind(cells, 72)]
print(out[order(out$n_time_steps, decreasing = TRUE), ][1:30, ])
