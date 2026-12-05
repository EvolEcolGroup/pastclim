# pastclim: summary

Updated 2026-12-05 (laptopX1gen14). One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## pastclim: dramanica/claude_jobs#29

Dataset URL fixes, October 2026 code review resolution, pure-R/`terra` performance optimizations, and CHELSA 2.1 COG migration on `dev`.

**Status.** `dev` (`2.2.0.9012`, `c403419`) has all seven session PRs (#94, #95, #92, #97, #98, #99, #100) merged with green CI across all platforms (`1479` tests passing, `0` lints). Headline gains on `laptopX1gen14` (indicative) reach 45–65× for `bioclim_vars()`, ~50× for TraCE21k VSI VRT setup, and 6.95× for CHELSA 2.1 `/vsicurl/` crops via `chelsa02` tiled COGs. See `dev_notes/handover.md`.

All fixes (`F1`–`F18`), regression tests (`T1`–`T2`), requirements (`R1`–`R2`), and open decisions (`Q1`–`Q6`) from `dev_notes/code_review_2026-10.md` are now resolved and merged into `dev`, and issues #91 (HYDE 3.3 / Barreto2023) and #93 (WorldClim downloads and cache dirs) are closed. All 2,048 CHELSA 2.1 URLs on `chelsa02` were verified HTTP 200, with monthly Kelvin-to-Celsius conversion handled via VRT `<Offset>-273.15</Offset>`.

**Next steps**
- [ ] **P2** [decide] Delete stale remote branches `region_slice` (already cherry-picked in #97) and `chelsa_links` (404 `chelsa01` URLs)? Options: delete both, or keep for Michela to inspect. Recommended: delete both (keep `dataset_list`).
- [ ] **P2** [claude] Triage remaining open GitHub issue #77 (CI too many file requests): investigate whether still reproducible and propose a fix or close.
- [ ] **P3** [decide] Prepare a CRAN release from `dev` (`2.2.0.9012`)? Options: release now via `submit-to-cran`, or check #77 first.

**Done**
- Derive `get_land_mask()` from any downloaded variable for `Barreto2023`/`WorldClim`/`paleoclim` (closes #78): PR #100 (`c403419`), 2026-12-05.
- Migrate `HYDE_3.3_baseline` to Zenodo mirror and fix `Barreto2023` URLs/metadata (closes #91): PR #94 (`0372095`), 2026-12-05.
- Fix WorldClim future sequential downloads, monthly VRT naming, and `clean_data_path()` cache dirs (closes #93): PR #95 (`a22924d`), 2026-12-05.
- Merge October 2026 code review (`F1`–`F18`, `T1`–`T2`, `R1`–`R2`, `Q5`): PR #92 (`942cff0`), 2026-12-05.
- Pure-R/`terra` performance optimizations and `region_slice` crop-before-mask: PR #97 (`64fe6dd`), 2026-12-05.
- Migrate CHELSA 2.1 URLs to 512×512 tiled COGs on `chelsa02` with VRT `-273.15` °C offset: PR #98 (`479f583`), 2026-12-05.
- Resolve remaining code review decisions (`Q1`, `Q2`, `Q3`, `Q6`) and clarify `buffer` docs: PR #99 (`b936c10`), 2026-12-05.
