# Team Performance Tracker — installable web app

This repository holds the **built static files** of the Team Performance Tracker web app and publishes them with GitHub Pages.

- `site.zip` — the production build: HTML, JS, CSS, icons, web manifest and service worker. No source code, no source maps.
- `.github/workflows/pages.yml` — unpacks `site.zip` and deploys it to GitHub Pages.

The app runs entirely in the browser. It ships with no employee data: you load your own spreadsheets, and nothing is sent to a server.

## Install it on a phone

Open the Pages link in Chrome, then choose **Add to Home screen**. After the first load it works offline.
