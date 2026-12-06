# Documentation for *CHELSA 2.1*

*CHELSA* version 2.1 is a database of high spatial resolution global
weather and climate data, covering both the present and future
projections.

## Details

IMPORTANT: If you use this dataset, make sure to cite the original
publication for the *CHELSA* dataset:

Karger, D.N., Conrad, O., Böhner, J., Kawohl, T., Kreft, H., Soria-Auza,
R.W., Zimmermann, N.E., Linder, P., Kessler, M. (2017) Climatologies at
high resolution for the Earth land surface areas. Scientific Data. 4
170122.
[doi:10.1038/sdata.2017.122](https://doi.org/10.1038/sdata.2017.122)

**Present-day reconstructions** are based on the mean for the period
1981-2010 and are available at the high resolution of 0.5 arc-minutes
(*CHELSA_2.1_0.5m*). In `pastclim`, the datasets are given a date of
1990 CE, as in earlier versions of the package (the mid-point of the
period is 1995). There are 19 “bioclimatic” variables, as well as
monthly estimates for mean temperature, and precipitation. The dataset
is very large, as it includes estimates for the oceans as well as the
land masses. An alternative to downloading the very large files is to
use virtual rasters, which allow the data to remain on the server, with
only the pixels required for a given operation being downloaded. Virtual
rasters can be used at the native resolution (*CHELSA_2.1_0.5m_vsi*) or
at coarser resolutions of 1, 2, 4, or 8 arc-minutes
(*CHELSA_2.1_1m_vsi*, *CHELSA_2.1_2m_vsi*, *CHELSA_2.1_4m_vsi*,
*CHELSA_2.1_8m_vsi*). The coarser virtual datasets read CHELSA's
built-in cubic-resampled Cloud-Optimized GeoTIFF overviews directly,
downloading substantially less data; for a local copy of a region, see
[`make_custom_nc()`](https://evolecolgroup.github.io/pastclim/dev/reference/make_custom_nc.md).

**Future projections** are based on the models in CMIP6, downscaled and
de-biased using the CHELSA algorithm 2.1. Monthly values of mean
temperature, and total precipitation, as well as 19 bioclimatic
variables were processed for 5 global climate models (GCMs), and for
three Shared Socio-economic Pathways (SSPs): 126, 370 and 585. Model,
SSP, and resolution can be chosen by changing the ending of the dataset
name *CHELSA_2.1_GCM_SSP_RESm* (or *CHELSA_2.1_GCM_SSP_RESm_vsi* for
virtual rasters).

Available values for GCM are: "GFDL-ESM4", "IPSL-CM6A-LR",
"MPI-ESM1-2-HR", "MRI-ESM2-0", and "UKESM1-0-LL". For SSP, use:
"ssp126", "ssp370", and "ssp585". For full local downloads, RES is
limited to "0.5m"; for virtual rasters (`_vsi`), RES can be "0.5m",
"1m", "2m", "4m", or "8m". Example dataset names are
*CHELSA_2.1_GFDL-ESM4_ssp126_0.5m*,
*CHELSA_2.1_UKESM1-0-LL_ssp370_0.5m_vsi*, and
*CHELSA_2.1_GFDL-ESM4_ssp126_8m_vsi*.

As for present reconstructions, an alternative to downloading the very
large files is to use virtual rasters. Simply append "\_vsi" to the name
of the dataset of interest (*CHELSA_2.1_GFDL-ESM4_ssp126_0.5m_vsi*).

The dataset are averages over 30 year periods (2011-2040, 2041-2070,
2071-2100). In `pastclim`, the midpoints of the periods (2025, 2055,
2075) are used as the time stamps. All 3 periods are automatically
downloaded for each combination of GCM model and SSP, and are selected
as usual by defining the time in functions such as
[`region_slice()`](https://evolecolgroup.github.io/pastclim/dev/reference/region_slice.md).
