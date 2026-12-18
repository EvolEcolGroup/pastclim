# Compute bioclimatic variables

Function to compute "bioclimatic" variables from monthly average
temperature and precipitation data. For modern data, this variables are
generally computed using min and maximum temperature, but for many
palaeoclimatic reconstructions only average temperature is available.
Most variables, with the exception of BIO02 and BIO03, can be rephrased
meaningfully in terms of mean temperature. This function is a modified
version of `predicts::bcvars`.

## Usage

``` r
bioclim_vars(prec, tavg, ...)

# S4 method for class 'numeric,numeric'
bioclim_vars(prec, tavg)

# S4 method for class 'SpatRaster,SpatRaster'
bioclim_vars(prec, tavg, filename = "", ...)

# S4 method for class 'SpatRasterDataset,SpatRasterDataset'
bioclim_vars(prec, tavg, filename = "", ...)

# S4 method for class 'matrix,matrix'
bioclim_vars(prec, tavg)
```

## Arguments

- prec:

  monthly precipitation

- tavg:

  monthly average temperatures

- ...:

  additional variables for specific methods

- filename:

  filename to save the raster (optional).

## Value

the bioclim variables

## Details

The variables are:

- BIO01 = Annual Mean Temperature

- BIO04 = Temperature Seasonality (standard deviation x 100)

- BIO05 = Max Temperature of Warmest Month

- BIO06 = Min Temperature of Coldest Month

- BIO07 = Temperature Annual Range (P5-P6)

- BIO08 = Mean Temperature of Wettest Quarter

- BIO09 = Mean Temperature of Driest Quarter

- BIO10 = Mean Temperature of Warmest Quarter

- BIO11 = Mean Temperature of Coldest Quarter

- BIO12 = Annual Precipitation

- BIO13 = Precipitation of Wettest Month

- BIO14 = Precipitation of Driest Month

- BIO15 = Precipitation Seasonality (Coefficient of Variation)

- BIO16 = Precipitation of Wettest Quarter

- BIO17 = Precipitation of Driest Quarter

- BIO18 = Precipitation of Warmest Quarter

- BIO19 = Precipitation of Coldest Quarter

These summary Bioclimatic variables are after:

Nix, 1986. A biogeographic analysis of Australian elapid snakes. In: R.
Longmore (ed.). Atlas of elapid snakes of Australia. Australian Flora
and Fauna Series 7. Australian Government Publishing Service, Canberra.

and expanded following the ANUCLIM manual

## Examples

``` r
# monthly precipitation (mm) and mean temperature (degrees Celsius)
prec <- c(66, 51, 53, 53, 33, 34, 71, 58, 54, 104, 81, 83)
tavg <- c(-0.2, 1.7, 2.9, 7.3, 12.6, 17.2, 20.5, 22.8, 17.4, 13.2, 8.8, 3.5)
bioclim_vars(prec, tavg)
#>         bio01    bio04 bio05 bio06 bio07 bio08    bio09    bio10    bio11 bio12
#> [1,] 10.64167 778.7339  22.8  -0.2    23   8.5 12.36667 20.23333 1.466667   741
#>      bio13 bio14    bio15 bio16 bio17 bio18 bio19
#> [1,]   104    33 32.76635   268   120   183   170
```
