####################### ' Set vrt metadata ' ' This function sets the metadata
# information to a vrt file. It creates some dataset ' wide metadata, as well as
# band specific descriptions and times. ' @param vrt_path path to the XML file
# defining the vrt dataset ' @param description a string with the description of
# the variable in this dataset ' @param time_vector a vector of descriptions
# (same length as the number of bands) ' @param time_bp boolean defining whether
# time is in BP or (if FALSE) CE ' @returns TRUE if the file was updated
# correctly, FALSE if the update failed ' ' @keywords internal # Edit the vrt
# metadata
vrt_set_meta <- function(vrt_path, description, time_vector, time_bp = TRUE,
                         offset = NULL) {
  # read vrt file
  x <- xml2::read_xml(vrt_path)
  # TODO ideally we should check that we don't already have metadata to avoid
  # writing it twice check that we don't alreayd have metadata information
  # needed for pastclim
  has_time_node <-
    xml2::xml_find_first(x, "./Metadata/MDI[@key = 'pastclim_time_bp']")
  if (!inherits(has_time_node, "xml_missing")) {
    warning("metadata for pastclim is already present in ", vrt_path)
    return(FALSE)
  }
  # add metadata to indicate that we have a time axis
  xml2::xml_add_child(x, "Description", description, .where = 0)
  xml2::xml_add_child(x, "Metadata", .where = 1)
  metadata_node <- xml2::xml_find_first(x, xpath = "Metadata")
  xml2::xml_add_child(metadata_node, "MDI",
    key = "pastclim_time_bp",
    tolower(as.character(time_bp))
  )
  # add band description and times
  band_nodes <- xml2::xml_find_all(x, xpath = "VRTRasterBand")
  if (length(band_nodes) != length(time_vector)) {
    warning(
      "the vrt ", vrt_path,
      " has a different number of bands from the ",
      "length of the time vector"
    )
    return(FALSE)
  }
  for (i_node in seq_along(band_nodes)) {
    # add a unique description label for this band (variable_time combination)
    xml2::xml_add_child(band_nodes[i_node], "Description",
      paste(description, time_vector[i_node], sep = "_"),
      .where = 0
    )
    # add time for this band
    xml2::xml_add_child(band_nodes[i_node], "Metadata", .where = 1)
    metadata_node <- xml2::xml_find_first(band_nodes[i_node],
      xpath = "Metadata"
    )
    xml2::xml_add_child(metadata_node, "MDI",
      key = "time",
      time_vector[i_node]
    )
    # apply an optional band offset (e.g. -273.15 to convert Kelvin COGs to C)
    if (!is.null(offset)) {
      off_node <- xml2::xml_find_first(band_nodes[[i_node]], xpath = "Offset")
      if (inherits(off_node, "xml_missing")) {
        xml2::xml_add_child(band_nodes[[i_node]], "Offset",
          as.character(offset)
        )
      } else if (isTRUE(as.numeric(xml2::xml_text(off_node)) == 0)) {
        xml2::xml_text(off_node) <- as.character(offset)
      }
    }
  }
  # overwrite vrt file with the new version
  xml2::write_xml(x, vrt_path)
  return(TRUE)
}

#' Build a multi-band VRT from a single-band template probe
#'
#' Probes only the first source file with GDAL `buildvrt` and clones its
#' `VRTRasterBand` XML node for the remaining sources. All sources must share
#' identical grid, SRS, data type, and block properties (as holds across time
#' slices of a single CHELSA variable). This avoids opening hundreds of remote
#' `/vsicurl/` headers sequentially over HTTP.
#'
#' When `overview_level` is provided (e.g. `0L` for 2x, `1L` for 4x, `2L` for
#' 8x, `3L` for 16x on Cloud-Optimized GeoTIFFs), the template probe is still
#' run on main IFD 0 so that dataset metadata (`SRS`, `NoDataValue`, `Offset`,
#' and `Scale`) are preserved, and the VRT XML is then rewritten to point each
#' source directly at that overview IFD via `<OpenOptions>`
#' (`OVERVIEW_LEVEL`). The size of the overview is read from the first
#' source, as tools round odd sizes differently (with GDAL 3.8, the COG
#' driver rounds down and `gdaladdo` rounds up).
#'
#' @param source_urls character vector of source file paths or `/vsicurl/` URLs
#' @param destination path to the output `.vrt` file
#' @param overview_level optional non-negative integer COG overview index
#'   (`0L` = 2x coarser, `1L` = 4x, `2L` = 8x, `3L` = 16x), or `NULL`
#'   (default) for native resolution
#' @returns `destination` invisibly
#'
#' @keywords internal
build_vrt_from_template <- function(source_urls, destination,
                                    overview_level = NULL) {
  if (!is.null(overview_level)) {
    if (!is.numeric(overview_level) || length(overview_level) != 1L ||
          !is.finite(overview_level) || overview_level < 0 ||
          overview_level != floor(overview_level)) {
      stop("overview_level must be NULL or a single non-negative integer")
    }
    overview_level <- as.integer(overview_level)
  }

  if (file.exists(destination)) {
    file.remove(destination)
  }
  # remove a partial VRT if the build stops before it is complete (e.g. when
  # the overview cannot be opened), as download_dataset() would later find
  # it and skip the download
  built <- FALSE
  on.exit(
    if (!built && file.exists(destination)) file.remove(destination),
    add = TRUE
  )
  # probe only the first file to get authoritative SRS/GeoTransform/etc
  probe_vrt <- function() {
    sf::gdal_utils(
      util = "buildvrt",
      source = source_urls[1L],
      destination = destination,
      options = c("-separate")
    )
  }
  if (grepl("^/vsicurl/", source_urls[1L])) {
    # suppress sidecar file probing on remote sources with the GDAL options
    # of with_vsi_gdal_opts(), which keeps any value set by the user and
    # restores the others afterwards (sf::gdal_utils(config_options = ) needs
    # sf >= 1.0-10, and unsets the options it is given after the call). The
    # options are set through terra, so they reach sf only where both use the
    # same GDAL library (as on Linux); elsewhere, probing this single file
    # only makes a few more requests
    with_vsi_gdal_opts(probe_vrt())
  } else {
    probe_vrt()
  }

  if (!is.null(overview_level) || length(source_urls) > 1L) {
    x <- xml2::read_xml(destination)

    if (!is.null(overview_level)) {
      rx <- as.integer(xml2::xml_attr(x, "rasterXSize"))
      ry <- as.integer(xml2::xml_attr(x, "rasterYSize"))
      # read the size of the overview from the first source: tools round odd
      # sizes differently (with GDAL 3.8, the COG driver rounds down and
      # gdaladdo rounds up), so it cannot be computed from the full size
      open_overview <- function() {
        terra::rast(
          source_urls[1L],
          opts = paste0("OVERVIEW_LEVEL=", overview_level)
        )
      }
      ov_rast <- tryCatch(
        if (grepl("^/vsicurl/", source_urls[1L])) {
          with_vsi_gdal_opts(open_overview())
        } else {
          open_overview()
        },
        error = function(e) {
          # keep terra's (GDAL's) message, which says why the open failed
          stop(
            "overview_level ", overview_level, " is not available in ",
            source_urls[1L], ":\n", conditionMessage(e), call. = FALSE
          )
        }
      )
      new_rx <- as.integer(terra::ncol(ov_rast))
      new_ry <- as.integer(terra::nrow(ov_rast))

      # update dataset dimensions and scale GeoTransform pixel sizes
      xml2::xml_set_attr(x, "rasterXSize", as.character(new_rx))
      xml2::xml_set_attr(x, "rasterYSize", as.character(new_ry))

      gt_node <- xml2::xml_find_first(x, "./GeoTransform")
      gt <- as.numeric(trimws(strsplit(xml2::xml_text(gt_node), ",")[[1L]]))
      gt[2L] <- gt[2L] * (rx / new_rx)
      gt[6L] <- gt[6L] * (ry / new_ry)
      xml2::xml_text(gt_node) <- paste(
        sprintf("%.16e", gt),
        collapse = ", "
      )

      # update source geometry and bind each band to the COG overview IFD
      template_band <- xml2::xml_find_first(x, "./VRTRasterBand")
      src_props <- xml2::xml_find_first(template_band, ".//SourceProperties")
      if (!inherits(src_props, "xml_missing")) {
        xml2::xml_set_attr(src_props, "RasterXSize", as.character(new_rx))
        xml2::xml_set_attr(src_props, "RasterYSize", as.character(new_ry))
      }
      for (rect_tag in c(".//SrcRect", ".//DstRect")) {
        rect_node <- xml2::xml_find_first(template_band, rect_tag)
        if (!inherits(rect_node, "xml_missing")) {
          xml2::xml_set_attr(rect_node, "xSize", as.character(new_rx))
          xml2::xml_set_attr(rect_node, "ySize", as.character(new_ry))
        }
      }
      src_file_node <- xml2::xml_find_first(template_band, ".//SourceFilename")
      oo_node <- xml2::xml_add_sibling(
        src_file_node, "OpenOptions",
        .where = "after"
      )
      xml2::xml_add_child(
        oo_node, "OOI",
        as.character(overview_level),
        key = "OVERVIEW_LEVEL"
      )
    }

    if (length(source_urls) > 1L) {
      template_band <- xml2::xml_find_first(x, "./VRTRasterBand")
      for (i in 2:length(source_urls)) {
        new_band <- xml2::xml_add_child(x, template_band)
        xml2::xml_set_attr(new_band, "band", as.character(i))
        src_node <- xml2::xml_find_first(new_band, ".//SourceFilename")
        xml2::xml_text(src_node) <- source_urls[i]
      }
    }
    xml2::write_xml(x, destination)
  }
  built <- TRUE
  invisible(destination)
}
