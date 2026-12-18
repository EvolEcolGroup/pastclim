# Get the variables downloaded for each dataset.

List the downloaded variable for each dataset.

## Usage

``` r
get_downloaded_datasets(data_path = NULL)
```

## Arguments

- data_path:

  leave it to NULL to use the default data_path

## Value

a list of variable names per dataset.

## Examples

``` r
get_downloaded_datasets()
#> $Example
#> [1] "bio01" "bio10" "bio12" "biome"
#> 
```
