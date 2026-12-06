# pastclim: notes for Claude

Durable rules and gotchas of this repository. Status, next tasks and history
are in `dev_notes/` (start with `summary.md` and `handover.md`).

## Speed work on reading climate series

- Time and check every change to how series are read on the large
  datasets, not only on `Example`:
  - `Beyer2020`: 72 time steps, NetCDF chunks of one row;
  - `Krapp2021`: 800 time steps, chunks of one whole layer;
  - `Barreto2023` (PALEO-PGEM-Series): the most time steps (5 million
    years at 1000-year steps), so the first to show problems that grow with
    the number of layers.

  Download them with `download_dataset()` if they are missing, after
  checking the free space (`df -h ~`).
- Most slowdowns in reading come from terra or GDAL, not from pastclim's
  own code: check the terra repository early (the `r-coding` skill,
  "terra"). Known behaviours (terra 1.9-50/1.9-60, GDAL 3.8.4, December
  2026):
  - `terra::extract()` by cell reads each cell in all the layers of a call
    with one GDAL `RasterIO`, and GDAL's NetCDF driver reads every layer
    from the first to the last of the call. So a call on layers `c(1, 256)`
    costs as much as one on `1:256`.
  - With cells spread across the whole width of `Krapp2021`, a call over
    more than about 350 layers decompresses every layer again for every
    cell: 100 cells over 800 layers took 171 s instead of 3 s.
    `extract_cell_layer()` therefore reads windows of at most 128
    consecutive layers.
  - terra 1.9-60 sets GDAL's block cache to 64 MB when it loads (5% of the
    RAM before).
  - `Barreto2023` is chunked in 715 time steps × 22 × 52 cells, not in
    single time steps like the others, so windows of 128 layers
    decompressed each chunk about 6 times. `extract_cell_layer()` now reads
    files whose chunks hold several time steps one chunk at a time
    (`netcdf_time_chunk()`, from `ncdf4`), and sources that are not
    NetCDF files (e.g. the CHELSA VRTs) in a single call.
  - Custom datasets: since PR #103 `region_series()` opens them with
    `terra::sds()`, whose variables have the source
    `NETCDF:"<file>":<var>` (a file with one variable gives the plain
    path). `make_custom_nc()` writes chunks of one time step (unlimited
    time); `terra::writeCDF()` puts a variable's whole series in one chunk.
  - Opening a `Barreto2023` variable takes 40–60 s in `terra::rast()`,
    which loops over dates (terra 1.9-60; fixed in rspatial/terra#2249,
    not yet merged). Time its reading with a terra patched for this loop,
    or with the series opened once, and say which.
- Locations spread over the globe, with dates spread over the series, are
  the worst case. Include them in every benchmark of point extraction. On
  `dev` before `speedreview2`, 100 such locations over `Krapp2021` took
  39 minutes: run slow baselines once, not three times.
