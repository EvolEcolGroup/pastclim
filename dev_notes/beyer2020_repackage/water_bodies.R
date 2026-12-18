# What are the "water bodies" (biome 0) of the 2020 Beyer file, which the 2021
# monthly vegetation file replaces with other biomes?
# Run with: Rscript water_bodies.R <dir with the figshare files> <output dir>

args <- commandArgs(trailingOnly = TRUE)
work_dir <- args[1]
out_dir <- args[2]
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

#' Read a whole variable from a netCDF file
#'
#' @param path the file
#' @param var the variable name
#' @return an array (longitude, latitude, time)
#' @examples
#' \dontrun{
#' read_var("file.nc", "biome")
#' }
read_var <- function(path, var) {
  nc <- ncdf4::nc_open(path)
  on.exit(ncdf4::nc_close(nc))
  ncdf4::ncvar_get(nc, var)
}

env_path <- file.path(work_dir, "LateQuaternary_Environment.nc")
npp_path <- file.path(work_dir, "LateQuaternary_MonthlyNPP.nc")
lon <- read_var(env_path, "longitude")
lat <- read_var(env_path, "latitude")
time_bp <- read_var(env_path, "time")
biome_2020 <- read_var(env_path, "biome")
biome_2021 <- read_var(npp_path, "biome")
npp_2020 <- read_var(env_path, "npp")
npp_2021 <- read_var(npp_path, "npp")
water <- !is.na(biome_2020) & biome_2020 == 0
dims <- dim(biome_2020)

options(width = 200)

# 1. how many, and when ------------------------------------------------------
per_time <- tibble::tibble(
  time_bp = time_bp,
  n_land = apply(!is.na(biome_2020), 3, sum),
  n_water_2020 = apply(water, 3, sum),
  n_water_2021 = apply(!is.na(biome_2021) & biome_2021 == 0, 3, sum),
  n_ice_2020 = apply(!is.na(biome_2020) & biome_2020 == 28, 3, sum)
)
cat("== water-body cells per time step\n")
print(as.data.frame(per_time))

# 2. are they the same cells through time? -----------------------------------
n_steps <- apply(water, c(1, 2), sum)
cat("\n== number of time steps (of 72) in which a cell is a water body\n")
print(table(cut(n_steps[n_steps > 0], c(0, 1, 2, 5, 10, 20, 40, 71, 72))))
cat("cells ever a water body:", sum(n_steps > 0), "\n")

# 3. vegetation in them ------------------------------------------------------
cat("\n== npp in water-body cells, 2020 and 2021\n")
print(summary(npp_2020[water]))
print(summary(npp_2021[water]))

# 4. neighbours --------------------------------------------------------------
idx <- which(water, arr.ind = TRUE)
#' Biomes of the 8 neighbours of a set of cells
#'
#' @param idx a matrix of (longitude, latitude, time) indices
#' @param biome the biome array
#' @return a matrix with one row per cell and 8 columns (NA outside the grid
#'   and in the sea); longitude wraps around
#' @examples
#' \dontrun{
#' neighbours(idx, biome_2020)
#' }
neighbours <- function(idx, biome) {
  shifts <- expand.grid(di = -1:1, dj = -1:1)
  shifts <- shifts[!(shifts$di == 0 & shifts$dj == 0), ]
  sapply(seq_len(nrow(shifts)), function(k) {
    i <- (idx[, 1] + shifts$di[k] - 1) %% dims[1] + 1
    j <- idx[, 2] + shifts$dj[k]
    inside <- j >= 1 & j <= dims[2]
    out <- rep(NA_real_, nrow(idx))
    out[inside] <- biome[cbind(i[inside], j[inside], idx[inside, 3])]
    out
  })
}
#' Most common value in each row, ignoring some values
#'
#' @param m a matrix
#' @param ignore values to leave out
#' @return a vector with the most common value of each row (NA if none)
#' @examples
#' majority(matrix(c(1, 1, 2, 0), nrow = 1), ignore = 0)
majority <- function(m, ignore = numeric(0)) {
  apply(m, 1, function(x) {
    x <- x[!is.na(x) & !(x %in% ignore)]
    if (length(x) == 0) {
      return(NA_real_)
    }
    as.numeric(names(which.max(table(x))))
  })
}

set.seed(42)
land <- which(!is.na(biome_2020) & !water, arr.ind = TRUE)
land_sample <- land[sample(nrow(land), 200000), ]

nb_water <- neighbours(idx, biome_2020)
nb_land <- neighbours(land_sample, biome_2020)
summarise_nb <- function(nb, label) {
  tibble::tibble(
    cells = label,
    n = nrow(nb),
    share_next_to_sea = mean(rowSums(is.na(nb)) > 0),
    share_next_to_ice = mean(rowSums(nb == 28, na.rm = TRUE) > 0),
    share_next_to_water = mean(rowSums(nb == 0, na.rm = TRUE) > 0),
    share_all_neighbours_water_or_sea = mean(
      rowSums(is.na(nb) | nb == 0) == 8
    )
  )
}
cat("\n== what surrounds them (2020 biomes of the 8 neighbours)\n")
print(as.data.frame(dplyr::bind_rows(
  summarise_nb(nb_water, "water bodies"),
  summarise_nb(nb_land, "random other land cells")
)))

# 5. does 2021 just fill in the surrounding biome? ---------------------------
maj_water <- majority(nb_water, ignore = 0)
b21_water <- biome_2021[idx]
maj_land <- majority(nb_land, ignore = 0)
b20_land <- biome_2020[land_sample]
cat("\n== 2021 biome of a water-body cell vs the most common 2020 biome",
    "around it\n")
cat(
  "water bodies: 2021 biome equals the most common neighbouring biome in",
  round(mean(b21_water == maj_water, na.rm = TRUE), 3), "of cells\n"
)
cat(
  "baseline (other land cells): own biome equals the most common",
  "neighbouring biome in", round(mean(b20_land == maj_land, na.rm = TRUE), 3),
  "of cells\n"
)
cat("2021 biomes given to the water-body cells:\n")
print(sort(table(b21_water), decreasing = TRUE))

# 6. present-day lakes at time 0 ----------------------------------------------
i0 <- which(time_bp == 0)
lakes <- tibble::tribble(
  ~lake, ~lat, ~lon,
  "Superior", 47.7, -87.5, "Michigan", 44.0, -87.0, "Huron", 44.8, -82.4,
  "Erie", 42.2, -81.2, "Ontario", 43.7, -77.9, "Winnipeg", 52.5, -97.5,
  "Great Bear", 66.0, -121.0, "Great Slave", 61.5, -114.0,
  "Victoria", -1.0, 33.0, "Tanganyika", -6.0, 29.5, "Malawi", -12.0, 34.5,
  "Chad", 13.0, 14.5, "Baikal", 53.5, 108.0, "Ladoga", 61.0, 31.5,
  "Onega", 61.7, 35.5, "Balkhash", 46.5, 74.5, "Aral", 45.0, 60.0,
  "Issyk-Kul", 42.4, 77.3, "Titicaca", -15.8, -69.4, "Eyre", -28.4, 137.3
)
cell_of <- function(x, centres) which.min(abs(centres - x))
lakes$biome_2020_t0 <- mapply(function(la, lo) {
  biome_2020[cell_of(lo, lon), cell_of(la, lat), i0]
}, lakes$lat, lakes$lon)
lakes$water_or_sea_3x3_t0 <- mapply(function(la, lo) {
  i <- (cell_of(lo, lon) + (-1:1) - 1) %% dims[1] + 1
  j <- pmin(pmax(cell_of(la, lat) + (-1:1), 1), dims[2])
  b <- biome_2020[i, j, i0]
  paste0(sum(b == 0, na.rm = TRUE), " water, ", sum(is.na(b)), " sea")
}, lakes$lat, lakes$lon)
cat("\n== major present-day lakes at time 0 (2020 file)\n")
print(as.data.frame(lakes))

# 7. exposed shelf ----------------------------------------------------------------
# cells that are land at a time step but sea (NA) at time 0
sea_now <- is.na(biome_2020[, , i0])
on_shelf <- array(sea_now, dims) & !is.na(biome_2020)
cat("\n== exposed continental shelf (land then, sea at time 0)\n")
cat(
  "water-body cells on exposed shelf:", sum(water & on_shelf), "of",
  sum(water), sprintf("(%.1f%%)", 100 * mean(on_shelf[water])), "\n"
)
cat(
  "exposed-shelf cells that are water bodies:", sum(water & on_shelf), "of",
  sum(on_shelf), sprintf("(%.1f%%)", 100 * mean(water[on_shelf])), "\n"
)
shelf_biomes <- biome_2020[on_shelf & !water]
cat("2020 biomes of the other exposed-shelf cells (top 10):\n")
print(head(sort(table(shelf_biomes), decreasing = TRUE), 10))
cat("\nwater-body cells at time 0:\n")
w0 <- which(water[, , i0], arr.ind = TRUE)
print(data.frame(
  lon = lon[w0[, 1]], lat = lat[w0[, 2]],
  biome_2021 = biome_2021[cbind(w0, i0)]
))

# 8. maps ----------------------------------------------------------------------
grid_lon <- rep(lon, times = length(lat))
grid_lat <- rep(lat, each = length(lon))
map_times <- c(0, -6000, -12000, -21000, -60000, -120000)
map_data <- dplyr::bind_rows(lapply(map_times, function(t) {
  k <- which(time_bp == t)
  b <- biome_2020[, , k]
  tibble::tibble(
    lon = grid_lon,
    lat = grid_lat,
    class = dplyr::case_when(
      is.na(as.vector(b)) ~ NA_character_,
      as.vector(b) == 0 ~ "water body (2020)",
      as.vector(b) == 28 ~ "ice",
      .default = "other land"
    ),
    time = paste(t, "years BP")
  )
})) |>
  dplyr::filter(!is.na(class)) |>
  dplyr::mutate(
    time = factor(time, levels = paste(map_times, "years BP")),
    class = factor(class, levels = c("other land", "ice", "water body (2020)"))
  )
p <- ggplot2::ggplot(map_data, ggplot2::aes(lon, lat, fill = class)) +
  ggplot2::geom_raster() +
  ggplot2::scale_fill_manual(values = c(
    "other land" = "grey80", "ice" = "#9ecae1",
    "water body (2020)" = "#d7301f"
  )) +
  ggplot2::facet_wrap(~time, ncol = 2) +
  ggplot2::coord_equal(expand = FALSE) +
  ggplot2::labs(
    x = "Longitude (degrees)", y = "Latitude (degrees)", fill = NULL,
    title = "Beyer 2020 biome 0 ('water bodies') through time"
  ) +
  ggplot2::theme_minimal() +
  ggplot2::theme(legend.position = "bottom")
ggplot2::ggsave(file.path(out_dir, "water_bodies_2020.png"), p,
  width = 14, height = 11, dpi = 150, bg = "white"
)

# persistence map
pers <- tibble::tibble(
  lon = grid_lon,
  lat = grid_lat,
  n_steps = as.vector(n_steps),
  land = as.vector(apply(!is.na(biome_2020), c(1, 2), any))
) |>
  dplyr::filter(land)
p2 <- ggplot2::ggplot(pers, ggplot2::aes(lon, lat)) +
  ggplot2::geom_raster(fill = "grey85") +
  ggplot2::geom_raster(
    data = dplyr::filter(pers, n_steps > 0),
    ggplot2::aes(fill = n_steps)
  ) +
  ggplot2::scale_fill_viridis_c(option = "inferno", direction = -1) +
  ggplot2::coord_equal(expand = FALSE) +
  ggplot2::labs(
    x = "Longitude (degrees)", y = "Latitude (degrees)",
    fill = "Time steps\nas water body\n(of 72)",
    title = "How often each cell is a 'water body' in the 2020 file"
  ) +
  ggplot2::theme_minimal()
ggplot2::ggsave(file.path(out_dir, "water_bodies_persistence.png"), p2,
  width = 14, height = 6.5, dpi = 150, bg = "white"
)
cat("\nmaps written to", out_dir, "\n")
