# pastclim: handover

Updated 2026-12-05 (laptopX1gen14). For the next session: read this and
`summary.md` first. History is in `progress.md`; designs and reports are listed
in `README.md`.

## Branches

| branch | purpose | base | pushed | merged |
|---|---|---|---|---|
| `dev` | active development branch (`2.2.0.9011`, `b936c10`) | `main` | yes | — |
| `dataset_list` | hosts updated `dataset_list_included.csv` for `update_dataset_list()` — **keep** | — | yes | — |
| `region_slice` | Michela's crop-before-mask change (already cherry-picked in PR #97) | `dev` | yes | cherry-picked (#97) |
| `chelsa_links` | Michela's `chelsa01` URL test (returns 404 on both Switch hosts; TraCE21k stays on `chelsav1`) | `dev` | yes | obsolete (do not merge) |

## Next tasks

The next steps of `summary.md`, in the same order and with the same labels.

### 1. **P2** [decide] Delete stale remote branches `region_slice` and `chelsa_links`?

- **Branch:** remote branches on `origin`.
- **Read first:** `dev_notes/progress.md`.
- **Do:** Ask Andrea whether to delete `origin/region_slice` (already cherry-picked in PR #97) and `origin/chelsa_links` (404 `chelsa01` URLs). Keep `origin/dataset_list` (used by `update_dataset_list()`).
- **Check:** `git ls-remote --heads origin`.
- **Done when:** Stale branches are deleted or explicitly kept.

### 2. **P2** [claude] Triage remaining open GitHub issues (#77, #78)

- **Branch:** create a feature branch per issue from `dev`.
- **Read first:** `gh api repos/EvolEcolGroup/pastclim/issues/77` and `.../issues/78`.
- **Do:** Investigate #78 (`get_land_mask()` without full dataset) and #77 (CI too many file requests, possibly mitigated by #96/#98), then propose fixes to Andrea.
- **Check:** `devtools::test()`, `lintr::lint_package()`.
- **Done when:** Both issues are resolved or updated with clear findings.

### 3. **P3** [decide] Prepare next CRAN release from `dev`?

- **Branch:** `dev` → `main` via release PR (load `submit-to-cran` skill only when Andrea explicitly asks).
- **Read first:** `NEWS.md`, `DESCRIPTION`.
- **Do:** Once Andrea confirms `dev` is ready for release, run the `submit-to-cran` checklist (R CMD check `--as-cran`, spelling, URLs, win/mac-builder, R-hub).
- **Done when:** Package passes all CRAN pre-submission checks.

## Desktop queue

None currently queued.

## Backlog

- Optional: confirm indicative `laptopX1gen14` performance benchmarks from PR #97 and PR #98 on the quiet desktop (`manica01`) if publishable timings are ever needed.
- Note on `gh` CLI: use `gh api repos/EvolEcolGroup/pastclim/issues/...` rather than `gh issue view` (which fails on deprecated GraphQL `projectCards`).
- Note on `dev` branch protection: requires 1 approving review (`enforce_admins: false`), so CLI merges after Andrea's go-ahead use `gh pr merge <n> --squash --delete-branch --admin`.
