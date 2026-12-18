#' Extract a time series of climate variables for a region
#'
#' This function extracts a time series of one or more climate variables for
#' a given
#' dataset covering a region (or the whole world). The function returns a
#' [`terra::SpatRasterDataset`] object, with
#' each variable as a sub-dataset.
#'
#' @param time_bp time slices in years before present (negative values represent
#' time before present, positive values time in the future). This parameter can
#' be a vector of times (the slices need
#' to exist in the dataset), a list with a min and max element setting the
#' range of values, or left to NULL to retrieve all time steps.
#' To check which slices are available, you can use
#' [get_time_bp_steps()].
#' @param time_ce time slices in years CE (see `time_bp` for options).
#' For available time slices in years CE, use [get_time_ce_steps()].
#' Only one of `time_bp` or `time_ce` should be used.
#' @param bio_variables vector of names of variables to be extracted
#' @param dataset string defining the dataset to use. If set to "custom",
#' then a single nc file is used from "path_to_nc"
#' @param path_to_nc the path to the custom nc file containing the palaeoclimate
#' reconstructions. All the variables of interest need to be included in
#' this file.
#' @param ext an extent, coded as numeric vector (length=4;
#' order= xmin, xmax, ymin, ymax) or a [terra::SpatExtent] object. If NULL,
#' the full extent of the reconstruction is given.
#' @param crop a polygon used to crop the reconstructions (e.g. the outline
#' of a continental mass). An [`sf::sf`], [`sf::sfc`], [`sf::sfg`][sf::st], or
#' [terra::SpatVector] object is used to define the polygon.
#' @param n_cores positive integer giving the number of parallel worker
#' processes used when cropping multi-band virtual (`.vrt`) datasets such as
#' CHELSA `*_vsi` (default `1`, sequential). Ignored for non-VRT datasets or
#' when neither `ext` nor `crop` is provided.
#' @returns a
#' [`terra::SpatRasterDataset`] object, with
#' each variable as a sub-dataset.
#'
#' @import terra
#' @examples
#' \dontshow{
#' old_path <- getOption("pastclim.data_path")
#' set_data_path(on_CRAN = TRUE)
#' }
#' europe_series <- region_series(
#'   time_bp = c(-20000, -10000, 0),
#'   bio_variables = c("bio01", "bio12"),
#'   dataset = "Example",
#'   ext = region_extent$Europe
#' )
#' europe_series
#' # crop to a polygon rather than to an extent
#' region_series(
#'   time_bp = c(-10000, 0),
#'   bio_variables = "bio01",
#'   dataset = "Example",
#'   crop = region_outline$Africa
#' )
#' \dontshow{
#' options(pastclim.data_path = old_path)
#' }
#' @export

region_series <-
  function(time_bp = NULL,
           time_ce = NULL,
           bio_variables,
           dataset,
           path_to_nc = NULL,
           ext = NULL,
           crop = NULL,
           n_cores = 1L) {
    n_cores <- validate_n_cores(n_cores)
    time_bp <- check_time_vars(time_bp = time_bp, time_ce = time_ce)

    check_dataset_path(dataset = dataset, path_to_nc = path_to_nc)
    if (dataset == "Barreto2023") {
      message("This is a large dataset, it might take a while...")
    }

    if (!is.null(ext)) {
      if (!any(
        inherits(ext, "SpatExtent"),
        all(is.numeric(ext), length(ext) == 4)
      )) {
        stop(
          "ext should be a numeric vector of length 4 or a ",
          "terra::SpatExtent object created terra::ext"
        )
      }
      if (is.numeric(ext)) {
        ext <- terra::ext(ext)
      }
    }
    if (!is.null(crop)) {
      if (!any(
        inherits(crop, "SpatVector"),
        inherits(crop, "sf"),
        inherits(crop, "sfc"),
        inherits(crop, "sfg")
      )) {
        stop(
          "crop should be a terra::SpatVector or an sf::sf, sf::sfc, ",
          "or sf::sfg object"
        )
      }
      if (!inherits(crop, "SpatVector")) {
        crop <- terra::vect(crop)
      }
    }

    # check whether the variables exist for this dataset
    if (dataset != "custom") { # if we are using standard datasets
      check_var_downloaded(bio_variables, dataset)
    } else { # else check that the variables exist in the custom nc
      check_var_in_nc(bio_variables, path_to_nc)
    }

    # Fast path for custom datasets: open only the requested variables of the
    # .nc file (as pastclim_rast() does). terra::sds() on the whole file would
    # open every variable, and terra converts the dates of every time step of
    # each variable it opens: for a file with 24 variables of 3001 time steps
    # over 3 million years, opening all of them took 277 s with terra 1.9-50
    # (4 s with terra 1.9-65), and opening one 23 s (0.24 s)
    if (dataset == "custom") {
      time_index <- NULL
      climate_spatrasters <- list()
      for (this_var in bio_variables) {
        var_brick <- terra::rast(path_to_nc, subds = this_var)

        # compute time indices once, from the first requested variable
        if (!is.null(time_bp) && is.null(time_index)) {
          time_index <- time_bp_to_i_series(
            time_bp = time_bp,
            time_steps = time_bp(var_brick)
          )
        }

        # subset to requested time steps
        if (!is.null(time_index)) {
          var_brick <- terra::subset(var_brick, subset = time_index)
        }

        # harmonise varnames and layer names with pastclim_rast()
        terra::varnames(var_brick) <- this_var
        names(var_brick) <- paste(this_var, time_bp(var_brick), sep = "_")

        # subset extent
        if (!is.null(ext)) {
          var_brick <- terra::crop(var_brick, ext)
        }
        # crop and mask in a single pass
        if (!is.null(crop)) {
          terra::crs(crop) <- terra::crs(var_brick)
          var_brick <- terra::crop(var_brick, crop, mask = TRUE)
        }

        # turn biome into a categorical factor
        if (this_var == "biome") {
          var_brick <- terra::as.factor(var_brick)
        }

        climate_spatrasters[[this_var]] <- var_brick
      }

      return(terra::sds(climate_spatrasters))
    }

    time_index <- NULL
    climate_spatrasters <- list()

    for (this_var in bio_variables) {
      # get name of file that contains this variable
      var_meta <- get_var_meta(this_var, dataset)
      this_file <- file.path(get_data_path(), var_meta$file_name)
      this_var_orig <- get_varname(variable = this_var, dataset = dataset)
      this_var_longname <- var_meta$long_name
      this_var_units <- var_meta$units
      use_vsi_opts <- is_vrt_file(this_file)

      # retrieve time axis for virtual file
      var_brick <- if (use_vsi_opts) {
        with_vsi_gdal_opts(pastclim_rast(
          x = this_file, bio_var_orig = this_var_orig,
          bio_var_pastclim = this_var, var_longname = this_var_longname,
          var_units = this_var_units
        ))
      } else {
        pastclim_rast(
          x = this_file, bio_var_orig = this_var_orig,
          bio_var_pastclim = this_var, var_longname = this_var_longname,
          var_units = this_var_units
        )
      }

      # figure out the time indices the first time we run this
      if (is.null(time_index) && !is.null(time_bp)) {
        # get times from the var_brick
        times <- time_bp(var_brick)
        # convert it to indices
        time_index <- time_bp_to_i_series(
          time_bp = time_bp,
          time_steps = times
        )
      }

      # determine requested band indices for parallel VRT cropping
      target_idx <- if (!is.null(time_bp)) {
        time_index
      } else {
        seq_len(terra::nlyr(var_brick))
      }

      if (use_vsi_opts && n_cores > 1L && length(target_idx) > 1L &&
            (!is.null(ext) || !is.null(crop))) {
        # crop band chunks concurrently over multiple HTTP/1.1 connections
        # (explaining the error if the remote files cannot be reached)
        var_brick <- with_vrt_check(
          crop_vrt_parallel(
            vrt_file = this_file,
            band_indices = target_idx,
            var_times = time_bp(var_brick)[target_idx],
            var_names = names(var_brick)[target_idx],
            bio_var_pastclim = this_var,
            var_longname = this_var_longname,
            var_units = this_var_units,
            ext = ext,
            crop = crop,
            n_cores = n_cores
          ),
          vrt_file = this_file
        )
      } else {
        read_and_crop <- function() {
          # subset to time steps
          if (!is.null(time_bp)) {
            var_brick <- terra::subset(var_brick, subset = time_index)
          }

          # subset extent
          if (!is.null(ext)) {
            var_brick <- terra::crop(var_brick, ext)
          }
          # crop and mask in a single pass
          if (!is.null(crop)) {
            terra::crs(crop) <- terra::crs(var_brick)
            var_brick <- terra::crop(var_brick, crop, mask = TRUE)
          }
          var_brick
        }
        var_brick <- if (use_vsi_opts) {
          # explain the error if the remote files cannot be reached
          with_vrt_check(
            with_vsi_gdal_opts(read_and_crop()),
            vrt_file = this_file
          )
        } else {
          read_and_crop()
        }
      }

      # special treatment for biome variables
      if (this_var == "biome") {
        # we pass a list so that each level is turned into a categorical
        # variable
        levels(var_brick) <-
          rep(
            list(get_biome_classes(dataset = dataset)),
            terra::nlyr(var_brick)
          )
        terra::coltab(var_brick) <- rep(list(
          data.frame(
            values = get_biome_classes(dataset = dataset)$id,
            cols = pastclim::biome4_classes$colour[match(
              get_biome_classes(dataset = dataset)$id,
              pastclim::biome4_classes$id
            )]
          )
        ), terra::nlyr(var_brick))
      }

      climate_spatrasters[[this_var]] <- var_brick
    }
    climate_sds <- terra::sds(climate_spatrasters)
    return(climate_sds)
  }


#' Crop bands of a multi-band VRT concurrently across worker processes
#'
#' @noRd
crop_vrt_parallel <- function(
  vrt_file,
  band_indices,
  var_times,
  var_names,
  bio_var_pastclim,
  var_longname = NULL,
  var_units = NULL,
  ext = NULL,
  crop = NULL,
  n_cores = 1L
) {
  # evaluate the arguments now: PSOCK workers receive worker_fn with its
  # environment, and an argument not yet evaluated would carry the frame of
  # the caller there (or fail, if it names a variable of the global
  # environment, which is not sent)
  force(vrt_file)
  force(var_times)
  force(var_names)
  force(bio_var_pastclim)
  force(var_longname)
  force(var_units)
  n_workers <- min(as.integer(n_cores), length(band_indices))
  chunk_groups <- cut(seq_along(band_indices), n_workers, labels = FALSE)
  chunks <- split(band_indices, chunk_groups)

  # serialize terra objects to plain R/Packed forms for Windows PSOCK workers
  ext_vec <- if (!is.null(ext)) as.vector(ext) else NULL
  crop_packed <- if (!is.null(crop)) terra::wrap(crop) else NULL
  # and drop the terra objects themselves from this frame, which PSOCK
  # workers receive with worker_fn: each carries terra's Rcpp module, about
  # 41 MB when serialised (terra 1.9-60)
  rm(ext, crop)
  # terra's temporary folder in this process (R's tempdir() unless the user
  # set another with terraOptions(tempdir = ), e.g. because R's is too small)
  parent_tmpdir <- terra::terraOptions(print = FALSE)$tempdir
  # the GDAL options for the workers, keeping any set by the user
  vsi_opts <- vsi_worker_gdal_opts()

  # forked workers write their crops without GDAL's threads, which
  # parallel_lapply() turns off for them
  worker_fn <- function(chunk_idx) {
    for (k in names(vsi_opts)) {
      terra::setGDALconfig(k, vsi_opts[[k]])
    }
    r_chunk <- terra::rast(vrt_file)[[chunk_idx]]
    if (!is.null(ext_vec)) {
      r_chunk <- terra::crop(r_chunk, terra::ext(ext_vec))
    }
    if (!is.null(crop_packed)) {
      crop_v <- terra::unwrap(crop_packed)
      terra::crs(crop_v) <- terra::crs(r_chunk)
      r_chunk <- terra::crop(r_chunk, crop_v, mask = TRUE)
    }
    # a chunk too large for memory is written to terra's temporary folder.
    # Forked workers share the parent's terra options, so their files are
    # already in its folder; a PSOCK worker (Windows) writes in its own
    # folder, which is removed when the cluster stops, so its file is copied
    # to the parent's folder; the "spat_" prefix of terra's own temporary
    # files lets terra::tmpFiles() list and remove the copies
    if (!terra::inMemory(r_chunk)) {
      chunk_dir <- normalizePath(dirname(terra::sources(r_chunk)))
      if (!all(chunk_dir == normalizePath(parent_tmpdir))) {
        out_f <- tempfile(
          pattern = "spat_", tmpdir = parent_tmpdir, fileext = ".tif"
        )
        r_chunk <- terra::writeRaster(
          r_chunk, filename = out_f, overwrite = TRUE
        )
      }
    }
    terra::wrap(r_chunk)
  }

  wrapped_chunks <- parallel_lapply(chunks, worker_fn, n_cores = n_workers)
  chunk_rasts <- lapply(wrapped_chunks, terra::unwrap)
  var_brick <- terra::rast(chunk_rasts)

  # restore pastclim metadata lost across worker crop/wrap
  time_bp(var_brick) <- var_times
  names(var_brick) <- var_names
  terra::varnames(var_brick) <- bio_var_pastclim
  if (!is.null(var_longname)) {
    terra::longnames(var_brick) <- var_longname
  }
  if (!is.null(var_units)) {
    terra::units(var_brick) <- var_units
  }
  var_brick
}
