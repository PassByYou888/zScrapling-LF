# Third-Party Notices

Original code and documentation in zScrapling-LF (`scrapling_lf_service.py`, `src/scraplinglf/`, `clients/pascal/Scrapling.*.pas`, `demos/pascal/`, `scripts/`, `docs/`, `tests/`) are released under Apache-2.0; see `LICENSE`. The service/client skeleton follows the conventions of the author's earlier zCaption-LF / zTTS projects; the Pascal client and demo kit were adapted for web scraping.

## 1. Third-party source included in the repository

- **LingoFuse Pascal bindings `clients/pascal/lf/lingofuse_import.pas` and `clients/pascal/lf/lingofuse_helper.pas`** (also copied to `demos/pascal/Common/`): from the LingoFuse project, MIT license, Copyright (c) 2026 Lao Zhang. Unmodified; full license text in `LICENSES/lingofuse-MIT.txt`.
- **Scrapling demo code under `demos/pascal/`** is original work for this project.

## 2. Runtime dependency: Scrapling (not bundled)

- **Scrapling 0.5.4** — BSD-3-Clause, Copyright (c) 2024 Karim shoair, https://github.com/D4Vinci/Scrapling. Installed by the user with `pip install -r requirements/worker-scrapling.txt`; license text in `LICENSES/Scrapling-BSD-3-Clause.txt`.
- Scrapling's transitive dependencies (curl_cffi, lxml, cssselect, msgspec, tld, w3lib, protego, anyio, playwright, patchright, browserforge, apify-fingerprint-datapoints, etc.) are installed from official PyPI distributions and are not bundled here.

## 3. Binaries and runtime not distributed in the repository

- **LingoFuse native runtime**: `LingoFuse64.dll`, `z_ipc_64.dll`, `mimalloc64.dll`, `mimalloc-redirect.dll`. They are copied from a local LingoFuse distribution into `deploy/`; they are not committed to Git. LingoFuse is MIT; mimalloc is MIT (https://github.com/microsoft/mimalloc).
- **LingoFuse Python binding**: the `lingofuse` package is imported from the local LingoFuse Python installation and is not bundled in this repository.
- **Pascal toolchain**: Lazarus and Free Pascal Compiler (GPL/LGPL with linking exception) are not distributed here. The Z core library units referenced through the compiler configuration are not redistributed here either.

## 4. Test data

- Smoke tests scrape only `https://quotes.toscrape.com/`, a public site explicitly created for scraping practice (Quotes to Scrape, by Zyte). No scraped content is redistributed in this repository.