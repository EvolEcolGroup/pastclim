# Choose a downloaded variable to derive a land mask

Selects an already-downloaded variable from `downloaded_vars` for
deriving a non-`NA` land mask. Prefers the dataset's default variable
(typically `bio01`), then non-ratio climate variables (avoiding `bio03`,
`bio15`, and `altitude` when other variables are present), and falls
back to the first downloaded variable.

## Usage

``` r
choose_land_mask_var(downloaded_vars, dataset)
```

## Arguments

- downloaded_vars:

  character vector of variables already downloaded for `dataset`

- dataset:

  dataset name

## Value

a single variable name
