# Get the available datasets.

List the datasets available in pastclim, which can be passed to
functions in `pastclim` as values for the parameter `dataset`. Most
functions can also be used on custom datasets by setting
`dataset="custom"`

## Usage

``` r
get_available_datasets()
```

## Value

a character vector of the available datasets

## Details

This function provides a user-friendly list, summarising the many
datasets available from WorldClim. A comprehensive list of all available
datasets can be obtained with
[list_available_datasets](https://evolecolgroup.github.io/pastclim/dev/reference/list_available_datasets.md).

## Examples

``` r
get_available_datasets()
#> Barreto2023, Beyer2020, CHELSA_trace21k_1.0_0.5m_vsi, Example, HYDE_3.3_baseline, Krapp2021, paleoclim_1.0_10m, paleoclim_1.0_2.5m, paleoclim_1.0_5m
#> for present day reconstructions, use "WorldClim_2.1_RESm" or "CHELSA_2.1_RESm" where RES is an available resolution.
#> for future predictions, use "WorldClim_2.1_GCM_SSP_RESm" or "CHELSA_2.1_GCM_SSP_RESm", where GCM is the GCM model, SSP is the Shared Socio-economic Pathways scenario.
#> use help("WorldClim_2.1") or help("CHELSA_2.1") for a list of available options
```
