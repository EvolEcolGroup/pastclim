#' Compute bioclimatic variables
#'
#' Function to compute "bioclimatic" variables from monthly average temperature
#' and precipitation data. For modern data, this variables are generally
#' computed using min and maximum temperature, but for many palaeoclimatic
#' reconstructions only average temperature is available. Most variables, with
#' the exception of BIO02 and BIO03, can be rephrased meaningfully in terms of
#' mean temperature. This function is a modified version of
#' \code{predicts::bcvars}.
#'
#' The variables are:
#' * BIO01 = Annual Mean Temperature
#' * BIO04 = Temperature Seasonality (standard deviation x 100)
#' * BIO05 = Max Temperature of Warmest Month
#' * BIO06 = Min Temperature of Coldest Month
#' * BIO07 = Temperature Annual Range (P5-P6)
#' * BIO08 = Mean Temperature of Wettest Quarter
#' * BIO09 = Mean Temperature of Driest Quarter
#' * BIO10 = Mean Temperature of Warmest Quarter
#' * BIO11 = Mean Temperature of Coldest Quarter
#' * BIO12 = Annual Precipitation
#' * BIO13 = Precipitation of Wettest Month
#' * BIO14 = Precipitation of Driest Month
#' * BIO15 = Precipitation Seasonality (Coefficient of Variation)
#' * BIO16 = Precipitation of Wettest Quarter
#' * BIO17 = Precipitation of Driest Quarter
#' * BIO18 = Precipitation of Warmest Quarter
#' * BIO19 = Precipitation of Coldest Quarter
#'
#' These summary Bioclimatic variables are after:
#'
#' Nix, 1986. A biogeographic analysis of Australian elapid snakes. In: R.
#' Longmore (ed.). Atlas of elapid snakes of Australia. Australian Flora and
#' Fauna Series 7. Australian Government Publishing Service, Canberra.
#'
#' and expanded following the ANUCLIM manual
#'
#'
#' @param tavg monthly average temperatures
#' @param prec monthly precipitation
#' @param ... additional variables for specific methods
#' @returns the bioclim variables
#' @docType methods
#' @rdname bioclim_vars-methods
#' @importFrom methods setGeneric
#' @examples
#' # monthly precipitation (mm) and mean temperature (degrees Celsius)
#' prec <- c(66, 51, 53, 53, 33, 34, 71, 58, 54, 104, 81, 83)
#' tavg <- c(-0.2, 1.7, 2.9, 7.3, 12.6, 17.2, 20.5, 22.8, 17.4, 13.2, 8.8, 3.5)
#' bioclim_vars(prec, tavg)
#' @export

methods::setGeneric("bioclim_vars", function(prec, tavg, ...) {
  methods::standardGeneric("bioclim_vars")
})

#' @rdname bioclim_vars-methods
#' @export
methods::setMethod(
  "bioclim_vars", signature(prec = "numeric", tavg = "numeric"),
  function(prec, tavg) {
    bioclim_vars(t(as.matrix(prec)), t(as.matrix(tavg)))
  }
)

#' @param filename filename to save the raster (optional).
#' @rdname bioclim_vars-methods
#' @export
methods::setMethod(
  "bioclim_vars", signature(prec = "SpatRaster", tavg = "SpatRaster"),
  function(prec, tavg, filename = "", ...) {
    if (nlyr(prec) != 12) stop("nlyr(prec) is not 12")
    if (nlyr(tavg) != 12) stop("nlyr(tavg) is not 12")


    x <- c(prec, tavg)
    readStart(x)
    on.exit(readStop(x))
    nc <- ncol(x)
    out <- rast(prec, nlyr = 17)
    names(out) <- c(
      "bio01", paste0("bio0", 4:9),
      paste0("bio", 10:19)
    )
    b <- writeStart(out, filename, ...)
    for (i in 1:b$n) {
      d <- readValues(x, b$row[i], b$nrows[i], 1, nc, TRUE, FALSE)
      p <- bioclim_vars(d[, 1:12], d[, 13:24])
      writeValues(out, p, b$row[i], b$nrows[i])
    }
    writeStop(out)
    return(out)
  }
)


#' @param filename filename to save the raster (optional).
#' @rdname bioclim_vars-methods
#' @export
methods::setMethod(
  "bioclim_vars", signature(
    prec = "SpatRasterDataset",
    tavg = "SpatRasterDataset"
  ),
  function(prec, tavg, filename = "", ...) {
    if (!all(is_region_series(prec), is_region_series(tavg))) {
      stop("prec and tavg should be generated with region_series")
    }
    if (!all(
      (nlyr(prec)[1] == nlyr(tavg)[1]),
      (time_bp(prec[[1]]) == time_bp(tavg[[1]]))
    )) {
      stop("prec and tavg should have the same time steps")
    }
    time_slices <- time_bp(prec[[1]])
    # loop over the time slices and collect into a pre-allocated list
    n_slices <- length(time_slices)
    slices_list <- vector("list", n_slices)
    for (i in seq_len(n_slices)) {
      prec_slice <- slice_region_series(prec, time_bp = time_slices[i])
      tavg_slice <- slice_region_series(tavg, time_bp = time_slices[i])
      biovars_slice <- bioclim_vars(prec_slice, tavg_slice)
      # set times in years BP
      time_bp(biovars_slice) <- rep(time_slices[i], terra::nlyr(biovars_slice))
      slices_list[[i]] <- biovars_slice
    }
    biovars_list <- lapply(seq_len(17L), function(v) {
      terra::rast(lapply(slices_list, function(s) s[[v]]))
    })
    # return the variables as a SpatRasterDataset
    bioclim_sds <- terra::sds(biovars_list)
    names(bioclim_sds) <- c(
      "bio01", paste0("bio0", 4:9),
      paste0("bio", 10:19)
    )
    varnames(bioclim_sds) <- c(
      "bio01", paste0("bio0", 4:9),
      paste0("bio", 10:19)
    )
    return(bioclim_sds)
  }
)


#' @rdname bioclim_vars-methods
#' @export
methods::setMethod(
  "bioclim_vars", signature(prec = "matrix", tavg = "matrix"),
  function(prec, tavg) {
    if (nrow(prec) != nrow(tavg)) {
      stop("prec and tavg should have same length")
    }

    if (ncol(prec) != ncol(tavg)) {
      stop("prec and tavg should have same number of variables (columns)")
    }

    # can't have missing values in a row
    nas <- rowSums(is.na(prec)) > 0L | rowSums(is.na(tavg)) > 0L
    p <- matrix(NA_real_, nrow = nrow(prec), ncol = 17L)
    colnames(p) <- c(
      "bio01", paste0("bio0", 4:9),
      paste0("bio", 10:19)
    )
    if (all(nas)) {
      return(p)
    }

    # compute only on complete rows (skips ocean/masked NA cells)
    ok <- which(!nas)
    prec_ok <- prec[ok, , drop = FALSE]
    tavg_ok <- tavg[ok, , drop = FALSE]
    nc <- ncol(prec_ok)
    n_ok <- length(ok)

    # fast column-wise row min/max (12 C calls instead of n_ok R calls)
    row_pmax <- function(m) {
      res <- m[, 1L]
      if (ncol(m) > 1L) {
        for (j in 2:ncol(m)) {
          res <- pmax(res, m[, j])
        }
      }
      res
    }
    row_pmin <- function(m) {
      res <- m[, 1L]
      if (ncol(m) > 1L) {
        for (j in 2:ncol(m)) {
          res <- pmin(res, m[, j])
        }
      }
      res
    }

    # P1. Annual Mean Temperature
    t_mean <- rowMeans(tavg_ok)
    p[ok, "bio01"] <- t_mean
    # P4. Temperature Seasonality (standard deviation x 100)
    if (nc > 1L) {
      p[ok, "bio04"] <- 100 * sqrt(rowSums((tavg_ok - t_mean)^2) / (nc - 1L))
    }
    # P5. Max Temperature of Warmest Period
    t_max <- row_pmax(tavg_ok)
    p[ok, "bio05"] <- t_max
    # P6. Min Temperature of Coldest Period
    t_min <- row_pmin(tavg_ok)
    p[ok, "bio06"] <- t_min
    # P7. Temperature Annual Range (P5-P6)
    p[ok, "bio07"] <- t_max - t_min
    # P12. Annual Precipitation
    p[ok, "bio12"] <- rowSums(prec_ok)
    # P13. Precipitation of Wettest Period
    p[ok, "bio13"] <- row_pmax(prec_ok)
    # P14. Precipitation of Driest Period
    p[ok, "bio14"] <- row_pmin(prec_ok)
    # P15. Precipitation Seasonality (Coefficient of Variation)
    # the "1 +" is to avoid strange CVs for areas where mean rainfall is < 1
    prec1 <- prec_ok + 1
    m_p1 <- rowMeans(prec1)
    if (nc > 1L) {
      s_p1 <- sqrt(rowSums((prec1 - m_p1)^2) / (nc - 1L))
      cv_p1 <- 100 * s_p1 / m_p1
      cv_p1[m_p1 == 0] <- 0
    } else {
      cv_p1 <- rep(NA_real_, n_ok)
      cv_p1[m_p1 == 0] <- 0
    }
    p[ok, "bio15"] <- cv_p1

    # precip and temp by quarter (rolling 3-period wrap-around window)
    idx_ext <- c(seq_len(nc), seq_len(min(3L, nc)))
    wet <- matrix(0, nrow = n_ok, ncol = nc)
    tmp <- matrix(0, nrow = n_ok, ncol = nc)
    for (j in seq_len(nc)) {
      c1 <- idx_ext[j]
      c2 <- idx_ext[j + 1L]
      c3 <- idx_ext[j + 2L]
      wet[, j] <- prec_ok[, c1] + prec_ok[, c2] + prec_ok[, c3]
      tmp[, j] <- (tavg_ok[, c1] + tavg_ok[, c2] + tavg_ok[, c3]) / 3
    }
    # P16. Precipitation of Wettest Quarter
    p[ok, "bio16"] <- row_pmax(wet)
    # P17. Precipitation of Driest Quarter
    p[ok, "bio17"] <- row_pmin(wet)

    row_seq <- seq_len(n_ok)
    # P8. Mean Temperature of Wettest Quarter
    wet_max_col <- max.col(wet, ties.method = "first")
    p[ok, "bio08"] <- tmp[cbind(row_seq, wet_max_col)]
    # P9. Mean Temperature of Driest Quarter
    wet_min_col <- max.col(-wet, ties.method = "first")
    p[ok, "bio09"] <- tmp[cbind(row_seq, wet_min_col)]

    # P10. Mean Temperature of Warmest Quarter
    p[ok, "bio10"] <- row_pmax(tmp)
    # P11. Mean Temperature of Coldest Quarter
    p[ok, "bio11"] <- row_pmin(tmp)

    # P18. Precipitation of Warmest Quarter
    tmp_max_col <- max.col(tmp, ties.method = "first")
    p[ok, "bio18"] <- wet[cbind(row_seq, tmp_max_col)]
    # P19. Precipitation of Coldest Quarter
    tmp_min_col <- max.col(-tmp, ties.method = "first")
    p[ok, "bio19"] <- wet[cbind(row_seq, tmp_min_col)]

    return(p)
  }
)

#' Coefficient of variation (expressed as percentage)
#'
#' R function to compute the coefficient of variation
#' (expressed as a percentage). If there is only a single value, stats::sd = NA.
#' However, one could argue that cv =0; and NA may break the code that
#' receives it. The function returns 0 if the mean is close to zero.
#'
#' @param x a vector of values
#' @returns the cv
#' @keywords internal

.cv <- function(x) {
  m <- mean(x)
  if (is.na(m)) {
    return(NA)
  }
  if (m == 0) {
    return(0)
  } else {
    return(100 * stats::sd(x) / m)
  }
}
