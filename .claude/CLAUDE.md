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
- Locations spread over the globe, with dates spread over the series, are
  the worst case. Include them in every benchmark of point extraction.
