# Get a list of variables for a given dataset.

This function lists the variables available for a given dataset. Note
that the spelling and use of capitals in names might differ from the
original publications, as `pastclim` harmonises the names of variables
across different reconstructions.

## Usage

``` r
get_vars_for_dataset(
  dataset,
  path_to_nc = NULL,
  details = FALSE,
  annual = TRUE,
  monthly = FALSE
)
```

## Arguments

- dataset:

  string defining dataset to be downloaded (a list of possible values
  can be obtained with
  [`list_available_datasets()`](https://evolecolgroup.github.io/pastclim/dev/reference/list_available_datasets.md)).

- path_to_nc:

  the path to the custom nc file containing the palaeoclimate
  reconstructions. If a custom nc file is given, 'details', 'annual' and
  'monthly' are ignored

- details:

  boolean determining whether the output should include information
  including long names of variables and their units.

- annual:

  boolean to show annual variables

- monthly:

  boolean to show monthly variables

## Value

a vector of variable names

## Examples

``` r
get_vars_for_dataset("Example")
#> [1] "bio01" "bio10" "bio12" "biome"
# with their long names and units
get_vars_for_dataset("Example", details = TRUE)
#>   variable                           long_name           units
#> 1    bio01             annual mean temperature degrees Celsius
#> 2    bio10 mean temperature of warmest quarter degrees Celsius
#> 3    bio12                annual precipitation     mm per year
#> 4    biome                 biome (from BIOME4)                
```
