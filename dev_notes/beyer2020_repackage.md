# Beyer2020: new files (uncut and cut) and the vegetation variables

pastclim's `Beyer2020` dataset is a repackage of Beyer et al. 2020 (figshare
article 12293345). The files users download are `Beyer2020_annual_vars_v1.2.2.nc`
and `Beyer2020_monthly_vars_v1.2.2.nc` (Zenodo record 7388091), made by the
scripts now in `data-raw/to_update/superseded/` plus the topography scripts.
`data-raw/to_update/repackage_beyer2020 rewrite.R` (May 2023, commits
`00426ab5`..`d12ed460`) makes a new version, v1.3.1, in two forms:
**uncut** (`Beyer2020_uncut_{annual,monthly}_vars_v1.3.1.nc`: the full data,
with ice sheets and internal seas, meant for downscaling, see
`data-raw/ds_draft/Notes on downscaling` and `downscaling _vignette_ideas`)
and **cut** (`Beyer2020_{annual,monthly}_vars_v1.3.1.nc`: pastclim's default,
land only). It was never published. On 2026-12-11 it was run on manica01 and
checked: the climate is identical to v1.2.2, but the vegetation variables of
both figshare files are problematic, and Andrea decided to rerun the
vegetation model before making new files.

## Design decisions

| decision | alternatives considered | why | date | decided by |
|---|---|---|---|---|
| Make uncut files next to the cut ones | cut files only | downscaling starts from the full data (ice sheets included) | 2023-05 | Andrea |
| Leave `altitude` and `rugosity` out of the 2026-12 check | reproduce them too | not needed for this check | 2026-12-11 | Andrea |
| Rerun the vegetation model (`biome`, `npp`, `lai`, `mo_npp`) before making new files | the 2020 file's vegetation (has the "water bodies" artefact, below); the 2021 file's (fixes the artefact, but also raises tropical `npp`/`lai` by 20–29% for reasons nobody has documented) | Andrea first chose the 2021 run as "a better corrected run", then, after the analysis below, chose to rerun the model | 2026-12-11 | Andrea |

## How it works

The script, in order (line numbers of the version on `dev` `dce77ee`):

1. Downloads `LateQuaternary_Environment.nc` (figshare file 22659026, the 2020
   data: climate, `biome`, `npp`, `lai`) and `LateQuaternary_MonthlyNPP.nc`
   (file 28567032, "Late Quaternary Monthly Vegetation v1.0", 2021: `biome`,
   `npp`, `lai`, `mo_npp`).
2. Fixes the swapped coordinate units, sets the missing value to `NaN`.
3. Lines 89–101: takes **`biome` from the 2021 file** (as integer) and
   `mo_npp` from the 2021 file, but keeps **`npp` and `lai` from the 2020
   file**, so the files mix two vegetation runs.
4. Recomputes BIO15 from monthly precipitation (CV of precipitation + 1,
   x100), and sets the time axis (years BP; the result equals v1.2.2's).
5. Writes the uncut annual file (`biome`, `npp`, `lai`, bio01–bio19 without
   bio02/bio03) and the uncut monthly file (`temperature`, `precipitation`,
   `cloudiness`, `relative_humidity`, `wind_speed`, `mo_npp`, `_01`..`_12`).
6. Builds a land mask: `biome` < 28 (28 is land ice), times an internal-seas
   mask rasterized from `inst/extdata/internal_seas.RDS` (Caspian, Black Sea
   and Sea of Azov) on the time-0 grid. Cut files = uncut / mask; `biome` is
   copied back uncut into the cut annual file.
7. Sets `long_name` and `units` from `pastclim:::dataset_list_included`.

**What has to change before it is run again** (the 2026-12-11 run fetched
the two files by hand, as in fix 2, and used a copy with fixes 4 and 5:
`beyer2020_repackage/repackage_run.diff`):

1. **Vegetation:** take `biome`, `npp`, `lai` and `mo_npp` from the rerun of
   the vegetation model (open questions).
2. **Download urls:** `https://figshare.com/ndownloader/files/<id>` now
   returns an AWS bot check (HTTP 202, empty body) to scripts, and the script
   saves empty files without noticing. Use
   `https://ndownloader.figshare.com/files/<id>` (the `download_url` of
   figshare's API, which redirects to the file) and check the MD5:
   22659026 is 1,333,236,636 bytes, `d23abb7ce8671433ea36a2cae814ebab`;
   28567032 is 103,117,712 bytes, `3446e1adc4356ba45a2bc2de2e1a0246`
   (`curl -s https://api.figshare.com/v2/articles/12293345`). Three verified
   copies of the 2020 file are in Andrea's Dropbox, e.g.
   `~/Dropbox/DesktopMirror/Docs/Projects/Other/climate_datasets/`.
3. **Topography:** the script has no `altitude` or `rugosity` ("MISSING
   bring in the topography variables"), which pastclim's dataset list has for
   Beyer2020; `extract_topography_for_beyer2020_rewrite.R` makes them from
   ETOPO with the uncut annual file as template.
4. **`region_slice(time_bp = 0, "biome", ...)`** (line 234): the second
   argument is now `time_ce`; write `bio_variables = "biome"`.
5. **cdo** is not on the PATH on manica01: it is in the conda env `cdo`
   (`~/miniconda3/envs/cdo/bin`, CDO 2.5.0); `reticulate::use_condaenv()`
   does not put it on the PATH of `system2()`. Claude's runs go in
   `~/project_temp/claude/pastclim/`, not the script's
   `~/project_temp/repackage_beyer` (`wkdir`).
6. **Metadata** (minor): floats now use `NaN` as missing value (v1.2.2:
   `-9e33`); `biome` is `int` (v1.2.2: `float`); the cut annual file keeps a
   `history_of_appended_files` attribute from `ncks -A`; the global
   attributes `created_by`, `link` and `command_line` of v1.2.2 are not set.

## The 2020 "water bodies" are an artefact

In the 2020 file, `biome` 0 ("water bodies") marks 168,756 cell-timesteps.
They are not lakes: they are cells of exposed continental shelf where the
vegetation was never simulated.

- 99.5% of them (167,863) are land at their time step but sea at time 0: the
  shelves exposed by low sea level (Siberian, Sunda, Sahul, Patagonian, Yellow
  Sea, Bering). They are the seaward 22.5% of the exposed shelf: 51% touch
  the sea, 95% touch another water-body cell.
- Their number follows sea level: 18 cells at 0 BP, 139 at 120 ka, about
  4,500 at 24–21 ka.
- `npp` and `lai` are exactly 0 in all of them; the climate variables have
  values.
- None of 20 major present-day lakes (Great Lakes, Victoria, Tanganyika,
  Baikal, Ladoga, Balkhash, Titicaca, ...) is biome 0 at time 0, nor any cell
  around it: they have land biomes. The 18 water-body cells at time 0 are
  single coastal cells.
- The 2021 file has no biome 0. It gives every such cell a land biome (70%
  the most common biome around it; 85% for ordinary land cells), with
  positive `npp` in almost all (median 196).

Maps: `beyer2020_repackage/water_bodies_2020.png` (6 time steps) and
`water_bodies_persistence.png` (time steps as water body, per cell).

## The 2021 vegetation differs beyond the water bodies

Same grid, time axis and missing cells in both files.

- `biome` differs in 173,382 cell-timesteps: 168,756 are the water bodies,
  4,626 others (e.g. 13 and 21 swapped).
- `npp` differs in 931,623 of 5,284,461 (17.6%); 2021 is higher in 85% of
  them (median +243); global mean 292 → 340. Only about 165,000 of them are
  former water bodies: about 766,000 keep the same biome. They are mostly
  between 30°S and 30°N (about 40% of cells differ; mean `npp` +20% at
  0–30°S, +29% at 0–30°N); north of 30°N 4–5% differ and the means barely
  change. At time 0: 12,854 of 63,012 cells differ, mean 451 → 483.
- `lai` behaves the same way: 878,676 (16.6%) differ, 2021 higher in 89%,
  mean 145 → 164.
- The share of cells that differ falls into two groups of time steps, about
  12–15% and 20–24%, with no regular pattern (`vegetation_2020_vs_2021.log`).
- figshare's notes for this version (v4, 2021-06-24) only say that it adds
  monthly NPP.

## Numbers

All on manica01, 2026-12-11, script from `dev` `dce77ee`, pastclim
2.2.0.9023, terra 1.9.50, CDO 2.5.0, NCO 5.2.1. The run took 8 minutes.

| measure | value |
|---|---|
| local v1.2.2 files vs Zenodo record 7388091 | identical MD5 (annual `020d60c8…`, monthly `1c54b4ed…`) |
| uncut v1.3.1 vs the figshare files | all climate variables and `mo_npp` identical, same missing cells; `biome` = the 2021 file's |
| cut v1.3.1 vs v1.2.2: values where both have data | identical for all 19 annual and 72 monthly variables except `biome` (0 differences) |
| cut v1.3.1 vs v1.2.2: extra missing cells in v1.3.1 | 1,695 cell-timesteps: Sea of Azov (20 cells x 72; v1.2.2 masked only the Caspian and Black Sea) and 255 cells marked ice by the 2021 `biome` |
| removed by the cut (v1.3.1) | ice 1,138,396 cell-timesteps; internal seas 384 cells x 72 |
| at time 0, uncut monthly vs v1.2.2 cut | equal wherever v1.2.2 has data; 4,293 extra cells |

To reproduce (from `dev_notes/beyer2020_repackage/`, on manica01, with
`W=~/project_temp/claude/pastclim/repackage_beyer` holding the figshare files
and the v1.3.1 files; both were deleted after the check, so fetch and
regenerate them first):

- `Rscript compare_beyer2020.R $W ~/.local/share/R/pastclim`: v1.3.1 cut vs
  v1.2.2, uncut vs cut, uncut vs figshare (`compare_beyer2020.log`,
  `comparison_beyer2020.csv`).
- `Rscript vegetation_2020_vs_2021.R $W`: the 2020 and 2021 vegetation.
- `Rscript water_bodies.R $W <out dir>`: the water bodies, with the maps.
- `biome_source_check.R` and `extra_masked_cells.R` (`$W` and the pastclim
  data folder): `biome` cross-tables and the extra masked cells.

## Open questions

- **How to rerun the vegetation model** (BIOME4, as in Beyer et al. 2020) on
  the full land mask, exposed shelf included: its inputs (monthly
  temperature, precipitation, cloudiness, CO2, soils), and who runs it.
  Robert Beyer made both files.
- **What the 2021 run changed in the tropics**, and why the time steps fall
  into two groups. Only Robert Beyer can say; settles whether the 2021 run is
  a reference for the rerun.
- **LAI scale:** `lai` has mean 145 and maximum about 650, so it looks like
  LAI x 100. The 2021 file gives its units as m²/m², and pastclim's metadata
  says "gC per m^2". Check Beyer's paper or code, then fix the metadata.
- **Sea of Azov:** the new cut masks it (20 cells, every time step), v1.2.2
  does not. Intended? `internal_seas.RDS` holds all three seas, while the old
  `create_internal_seas_raster.R` used only the Caspian and Black Sea.
- **Uncut contents:** all variables (as now), or only monthly temperature and
  precipitation, as `Notes on downscaling` suggested?
- **The v1.3.1 files of 2026-12-11** are not to be published (deleted after
  the check). The `pastclim_downscale_Beyer` project keeps a copy of the
  uncut monthly file and uses its temperature and precipitation; a rerun of
  the vegetation changes only `mo_npp` there.
