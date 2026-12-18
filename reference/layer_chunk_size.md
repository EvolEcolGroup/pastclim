# Choose the number of layers in each window read by extract_cell_layer()

Internal function: for each candidate window size (the powers of two, up
to `max_span`, or until a single window holds all the needed layers),
count the calls, the span of each window (from its first to its last
needed layer), the unique cells and blocks of each window, and return
the size with the lowest cost: `call_cost` per call, plus, for each
window, its span times the cost of its blocks (`block_cost` each) and of
its cells (one each). Only sizes whose windows read at most `max_values`
values (unique cells by needed layers) are allowed, except a size of 1.
Ties go to the smaller windows.

## Usage

``` r
layer_chunk_size(
  cells,
  layers,
  blocks,
  max_values,
  max_span,
  call_cost,
  block_cost
)
```

## Arguments

- cells:

  a vector of cell numbers, without `NA`

- layers:

  the layer of each cell (in `x`), without `NA`

- blocks:

  the block (chunk) of the file that holds each cell

- max_values:

  the largest number of values read in one window

- max_span:

  the largest window size

- call_cost:

  the cost of one call, in values read

- block_cost:

  the cost of decompressing one block in one layer, in values read

## Value

the number of consecutive layers of `x` in each window
