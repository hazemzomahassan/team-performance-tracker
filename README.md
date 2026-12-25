# Team Performance Tracker — installable web app

This repository holds the **built static files** of the Team Performance Tracker web app and publishes them to GitHub Pages:

- Live site: https://hazemzomahassan.github.io/team-performance-tracker/

The app runs entirely in the browser. It ships with no employee data: you load your own spreadsheets, and nothing is sent to a server. (Optional Firebase/Google Drive backup and `/api/*` AI client code exist inside the bundle in an unconfigured/dormant state on GitHub Pages.)

## Repository layout

- `site.zip.part0` .. `site.zip.part3` — the production build split into chunks (HTML, JS, CSS, PDF.js assets, icons, web manifest, service worker, and `.nojekyll`). No source code or source maps are stored in this repository.
- `scripts/verify-bundle.sh` — reassembles `site.zip.part*` in natural order into a temporary directory, tests archive integrity (`unzip -tq`), checks required files, and warns on known upstream PWA/subpath issues.
- `.github/workflows/verify.yml` — runs `./scripts/verify-bundle.sh` on pull requests targeting `main` (and via manual dispatch).
- `.github/workflows/pages.yml` — runs `./scripts/verify-bundle.sh` into `${{ runner.temp }}/_site` and deploys the verified output to GitHub Pages on pushes to `main` (and via manual dispatch).
- `.github/PULL_REQUEST_TEMPLATE.md` — mandatory privacy, bundle, and 8-item regression checklist for pull requests.
- `docs/TEAM_CHARTER.md` — Arabic team charter describing the 4-role workflow, free & safe GitHub rules, and quality gates.
- `agents/` — shareable definitions for all 4 AI agents, a reusable `_TEMPLATE.md` for adding new agents, and `LESSONS.md` (the shared `learn` memory log).

## Local verification

Run the verification script from the repository root:

```bash
./scripts/verify-bundle.sh
```

To inspect the extracted static site in a specific directory (note: the target directory is wiped before extraction):

```bash
./scripts/verify-bundle.sh /tmp/tpt-site
```

## Updating and publishing a new build

1. Build the static bundle in the upstream source repository.
2. Package the built output (including `.nojekyll`) into a zip archive and split it into `site.zip.part*` chunks.
3. Replace the existing `site.zip.part*` files in this repository.
4. Run `./scripts/verify-bundle.sh` locally to confirm integrity and required files.
5. Open a pull request (or push to `main`); `verify.yml` validates PRs and `pages.yml` deploys `main` to GitHub Pages.

## Known upstream bundle follow-ups

The verification script flags these non-blocking issues that should be fixed in the upstream source repository (not patched in minified output here):

- `manifest.webmanifest` uses root-relative `"start_url": "/"` and `"scope": "/"` instead of `"./"`, which affects PWA install scope under `/team-performance-tracker/`.
- `assets/index-*.js` references root-relative `/pdfjs/cmaps/` and `/pdfjs/standard_fonts/` instead of `./pdfjs/...`, which 404 on the GitHub Pages subpath.
- `sw.js` omits `assets/pdf.worker.min-*.mjs` (and `pdfjs/*`) from precaching and contains duplicate precache entries for icons and `manifest.webmanifest`.

## Install it on a phone

Open https://hazemzomahassan.github.io/team-performance-tracker/ in Chrome, then choose **Add to Home screen**. After the first load it works offline.
