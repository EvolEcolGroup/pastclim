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
#' @examples
#' \dontshow{
#' old_path <- getOption("pastclim.data_path")
#' set_data_path(on_CRAN = TRUE)
#' }
#' locations <- data.frame(
#'   name = c("Iho Eleru", "La Riera", "Chaiyaphum"),
#'   longitude = c(5, -4, 101), latitude = c(7, 44, 16),
#'   time_bp = c(-11200, -18738, -10227)
#' )
#' world_series <- region_series(
#'   bio_variables = c("bio01", "bio12"),
#'   dataset = "Example"
#' )
#' location_slice_from_region_series(
#'   x = locations,
#'   region_series = world_series
#' )
#' \dontshow{
#' options(pastclim.data_path = old_path)
#' }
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

    # set GDAL VSI options once for the full extraction when reading a VRT
    # (all the variables share GDAL's in-memory VSI_CACHE)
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

    # the locations that fall within the raster (a location outside the
    # raster has no cell, and terra::adjacent() would treat its NA cell as
    # cell 0, whose neighbour is cell 1)
    in_raster <- which(!is.na(location_cells))
    # if we interpolate or use a buffer, we read the neighbours of every
    # location within the raster together with the locations themselves:
    # reading each layer once rather than twice (once for the locations,
    # then for the neighbours of those without data) is faster, as each read
    # of a compressed layer decompresses it, while the extra cells cost little
    neighbour_ids <- numeric(0)
    neighbour_layers <- integer(0)
    n_nb <- 0L
    if ((nn_interpol || buffer) && length(in_raster) > 0L) {
      # the neighbours of each location (and its own cell with a buffer)
      neighbours_mat <- terra::adjacent(
        climate_brick[[1]],
        location_cells[in_raster],
        directions = directions,
        pairs = FALSE,
        include = buffer
      )
      n_nb <- ncol(neighbours_mat)
      # flatten neighbours in row-major order (n_nb consecutive entries per
      # focal location), each in the layer of its focal location
      neighbour_ids <- as.vector(t(neighbours_mat))
      neighbour_layers <- rep(time_indeces[in_raster], each = n_nb)
    }
    # the cells to read: each location's own cell, unless we use a buffer,
    # then the neighbours
    if (!buffer) {
      n_own <- length(location_cells)
      read_cells <- c(location_cells, neighbour_ids)
      read_layers <- c(time_indeces, neighbour_layers)
    } else {
      n_own <- 0L
      read_cells <- neighbour_ids
      read_layers <- neighbour_layers
    }

    # for each bio_variable, extract the value of each cell in the layer of
    # its time slice
    neighbours_values <- list()
    for (var in bio_variables) {
      read_var <- function() {
        extract_cell_layer(
          climate_brick[[var]],
          cells = read_cells,
          layers = read_layers,
          n_cores = n_cores
        )
      }
      var_values <- if (is_vrt_raster(climate_brick[[var]])) {
        # explain the error if the remote files of the VRT cannot be reached
        with_vrt_check(
          read_var(),
          vrt_file = terra::sources(climate_brick[[var]])[1L]
        )
      } else {
        read_var()
      }
      if (!buffer) {
        # the values of the locations themselves
        locations_data[[var]] <- var_values[seq_len(n_own)]
      } else {
        # if we are using a buffer, set to NA as we will compute them later
        locations_data[[var]] <- NA
      }
      # the values of the neighbours, one row per location within the raster
      if (n_nb > 0L) {
        neighbours_values[[var]] <- matrix(
          var_values[n_own + seq_along(neighbour_ids)],
          ncol = n_nb,
          byrow = TRUE
        )
      }
    }

    # if we interpolate or use a buffer, we have to find the incomplete cases
    if (nn_interpol || buffer) {
      # locations without data, among those that fall within the raster
      loc_id_to_move <- which(
        !stats::complete.cases(locations_data[, bio_variables]) &
          !is.na(location_cells)
      )
      # only do something if we have some locations for which we have no data
      if (length(loc_id_to_move) != 0) {
        n_move <- length(loc_id_to_move)
        # the rows of these locations in the matrices of neighbour values
        neighbour_rows <- match(loc_id_to_move, in_raster)

        # for each variable, compute the mean (or mode for biome) across
        # neighbours using vectorized matrix ops instead of tapply()
        for (i_var in bio_variables) {
          # the climate of the neighbours, in the layer of the time slice of
          # their focal location
          val_mat <- neighbours_values[[i_var]][neighbour_rows, , drop = FALSE]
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
      # the categories of the first layer (all layers share them); levels()
      # of the whole series would build the table of every layer
      biome_cats <- levels(region_series$biome[[1]])[[1]]
      biome_levels <- biome_cats$category
      # get the levels from the numeric values
      biome_numeric <- match(
        locations_data$biome,
        biome_cats$id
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
#' rather than `n * t`.
#'
#' The needed layers are read in windows, one [terra::extract()] call per
#' window with needed layers, which reads every cell needed in the window in
#' all its needed layers. How the windows are made depends on how the file of
#' `x` stores its layers (see [netcdf_time_chunk()]):
#'
#' * NetCDF files whose chunks hold several time steps (e.g. 715 for
#'   `Barreto2023`): one window per chunk of the file, i.e. the layers of `x`
#'   whose bands fall in the same chunk. Each call decompresses every chunk
#'   that holds the cells it reads, so a chunk split across calls would be
#'   decompressed once per call.
#' * Sources that are not NetCDF files (e.g. the virtual `CHELSA` datasets,
#'   GeoTIFFs) and layers held in memory: all the needed layers in as few
#'   calls as `max_values` allows. With `n_cores` above 1, the needed layers
#'   of a single multi-band VRT on disk (e.g. the virtual `CHELSA` datasets)
#'   are instead split among up to `n_cores` parallel workers, if `x` reads
#'   the bands of the VRT as they are stored (the same geometry, and no
#'   missing-value flag, scale or offset set on `x` with [terra::NAflag()] or
#'   [terra::scoff()]). Each worker reopens the VRT and reads the bands that
#'   its layers of `x` come from, in as few calls as `max_values` allows.
#' * NetCDF files whose chunks hold a single time step (e.g. `Krapp2021`,
#'   `Beyer2020`), and NetCDF data whose chunks are not known (e.g. layers
#'   from several files): windows of consecutive layers of `x` (layers 1 to
#'   `w`, `w + 1` to `2 * w`, and so on), as follows.
#'
#' With a NetCDF file, GDAL reads a cell in all the
#' layers from the first to the last of the call, so a call costs as much as
#' reading the whole span of layers between them: the compressed blocks
#' (chunks) that hold the cells are decompressed in every layer of the span.
#' A window size is chosen by [layer_chunk_size()], which balances the cost of
#' each call (about `call_cost` values read), of the blocks decompressed in
#' each layer of each span (`decompress_cost` per value of a block, as given
#' by [terra::fileBlocksize()]), and of the values read (cells by layers of
#' each span). Few large windows mean few calls, but long spans when the
#' needed layers are far apart (e.g. a few locations with dates spread over
#' many time steps); many small windows mean many calls.
#'
#' These windows hold at most `max_span` layers: GDAL slows down by orders of
#' magnitude when a call reads cells spread across the whole width of
#' `Krapp2021` over more than about 350 layers (each block is then
#' decompressed again for every cell).
#'
#' @param x a [`terra::SpatRaster`]
#' @param cells a vector of cell numbers (`NA` for locations outside `x`)
#' @param layers a vector of layer indices, of the same length as `cells`
#'   (`NA` for none)
#' @param max_values the largest number of values (unique cells by needed
#'   layers) read in a single window (or a single call of a parallel worker),
#'   unless the window has a single layer
#' @param max_span the largest number of consecutive layers in a window of
#'   consecutive layers (not used for the other layouts)
#' @param call_cost the cost of one [terra::extract()] call, in values read
#'   (about 2^17 for the NetCDF files of `Krapp2021` and `Beyer2020`), used
#'   to size the windows of consecutive layers
#' @param decompress_cost the cost of decompressing one value of a block, in
#'   values read (about 1/4 for `Krapp2021`), used to size the windows of
#'   consecutive layers
#' @param n_cores positive integer giving the number of parallel workers when
#'   extracting from a multi-band VRT raster (default `1`, sequential)
#' @returns a numeric vector with the raw value (e.g. the id of a category for
#'   categorical rasters) of each cell in its layer, `NA` for missing cells
#'   or layers
#' @keywords internal

extract_cell_layer <- function(x, cells, layers, max_values = 2^24,
                               max_span = 128, call_cost = 2^17,
                               decompress_cost = 1 / 4,
                               n_cores = 1L) {
  values <- rep(NA_real_, length(cells))
  # cells outside the raster, or without a layer, have no values
  valid <- which(!is.na(cells) & !is.na(layers))
  if (length(valid) == 0L) {
    return(values)
  }
  # the layers that we need, in increasing order
  needed_layers <- sort(unique(layers[valid]))

  # parallel path for multi-band VRT rasters backed by remote /vsicurl/ files
  x_source <- terra::sources(x)
  # (inMemory() gives one value per source, so the number of sources is
  # checked first: rasters from several sources use the serial path)
  if (n_cores > 1L && length(needed_layers) > 1L &&
        length(x_source) == 1L && !terra::inMemory(x) &&
        is_vrt_file(x_source)) {
    # the VRT as stored on disk, as the workers open it
    r_src <- terra::rast(x_source)
    # the band of the VRT that each layer of x reads (x may be a subset of the
    # VRT, in any order, and its time steps may have been changed, so they
    # cannot be used to find the bands)
    orig_bands <- terra::sources(x, bands = TRUE)$bands
    # the workers reopen the VRT, so x must read its bands as they are stored:
    # the same geometry, and no missing-value flag, scale or offset set on x
    # alone (with terra::NAflag<- or terra::scoff<-), which the workers would
    # not apply; otherwise the serial path below is used
    reopen_ok <- length(orig_bands) == terra::nlyr(x) && !anyNA(orig_bands) &&
      isTRUE(terra::compareGeom(x[[1L]], r_src[[1L]], stopOnError = FALSE)) &&
      identical(terra::NAflag(x), terra::NAflag(r_src)) &&
      identical(
        terra::scoff(x),
        terra::scoff(r_src)[orig_bands, , drop = FALSE]
      )
    if (reopen_ok) {
      n_workers <- min(as.integer(n_cores), length(needed_layers))
      chunk_groups <- cut(seq_along(needed_layers), n_workers, labels = FALSE)
      layer_chunks <- split(needed_layers, chunk_groups)
      # the GDAL options for the workers, keeping any set by the user
      vsi_opts <- vsi_worker_gdal_opts()

      # the positions in values of the values that each worker reads
      in_chunks <- lapply(layer_chunks, function(chunk) {
        valid[layers[valid] %in% chunk]
      })
      # build a plain-data job for each worker (PSOCK workers on Windows get
      # no terra pointers): the source, the cells and the bands of the VRT of
      # the values that it reads, and how to read them
      jobs <- lapply(in_chunks, function(in_chunk) {
        list(
          source = x_source,
          cells = cells[in_chunk],
          bands = orig_bands[layers[in_chunk]],
          max_values = max_values,
          gdal_opts = vsi_opts
        )
      })
      # read_vrt_job() is defined in the package, not here, so that PSOCK
      # workers do not receive the whole frame of this function with it
      job_values <- parallel_lapply(jobs, read_vrt_job, n_cores = n_workers)
      for (i in seq_along(jobs)) {
        values[in_chunks[[i]]] <- job_values[[i]]
      }
      return(values)
    }
  }

  # how many time steps each chunk of the NetCDF file of x holds (1 if not
  # known, NA if x has no NetCDF source)
  time_chunk <- netcdf_time_chunk(x)
  if (is.na(time_chunk)) {
    # no NetCDF source (e.g. the virtual CHELSA datasets, GeoTIFFs, or layers
    # in memory): read the needed layers in as few calls as max_values allows,
    # as before the windows (which are tuned for NetCDF files) were introduced
    chunk_size <- max(1L, floor(max_values / length(unique(cells[valid]))))
    layer_chunks <- split(
      needed_layers,
      ceiling(seq_along(needed_layers) / chunk_size)
    )
  } else if (time_chunk > 1) {
    # NetCDF chunks of several time steps (e.g. 715 for Barreto2023): a call
    # decompresses every chunk of the cells it reads, so a chunk read by
    # several calls is decompressed several times. One window per chunk of
    # the file (the layers of x whose bands fall in it) decompresses each
    # chunk once per cell (3 to 5 times faster than windows of 128 layers on
    # Barreto2023, and faster than a single call over all layers)
    needed_bands <- terra::sources(x, bands = TRUE)$bands[needed_layers]
    layer_chunks <- split(needed_layers, (needed_bands - 1) %/% time_chunk)
    # split the windows that would read more than max_values values
    layer_chunks <- do.call(c, lapply(layer_chunks, function(chunk) {
      n_cells <- length(unique(cells[valid][layers[valid] %in% chunk]))
      chunk_size <- max(1L, floor(max_values / n_cells))
      split(chunk, ceiling(seq_along(chunk) / chunk_size))
    }))
  } else {
    # NetCDF chunks of a single time step (e.g. Krapp2021, Beyer2020), or not
    # known (e.g. layers from several files): windows of consecutive layers,
    # of a size chosen by their cost.
    # The largest block (chunk) of the files of x
    block_size <- terra::fileBlocksize(x)
    largest <- which.max(block_size[, 1] * block_size[, 2])
    block_rows <- block_size[largest, 1]
    block_cols <- block_size[largest, 2]
    block_cost <- block_rows * block_cols * decompress_cost
    one_block <- block_rows >= terra::nrow(x) && block_cols >= terra::ncol(x)
    if (block_cost > 0 && !one_block) {
      # the block that holds each cell (numbered from 0, by rows of blocks)
      blocks <- ((terra::rowFromCell(x, cells[valid]) - 1) %/% block_rows) *
        ceiling(terra::ncol(x) / block_cols) +
        (terra::colFromCell(x, cells[valid]) - 1) %/% block_cols
    } else {
      # a single block holds the whole layer (or there are no blocks)
      blocks <- rep(0, length(valid))
    }
    # choose how many consecutive layers of x each window holds
    window_size <- layer_chunk_size(
      cells = cells[valid],
      layers = layers[valid],
      blocks = blocks,
      max_values = max_values,
      max_span = max_span,
      call_cost = call_cost,
      block_cost = block_cost
    )
    layer_chunks <- split(needed_layers, (needed_layers - 1) %/% window_size)
  }
  for (chunk in layer_chunks) {
    # locations whose layer is in this window
    in_chunk <- valid[layers[valid] %in% chunk]
    chunk_cells <- unique(cells[in_chunk])
    # read each cell once, for the needed layers of this window only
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

#' Read the values of a parallel job from a VRT
#'
#' Internal function run by each parallel worker of [extract_cell_layer()]:
#' it opens the VRT, and reads the value of each cell in its band. The bands
#' are read in increasing order, in groups whose [terra::extract()] calls read
#' at most `max_values` values (unique cells by bands), unless a group has a
#' single band.
#'
#' @param job a list with `source` (the file of the VRT), `cells` and `bands`
#'   (the cell and the band of the VRT of each value to read, of the same
#'   length), `max_values` (the largest number of values read in one call)
#'   and `gdal_opts` (a named character vector of GDAL options to set before
#'   reading)
#' @returns a numeric vector with the raw value of each cell in its band
#' @keywords internal

read_vrt_job <- function(job) {
  for (k in names(job$gdal_opts)) {
    terra::setGDALconfig(k, job$gdal_opts[[k]])
  }
  r_vrt <- terra::rast(job$source)
  # the bands of this job, in increasing order, read in groups of bands
  # whose calls read at most max_values values (unique cells by bands)
  job_bands <- sort(unique(job$bands))
  group_size <- max(1L, floor(job$max_values / length(unique(job$cells))))
  band_groups <- split(
    job_bands,
    ceiling(seq_along(job_bands) / group_size)
  )
  # return only the requested values, not every cell in every band
  job_values <- rep(NA_real_, length(job$cells))
  for (group in band_groups) {
    # values whose band is in this group
    in_group <- which(job$bands %in% group)
    group_cells <- unique(job$cells[in_group])
    group_values <- as.matrix(
      terra::extract(r_vrt[[group]], group_cells, raw = TRUE)
    )
    # pick each value from its cell (row) and band (column)
    job_values[in_group] <- group_values[cbind(
      match(job$cells[in_group], group_cells),
      match(job$bands[in_group], group)
    )]
  }
  job_values
}

#' Number of time steps in each chunk of the NetCDF file of a raster
#'
#' Internal function to find how the NetCDF file of a raster stores its
#' layers (time steps). NetCDF-4 files are split into chunks, each compressed
#' on its own, that hold a block of cells over one or more consecutive time
#' steps: one in the files of `Krapp2021` or `Beyer2020`, 715 in those of
#' `Barreto2023`.
#'
#' @details The chunk sizes are read with [ncdf4::nc_open()]. The name of the
#' variable of `x` in the file is not known (pastclim renames the variables
#' of its rasters), so the time chunk is the one shared by all the chunked
#' variables of the file, which have three dimensions (x, y and time); 1 is
#' returned if they differ, if none is chunked, or if a variable has more
#' than three dimensions. Time is taken to be the first dimension of the
#' variables in the file (the third in the order of R and `ncdf4`), the one
#' that GDAL reads as bands. A wrong time chunk only changes how the layers
#' are grouped into calls, not the values read.
#'
#' NetCDF sources are recognised by their extension (`.nc`, `.nc4`, `.cdf` or
#' `.netcdf`, in any case) or by GDAL's `NETCDF:` prefix, which terra gives
#' to a variable of a file with several variables opened with
#' [terra::sds()] (as [region_series()] opens custom datasets). The chunks
#' are read only when `x` comes from a single local file. If `x` has other
#' sources too (e.g. layers from several files, or layers held in memory),
#' its chunks are not known, and 1 is returned, so that
#' [extract_cell_layer()] reads windows of consecutive layers: reading the
#' layers of a NetCDF file in a single call can be orders of magnitude
#' slower.
#'
#' @param x a [`terra::SpatRaster`]
#' @returns the number of consecutive time steps in each chunk of the NetCDF
#'   file of `x` (1 if it is not known), or `NA` if `x` has no NetCDF source
#'   (e.g. a virtual dataset, GeoTIFFs, or values held in memory)
#' @keywords internal

netcdf_time_chunk <- function(x) {
  nc_file <- unique(terra::sources(x))
  # a variable of a file opened with terra::sds() is given by GDAL's
  # subdataset name, NETCDF:"<file>":<variable> (or without the quotes)
  is_subdataset <- startsWith(nc_file, "NETCDF:")
  nc_file[is_subdataset] <- sub(
    "^NETCDF:(\"(.*)\"|(.*)):[^:]*$", "\\2\\3", nc_file[is_subdataset]
  )
  # the NetCDF sources, by their extension or by GDAL's prefix
  is_nc <- grepl("\\.(nc|nc4|cdf|netcdf)$", nc_file, ignore.case = TRUE) |
    is_subdataset
  if (!any(is_nc)) {
    # no NetCDF source (e.g. a virtual dataset, GeoTIFFs, or values in memory)
    return(NA_integer_)
  }
  if (length(nc_file) != 1L || !file.exists(nc_file)) {
    # several sources (e.g. several files, or files and memory), or a source
    # that is not a local file: the chunks are not known
    return(1L)
  }
  # read the metadata only (not the values of the dimensions)
  nc_in <- tryCatch(
    ncdf4::nc_open(nc_file, readunlim = FALSE, suppress_dimvals = TRUE),
    error = function(e) NULL
  )
  if (is.null(nc_in)) {
    return(1L)
  }
  on.exit(ncdf4::nc_close(nc_in))
  # variables with more than three dimensions are not single series of
  # layers: their chunks can not be matched to the layers
  n_dims <- vapply(nc_in$var, function(v) length(v$dim), integer(1))
  if (any(n_dims > 3L)) {
    return(1L)
  }
  # the time chunk (the last dimension in the order of ncdf4: x, y, time) of
  # each chunked variable with three dimensions (NA for the others); only
  # chunked variables (storage 2) have chunk sizes: ncdf4 (1.24) leaves them
  # unset for contiguous variables (storage 1)
  time_chunks <- vapply(nc_in$var, function(v) {
    is_chunked <- isTRUE(v$storage == 2) && !anyNA(v$chunksizes)
    if (length(v$dim) == 3L && is_chunked) {
      as.numeric(v$chunksizes[3])
    } else {
      NA_real_
    }
  }, numeric(1))
  time_chunks <- unique(time_chunks[!is.na(time_chunks)])
  if (length(time_chunks) != 1L) {
    return(1L)
  }
  as.integer(time_chunks)
}

#' Choose the number of layers in each window read by extract_cell_layer()
#'
#' Internal function: for each candidate window size (the powers of two, up
#' to `max_span`, or until a single window holds all the needed layers),
#' count the calls, the span of each window (from its first to its last
#' needed layer), the unique cells and blocks of each window, and return the
#' size with the lowest cost: `call_cost` per call, plus, for each window,
#' its span times the cost of its blocks (`block_cost` each) and of its
#' cells (one each). Only sizes whose windows read at most `max_values`
#' values (unique cells by needed layers) are allowed, except a size of 1.
#' Ties go to the smaller windows.
#'
#' @param cells a vector of cell numbers, without `NA`
#' @param layers the layer of each cell (in `x`), without `NA`
#' @param blocks the block (chunk) of the file that holds each cell
#' @param max_values the largest number of values read in one window
#' @param max_span the largest window size
#' @param call_cost the cost of one call, in values read
#' @param block_cost the cost of decompressing one block in one layer, in
#'   values read
#' @returns the number of consecutive layers of `x` in each window
#' @keywords internal

layer_chunk_size <- function(cells, layers, blocks, max_values, max_span,
                             call_cost, block_cost) {
  # keys that are unique for each pair of window and cell, and of window and
  # block (doubles are exact up to 2^53, far more than windows times cells)
  cell_base <- max(cells) + 1
  block_base <- max(blocks) + 1
  # windows of one layer, numbered from 0; doubling the window size halves
  # the window numbers, so the pairs of each size are found among the
  # (fewer) pairs of the previous size (integers, as integer division is
  # much faster than that of doubles)
  window <- as.integer(layers) - 1L
  # the unique pairs of window and cell
  first_in_window <- !duplicated(window * cell_base + cells)
  cell_window <- window[first_in_window]
  cells <- cells[first_in_window]
  # the unique pairs of window and block (with a single block, one per
  # window: skip counting them)
  single_block <- all(blocks == blocks[1])
  if (!single_block) {
    first_in_window <- !duplicated(window * block_base + blocks)
    block_window <- window[first_in_window]
    blocks <- blocks[first_in_window]
  }
  # the needed layers (numbered from 0), in increasing order, and their window
  needed <- sort(unique(window))
  needed_window <- needed
  best_size <- 1
  best_cost <- Inf
  window_size <- 1
  repeat {
    # the windows with needed layers, in increasing order
    used <- needed_window[!duplicated(needed_window)]
    # the span of each window, from its first to its last needed layer
    span <- needed[!duplicated(needed_window, fromLast = TRUE)] -
      needed[!duplicated(needed_window)] + 1
    # the unique cells, blocks and needed layers of each window
    n_bins <- max(used) + 1L
    window_cells <- tabulate(cell_window + 1L, nbins = n_bins)[used + 1L]
    window_blocks <- if (single_block) {
      1
    } else {
      tabulate(block_window + 1L, nbins = n_bins)[used + 1L]
    }
    window_layers <- tabulate(needed_window + 1L, nbins = n_bins)[used + 1L]
    # windows larger than max_values are not allowed (except single layers)
    if (window_size == 1 || max(window_cells * window_layers) <= max_values) {
      cost <- length(used) * call_cost +
        sum(span * (window_blocks * block_cost + window_cells))
      if (cost < best_cost) {
        best_size <- window_size
        best_cost <- cost
      }
    }
    # stop once a single window holds all the needed layers, or at max_span
    if (length(used) == 1L || window_size * 2 > max_span) {
      break
    }
    # double the window size
    window_size <- window_size * 2
    cell_window <- cell_window %/% 2L
    first_in_window <- !duplicated(cell_window * cell_base + cells)
    cell_window <- cell_window[first_in_window]
    cells <- cells[first_in_window]
    if (!single_block) {
      block_window <- block_window %/% 2L
      first_in_window <- !duplicated(block_window * block_base + blocks)
      block_window <- block_window[first_in_window]
      blocks <- blocks[first_in_window]
    }
    needed_window <- needed_window %/% 2L
  }
  best_size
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
