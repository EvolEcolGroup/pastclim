work_dir <- commandArgs(trailingOnly = TRUE)[1]
ref_dir <- commandArgs(trailingOnly = TRUE)[2]
read_var <- function(path, var) {
  nc <- ncdf4::nc_open(path)
  on.exit(ncdf4::nc_close(nc))
  ncdf4::ncvar_get(nc, var)
}
orig_path <- file.path(work_dir, "LateQuaternary_Environment.nc")
nc <- ncdf4::nc_open(orig_path)
cat("original biome type:", nc$var$biome$prec, "\n")
print(ncdf4::ncatt_get(nc, "biome")[c("_FillValue", "missing_value", "scale_factor", "add_offset")])
cat("original time (first, last):", range(ncdf4::ncvar_get(nc, "time")), "\n")
print(ncdf4::ncatt_get(nc, "time"))
ncdf4::nc_close(nc)
orig <- read_var(orig_path, "biome")
uncut <- read_var(file.path(work_dir, "Beyer2020_uncut_annual_vars_v1.3.1.nc"), "biome")
old <- read_var(file.path(ref_dir, "Beyer2020_annual_vars_v1.2.2.nc"), "biome")
cat("uncut time (first, last):", range(read_var(file.path(work_dir, "Beyer2020_uncut_annual_vars_v1.3.1.nc"), "time")), "\n")
cat("distinct original values:\n"); print(table(orig, useNA = "ifany"))
differ <- !is.na(orig) & !is.na(uncut) & orig != uncut
cat("original -> uncut, cells that differ:\n")
print(table(original = orig[differ], uncut = uncut[differ]))
cat("time steps with differences:\n"); print(table(which(differ, arr.ind = TRUE)[, 3]))
differ_old <- !is.na(orig) & !is.na(old) & orig != old
cat("original vs v1.2.2 biome: cells that differ:", sum(differ_old), "\n")
