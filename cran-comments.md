## Release summary

This release fixes the virtual CHELSA datasets of pastclim 2.2.0, whose
files are no longer served at the urls used by that version, and the urls
of other datasets that have moved. It also adds `make_custom_nc()`, makes
the extraction of locations from long time series much faster, and adds
examples to the help pages of all exported functions.

## Test environments

- local: Ubuntu 26.04, R 4.5.2 (R CMD check --as-cran)
- GitHub Actions R-CMD-check: ubuntu-latest (r-devel, r-release,
  r-oldrel-1), windows-latest (r-release), macos-latest (r-release)
- R-hub: linux, m1-san, macos-arm64, windows
- win-builder: r-devel
- mac-builder: r-release

## R CMD check results

0 errors | 0 warnings | 0 notes

The url check may report `https://stackoverflow.com/` (README.md) as 403
Forbidden: the site blocks automated requests, and the link works in a
browser.

## Reverse dependencies

We checked the 2 reverse dependencies (crstools, tidysdm), comparing
R CMD check results across CRAN and dev versions of this package. No new
problems were found.
