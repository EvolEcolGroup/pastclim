#' Extract local climate for one or more locations for a given time slice.
#'
#' This function extract local climate for a set of locations at the appropriate
#' times (selecting the closest time slice available for the specific date
#' associated with each location).
#'
#' @param x a data.frame with columns x and y coordinates(see `coords` for
#'   standard coordinate names, or how to use custom ones), plus optional
#'   columns `time_bp` or `time_ce` (depending on the units used) and `name`.
#'   Alternatively, a vector of cell numbers.
#' @param time_bp used if no `time_bp` column is present in `x`: the dates in
#'   years before present (negative values represent time before present, i.e.
#'   1950, positive values time in the future) for each location.
#' @param time_ce time in years CE as an alternative to `time_bp`. Only one of
#'   `time_bp` or `time_ce` should be used.
#' @param coords a vector of length two giving the names of the "x" and "y"
#'   coordinates, as found in `data`. If left to NULL, the function will try to
#'   guess the columns based on standard names `c("x", "y")`, `c("X","Y")`,
#'   `c("longitude", "latitude")`, or `c("lon", "lat")`. Coordinates whose
#'   names contain "lon" and "lat" (e.g. `longitude` and `latitude`), with
#'   values within the ranges of longitude and latitude, are taken as
#'   geographic, and projected (with a warning) to the coordinate reference
#'   system of the climate data if it is projected.
#' @param region_series a [`terra::SpatRasterDataset`] obtained with
#'   [region_series()]
#' @param nn_interpol boolean determining whether nearest neighbour
#'   interpolation is used to estimate climate for cells that lack such
#'   information (i.e. they are under water or ice). By default, interpolation
#'   is only performed from the first ring of nearest neighbours; if climate is
#'   not available, NA will be returned for that location. The number of
#'   neighbours can be changed with the argument `directions`. `nn_interpol`
#'   defaults to TRUE.
#' @param buffer boolean determining whether the variable will be returned as
#'   the mean (or modal category for `biome`) of a buffer that includes the
#'   focal cell and its neighbours, applied to all locations (including those
#'   with valid data in the focal cell). If set to TRUE, it overrides
#'   `nn_interpol` (which only interpolates from neighbours when the focal cell
#'   is NA, giving the same estimate as `buffer` for those NA cells). The
#'   neighbours included in the buffer are determined by the argument
#'   `directions`. `buffer` defaults to FALSE.
#' @param directions character or matrix to indicate the directions in which
#'   cells are considered connected when using `nn_interpol` or `buffer`. The
#'   following character values are allowed: "rook" or "4" for the horizontal
#'   and vertical neighbours; "bishop" to get the diagonal neighbours; "queen"
#'   or "8" to get the vertical, horizontal and diagonal neighbours; or "16" for
#'   knight and one-cell queen move neighbours. If directions is a matrix it
#'   should have odd dimensions and have logical (or 0, 1) values.
#' @param n_cores positive integer giving the number of parallel worker
#'   processes used when extracting from multi-band virtual (`.vrt`) datasets
#'   such as CHELSA `*_vsi` (default `1`, sequential). Ignored for non-VRT
#'   datasets.
#' @returns a data.frame with the climatic variables of interest.
#' @export

location_slice_from_region_series <- # nolint
  function(x,
           time_bp = NULL,
           time_ce = NULL,
           coords = NULL,
           region_series,
           nn_interpol = TRUE,
           buffer = FALSE,
           directions = 8,
           n_cores = 1L) {
    n_cores <- validate_n_cores(n_cores)
    # get the region series for this dataset
    climate_brick <- region_series
    bio_variables <- names(region_series)

    time_bp <- check_time_vars(time_bp = time_bp, time_ce = time_ce)
    # boolean whether we will need to read time_ce instead of time_bp
    read_ce <- FALSE
    if (any(!is.null(time_ce), "time_ce" %in% names(x))) {
      read_ce <- TRUE
    }

    # if we have a data.frame
    if (inherits(x, "data.frame")) {
      coords <- check_coords_names(x, coords)
      # coordinates have to be numbers (strings are not coerced)
      if (!all(vapply(x[coords], is.numeric, logical(1)))) {
        stop("coordinates must be numeric")
      }

      # check how time has been provided
      # first make sure that, if there is a column, only one is provided
      if (all(c("time_bp", "time_ce") %in% names(x))) {
        stop(
          "in x, there should only be either a 'time_bp' column, or ",
          "a 'time_ce' column"
        )
      }
      # check whether we have time both in the df and in the vector
      if (all(
        any(c("time_bp", "time_ce") %in% names(x)),
        any(!is.null(time_bp), !is.null(time_ce))
      )) {
        stop(
          "times should either be given as a column of x, or as values ",
          "for time_bp or time_ce,",
          "not both at the same time!"
        )
      }
      # check if it is missing everywhere
      if (all(
        all(!c("time_bp", "time_ce") %in% names(x)),
        all(is.null(time_bp), is.null(time_ce))
      )) {
        stop(
          "missing times: they should either be given as a column of x, ",
          "or as values for time_bp or time_ce"
        )
      }
      locations_data <- x
    } else if (is.numeric(x)) {
      locations_data <- data.frame(cell_number = x)
    } else {
      stop("x should be either a data.frame or a numeric vector")
    }
    # add time_bp if needed
    if (!is.null(time_bp)) {
      locations_data$time_bp <- time_bp
    }
    if ("time_ce" %in% names(locations_data)) {
      locations_data$time_bp <- locations_data$time_ce - 1950
    }

    # reorder input by time
    orig_id <- order(locations_data$time_bp)
    locations_data <- locations_data[order(locations_data$time_bp), ]
    time_indeces <- NULL
    # store coordinates in their own data.frame to be used for terra operations
    if (inherits(x, "data.frame")) {
      coords_df <- locations_data[, coords]
    } else {
      # terra can not extract by cell number when using 'layer' (see below),
      # so we convert cell numbers to coordinates
      coords_df <- as.data.frame(terra::xyFromCell(
        climate_brick[[1]],
        locations_data$cell_number
      ))
    }

    # now sort out the time slices corresponding to each location
    times <- time_bp(climate_brick)
    time_indeces <- time_bp_to_index(
      time_bp = locations_data$time_bp, time_steps = times
    )
    locations_data$time_bp_slice <- times[time_indeces]

    # the coordinates of each location, in the CRS of the raster: longitude
    # and latitude are projected if the raster is projected, as
    # terra::extract() does for a data.frame of coordinates (cell numbers are
    # already in the CRS of the raster)
    location_xy <- as.matrix(coords_df)
    if (inherits(x, "data.frame")) {
      location_xy <- project_lonlat_coords(location_xy, climate_brick[[1]])
    }
    # the raster cell of each location (NA if outside the raster)
    location_cells <- terra::cellFromXY(climate_brick[[1]], location_xy)

    # set GDAL VSI options once for the full extraction (both focal and
    # neighbour passes share GDAL's in-memory VSI_CACHE when reading a VRT)
    if (is_vrt_raster(climate_brick)) {
      opts <- vsi_gdal_opts()
      old_opts <- vapply(
        names(opts),
        function(k) terra::getGDALconfig(k),
        character(1)
      )
      to_set <- names(opts)[!nzchar(old_opts)]
      if (length(to_set) > 0L) {
        for (k in to_set) {
          terra::setGDALconfig(k, opts[[k]])
        }
        on.exit(
          {
            for (k in to_set) {
              terra::setGDALconfig(k, old_opts[[k]])
            }
          },
          add = TRUE
        )
      }
    }

    # if we are not using a buffer, we try to get all the values from
    # specific locations directly
    if (!buffer) {
      # for each bio_variable, extract the value of each location's cell in
      # the layer of its time slice
      for (var in bio_variables) {
        locations_data[[var]] <- extract_cell_layer(
          climate_brick[[var]],
          cells = location_cells,
          layers = time_indeces,
          n_cores = n_cores
        )
      }
    } else {
      # if we are using a buffer, set to NA as we will compute them later
      for (var in bio_variables) {
        locations_data[[var]] <- NA
      }
    }

    # if we interpolate or use a buffer, we have to find the incomplete cases
    if (nn_interpol || buffer) {
      # locations without data, among those that fall within the raster (a
      # location outside the raster has no cell, and terra::adjacent() would
      # treat its NA cell as cell 0, whose neighbour is cell 1)
      loc_id_to_move <- which(
        !stats::complete.cases(locations_data[, bio_variables]) &
          !is.na(location_cells)
      )
      # only do something if we have some locations for which we have no data
      if (length(loc_id_to_move) != 0) {
        # for each id, get the appropriate list of neighbours
        rast_id_to_move <- location_cells[loc_id_to_move]
        neighbours_mat <- terra::adjacent(
          climate_brick[[1]],
          rast_id_to_move,
          directions = directions,
          pairs = FALSE,
          include = buffer
        )
        n_move <- nrow(neighbours_mat)
        n_nb <- ncol(neighbours_mat)
        # flatten neighbours in row-major order (n_nb consecutive entries per
        # focal location)
        neighbour_ids <- as.vector(t(neighbours_mat))
        neighbour_layers <- rep(time_indeces[loc_id_to_move], each = n_nb)

        # for each variable, compute the mean (or mode for biome) across
        # neighbours using vectorized matrix ops instead of tapply()
        for (i_var in bio_variables) {
          # extract the climate for all neighbours, in the layer of the time
          # slice of their focal location
          neighbours_values <- extract_cell_layer(
            climate_brick[[i_var]],
            cells = neighbour_ids,
            layers = neighbour_layers,
            n_cores = n_cores
          )
          val_mat <- matrix(
            neighbours_values,
            nrow = n_move,
            ncol = n_nb,
            byrow = TRUE
          )
          if (i_var == "biome") {
            # fast path when all non-NA neighbours share the same biome
            first_val <- val_mat[, 1L]
            if (n_nb > 1L) {
              for (j in 2:n_nb) {
                fill <- is.na(first_val) & !is.na(val_mat[, j])
                if (any(fill)) {
                  first_val[fill] <- val_mat[fill, j]
                }
              }
            }
            all_same <- rep(TRUE, n_move)
            for (j in seq_len(n_nb)) {
              all_same <- all_same &
                (is.na(val_mat[, j]) | val_mat[, j] == first_val)
            }
            mixed <- which(!all_same)
            if (length(mixed) > 0L) {
              first_val[mixed] <- apply(
                val_mat[mixed, , drop = FALSE], 1L, mode
              )
            }
            locations_data[loc_id_to_move, i_var] <- first_val
          } else {
            neighbours_mean <- rowMeans(val_mat, na.rm = TRUE)
            neighbours_mean[is.nan(neighbours_mean)] <- NA_real_
            locations_data[loc_id_to_move, i_var] <- neighbours_mean
          }
        }
      }
    }

    # replace any NaN in numeric climate columns with NA
    for (i_var in bio_variables) {
      col_vals <- locations_data[[i_var]]
      if (is.numeric(col_vals) && any(is.nan(col_vals))) {
        col_vals[is.nan(col_vals)] <- NA
        locations_data[[i_var]] <- col_vals
      }
    }

    locations_data <- locations_data[order(orig_id), ]

    if (read_ce) {
      locations_data$time_ce <- locations_data$time_bp + 1950
      locations_data$time_ce_slice <- locations_data$time_bp_slice + 1950
      locations_data <- locations_data[
        ,
        !names(locations_data) %in%
          c("time_bp", "time_bp_slice")
      ]
    }

    # reintroduce the factor
    if ("biome" %in% bio_variables) {
      biome_levels <- levels(region_series$biome)[[1]]$category
      # get the levels from the numeric values
      biome_numeric <- match(
        locations_data$biome,
        levels(region_series$biome)[[1]]$id
      )
      locations_data$biome <- factor(biome_levels[biome_numeric],
        levels = biome_levels
      )
    }
    return(locations_data)
  }


#' Extract the values of pairs of cells and layers
#'
#' Internal function to extract, for each element of `cells`, the value of
#' that cell in the matching element of `layers`.
#'
#' Each cell is read once for all the layers it is needed in, and only the
#' layers that are needed are read. [terra::extract()] with `layer` instead
#' reads one row of values per location (with all the needed layers), so a
#' time series of `n` locations over `t` time steps reads `n * t * t` values
#' rather than `n * t`. Layers are processed in chunks of
#' `floor(max_values / n_cells)` layers (`n_cells` being the number of unique
#' cells), so that each chunk reads at most `max_values` values; when there are
#' more unique cells than `max_values`, each chunk is a single layer and reads
#' one value per cell.
#'
#' @param x a [`terra::SpatRaster`]
#' @param cells a vector of cell numbers (`NA` for locations outside `x`)
#' @param layers a vector of layer indices, of the same length as `cells`
#' @param max_values the number of values (unique cells by layers) read in a
#'   single chunk, unless one layer has more cells than that
#' @param n_cores positive integer giving the number of parallel workers when
#'   extracting from a multi-band VRT raster (default `1`, sequential)
#' @returns a numeric vector with the raw value (e.g. the id of a category for
#'   categorical rasters) of each cell in its layer, `NA` for missing cells
#' @keywords internal

extract_cell_layer <- function(x, cells, layers, max_values = 2^24,
                               n_cores = 1L) {
  values <- rep(NA_real_, length(cells))
  # cells outside the raster have no values
  valid <- which(!is.na(cells))
  if (length(valid) == 0L) {
    return(values)
  }
  # the layers that we need, in increasing order
  needed_layers <- sort(unique(layers[valid]))

  # parallel path for multi-band VRT rasters backed by remote /vsicurl/ files
  x_source <- terra::sources(x)
  if (n_cores > 1L && length(needed_layers) > 1L &&
        !terra::inMemory(x) && length(x_source) == 1L &&
        is_vrt_file(x_source)) {
    vrt_meta <- tryCatch(vrt_get_meta(x_source), error = function(e) NULL)
    orig_bands <- if (!is.null(vrt_meta)) {
      match(time_bp(x), vrt_meta$time_bp)
    } else {
      NA_integer_
    }
    geom_ok <- !any(is.na(orig_bands)) && isTRUE(
      terra::compareGeom(
        x[[1L]], terra::rast(x_source)[[1L]],
        stopOnError = FALSE
      )
    )
    if (geom_ok) {
      n_workers <- min(as.integer(n_cores), length(needed_layers))
      chunk_groups <- cut(seq_along(needed_layers), n_workers, labels = FALSE)
      layer_chunks <- split(needed_layers, chunk_groups)
      vsi_opts <- vsi_gdal_opts()

      # build plain-data job list so Windows PSOCK workers need no terra ptrs
      jobs <- lapply(layer_chunks, function(chunk) {
        in_chunk <- valid[layers[valid] %in% chunk]
        list(
          chunk = chunk,
          orig_chunk = orig_bands[chunk],
          in_chunk = in_chunk,
          chunk_cells = unique(cells[in_chunk])
        )
      })

      worker_fn <- function(job) {
        for (k in names(vsi_opts)) {
          terra::setGDALconfig(k, vsi_opts[[k]])
        }
        r_sub <- terra::rast(x_source)[[job$orig_chunk]]
        as.matrix(terra::extract(r_sub, job$chunk_cells, raw = TRUE))
      }

      mats <- parallel_lapply(jobs, worker_fn, n_cores = n_workers)
      for (i in seq_along(jobs)) {
        job <- jobs[[i]]
        values[job$in_chunk] <- mats[[i]][cbind(
          match(cells[job$in_chunk], job$chunk_cells),
          match(layers[job$in_chunk], job$chunk)
        )]
      }
      return(values)
    }
  }

  # split the layers into chunks, so that the matrix of unique cells by
  # layers extracted for each chunk has at most max_values values
  n_cells <- length(unique(cells[valid]))
  chunk_size <- max(1L, floor(max_values / n_cells))
  layer_chunks <- split(
    needed_layers,
    ceiling(seq_along(needed_layers) / chunk_size)
  )
  for (chunk in layer_chunks) {
    # locations whose layer is in this chunk
    in_chunk <- valid[layers[valid] %in% chunk]
    chunk_cells <- unique(cells[in_chunk])
    # read each cell once, for the layers of this chunk only
    chunk_values <- as.matrix(
      terra::extract(x[[chunk]], chunk_cells, raw = TRUE)
    )
    # pick the value of each location from its cell (row) and layer (column)
    values[in_chunk] <- chunk_values[cbind(
      match(cells[in_chunk], chunk_cells),
      match(layers[in_chunk], chunk)
    )]
  }
  values
}


#' Project longitude and latitude coordinates to the CRS of a raster
#'
#' Internal function to give coordinates in the coordinate reference system
#' (CRS) of a raster, as [terra::extract()] does for a data.frame of
#' coordinates.
#'
#' @details The coordinates are taken as longitude and latitude when
#' [terra::vect()] guesses so from their names and values: the name of the
#' first column contains "lon" and that of the second "lat" (e.g. `longitude`
#' and `latitude`), and the values of the locations with complete coordinates
#' are within the ranges of longitude and latitude. They are then projected
#' (with a warning) to the CRS of `x`, if `x` has a CRS that is not
#' longitude/latitude. Other coordinates, and all coordinates for a raster
#' without a CRS or in longitude/latitude, are returned unchanged.
#'
#' @param xy a numeric matrix of coordinates, with two named columns (x and y)
#' @param x a [`terra::SpatRaster`]
#' @returns `xy`, projected to the CRS of `x` if needed (`NA` coordinates stay
#'   `NA`)
#' @keywords internal

project_lonlat_coords <- function(xy, x) {
  # nothing to do for a raster without a CRS, or in longitude/latitude
  if (terra::crs(x) == "" || isTRUE(terra::is.lonlat(x, warn = FALSE))) {
    return(xy)
  }
  # only complete coordinates can be projected (the others stay NA)
  complete_xy <- stats::complete.cases(xy)
  if (!any(complete_xy)) {
    return(xy)
  }
  # guess whether the coordinates are longitude/latitude from their names and
  # values, with the rules of terra::vect() that terra::extract() uses: the
  # guessed CRS is either longitude/latitude or none. Unlike terra::extract(),
  # only the complete coordinates are checked: the values of locations with an
  # NA coordinate (which can not be projected, and stay NA) do not count
  xy_crs <- terra::crs(terra::vect(
    as.data.frame(xy[complete_xy, , drop = FALSE]),
    geom = colnames(xy),
    quiet = TRUE
  ))
  if (xy_crs == "") {
    return(xy)
  }
  warning(
    "transforming longitude/latitude coordinates to the CRS of the ",
    "raster"
  )
  # project the complete coordinates to the CRS of the raster
  xy[complete_xy, ] <- terra::project(
    xy[complete_xy, , drop = FALSE],
    from = xy_crs,
    to = terra::crs(x)
  )
  xy
}


#' Mode
#'
#' Find the mode of vector x. If multiple values tie for the highest frequency,
#' one of the tied values is chosen at random.
#'
#' @param x a vector
#' @returns the mode (or `NA` if all elements are `NA`)
#'
#' @keywords internal

mode <- function(x) {
  x <- x[!is.na(x)]
  if (length(x) == 0L) {
    return(NA)
  }
  ux <- unique(x)
  counts <- tabulate(match(x, ux))
  modes <- ux[counts == max(counts)]
  if (length(modes) > 1L) {
    sample(modes, 1L)
  } else {
    modes
  }
}
