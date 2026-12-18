# terra: `NAflag<-` changes every copy of a SpatRaster

A report for `rspatial/terra`, filed by Andrea as rspatial/terra#2252
(2026-12-06). Found on 2026-12-06 (laptopX1) while fixing CodeRabbit's
comments on PR #105.

## Status

- **Reported** as rspatial/terra#2252 (open, 2026-12-07). Before filing,
  terra's issues were searched for `NAflag`, `deepcopy` and "by
  reference" (2026-12-06): nothing on this. Related, closed:
  rspatial/terra#493 (2022: terra adopted copy-on-change for SpatRaster)
  and rspatial/terra#613 (the same fix for `window<-`).
- **Versions:** reproduces with terra 1.9-60 (CRAN) and 1.9-64 (GitHub
  master, 2026-12-06), GDAL 3.8.4, R 4.6.2, Ubuntu 24.04.
- **Cause:** `NAflag<-` (`R/rast.R` on master) calls
  `x@pntr$setNAflag(value)` on the C++ object that every copy of the
  raster shares, without `x@pntr <- x@pntr$deepcopy()` first, as
  `scoff<-` does (`R/generics.R`). `names<-`, `time<-` and `window<-` do
  not change the original either (checked with terra 1.9-60).
- **Fix, tested:** the `deepcopy()` line below, defined in a session with
  terra 1.9-60: the original keeps `NAflag()` NaN and its 4608 cells, and
  the copy gets the flag (4606 cells), for rasters on file and in memory.
- **Impact on pastclim:** none in the package code, which never sets
  `NAflag`. The test of `65304a37` (PR #105) opens its flagged raster on
  its own, because a flag set on a copy of the shared test raster turned
  later reads of that raster to `NA` and sent them to the serial path. A
  user who sets `NAflag` on a copy of a pastclim raster also changes the
  original.

## The issue to file

**Title:** `NAflag<-` modifies the original SpatRaster when applied to a copy

**Body:**

`NAflag<-` sets the flag by reference: a copy made with `b <- a`, or a
raster passed to a function, shares the C++ object with the original, so
setting the flag on the copy also sets it on the original, and its cells
with that value become `NA`. Since #493, the other replacement functions
copy first (`scoff<-`, `names<-`, `time<-` and `window<-` leave the
original unchanged), so this looks like an omission.

``` r
library(terra)
f <- system.file("ex/elev.tif", package = "terra")

# setting the NA flag on a copy also sets it on the original
a <- rast(f)
b <- a
NAflag(b) <- 141 # the smallest elevation in the file
NAflag(a)        # expected NaN (unchanged), but it is 141
#> [1] 141
global(a, "notNA")  # expected 4608 cells, as before NAflag(b) <- 141
#>           notNA
#> elevation  4606
global(rast(f), "notNA")
#>           notNA
#> elevation  4608

# the same happens inside a function, which should work on a copy of its
# argument
drop_value <- function(x, value) {
  NAflag(x) <- value
  global(x, "notNA")
}
a <- rast(f)
drop_value(a, 141)
#>           notNA
#> elevation  4606
NAflag(a)  # expected NaN
#> [1] 141

# scoff<- (and time<-, names<-, window<-) copy first, and do not change
# the original
a <- rast(f)
b <- a
scoff(b) <- cbind(2, 1)
scoff(a)  # unchanged: scale 1, offset 0
#>      scale offset
#> [1,]     1      0
```

<sup>Created on 2026-12-06 with [reprex v2.1.1](https://reprex.tidyverse.org)</sup>

<details style="margin-bottom:10px;">
<summary>
Session info
</summary>

``` r
sessioninfo::session_info()
#> ─ Session info ───────────────────────────────────────────────────────────────
#>  setting  value
#>  version  R version 4.6.2 (2026-10-29)
#>  os       Ubuntu 24.04.5 LTS
#>  system   x86_64, linux-gnu
#>  ui       X11
#>  language en_GB:en
#>  collate  en_GB.UTF-8
#>  ctype    en_GB.UTF-8
#>  tz       Europe/London
#>  date     2026-12-06
#>  pandoc   3.1.3 @ /usr/bin/ (via rmarkdown)
#>  quarto   1.10.19 @ /usr/local/bin/quarto
#> 
#> ─ Packages ───────────────────────────────────────────────────────────────────
#>  package     * version date (UTC) lib source
#>  cli           3.6.6   2026-04-09 [1] CRAN (R 4.6.0)
#>  codetools     0.2-20  2024-03-31 [3] CRAN (R 4.4.0)
#>  digest        0.6.39  2025-11-19 [1] CRAN (R 4.6.0)
#>  evaluate      1.0.5   2025-08-27 [1] CRAN (R 4.6.0)
#>  fastmap       1.2.0   2024-05-15 [1] CRAN (R 4.6.0)
#>  fs            2.1.0   2026-04-18 [1] CRAN (R 4.6.0)
#>  glue          1.8.1   2026-04-17 [1] CRAN (R 4.6.0)
#>  htmltools     0.5.9   2025-12-04 [1] CRAN (R 4.6.0)
#>  knitr         1.52    2026-09-06 [1] CRAN (R 4.6.1)
#>  lifecycle     1.0.5   2026-01-08 [1] CRAN (R 4.6.0)
#>  otel          0.3.0   2026-11-07 [1] CRAN (R 4.6.2)
#>  Rcpp          1.1.2   2026-07-05 [1] CRAN (R 4.6.1)
#>  reprex        2.1.1   2024-07-06 [1] CRAN (R 4.6.1)
#>  rlang         1.3.0   2026-07-05 [1] CRAN (R 4.6.1)
#>  rmarkdown     2.32    2026-09-01 [1] CRAN (R 4.6.1)
#>  sessioninfo   1.2.4   2026-06-04 [1] CRAN (R 4.6.0)
#>  terra       * 1.9-60  2026-11-20 [1] CRAN (R 4.6.2)
#>  withr         3.0.3   2026-06-19 [1] CRAN (R 4.6.1)
#>  xfun          0.63    2026-11-30 [1] CRAN (R 4.6.2)
#>  yaml          2.3.12  2025-12-10 [1] CRAN (R 4.6.0)
#> 
#>  [1] /home/andrea/R/x86_64-pc-linux-gnu-library
#>  [2] /usr/lib/R/site-library
#>  [3] /usr/lib/R/library
#>  * ── Packages attached to the search path.
#> 
#> ──────────────────────────────────────────────────────────────────────────────
```

</details>

GDAL 3.8.4. The same happens with terra 1.9-64 (GitHub master, 6
December 2026).

`NAflag<-` calls `x@pntr$setNAflag(value)` without copying first, while
`scoff<-` starts with `x@pntr <- x@pntr$deepcopy()`. Copying first fixes
it (tested by defining this method in a session):

``` r
setMethod("NAflag<-", signature(x="SpatRaster"),
	function(x, value)  {
		value <- as.numeric(value)
		x@pntr <- x@pntr$deepcopy()
		if (!(x@pntr$setNAflag(value))) {
			error("NAflag<-", "cannot set this value")
		}
		x
	}
)
```

## How to reproduce

Run the reprex above in a fresh R session (it uses only terra and its
example file `ex/elev.tif`); to render it as above:
`reprex::reprex(input = readLines("<file>.R"), venue = "gh",
session_info = TRUE, wd = "<folder>")`.
