# Changelog

All notable changes are written here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the packages follow [Semantic Versioning](https://semver.org/). Both packages share one version number. Before 1.0, a change in what is accepted or refused is a minor version.

## [0.1.0] - 2026-12-15

First version.

### Added

- `@victor-studios/safe-ui-blocks` (npm, not yet published): Zod schemas `View`, `Block`, `LeafBlock` for 18 blocks; `parseView`; `isSafeUrl`, `isUnsafeText`, `headingsShown`; `view.schema.json`.
- `safe_ui_blocks` (Flutter, not yet published): `BlocksView`, `validateView`, `BlocksTheme`, `formatPrice`.
- `fixtures/cases.json`: 23 views that must be accepted and 107 that must be refused, run against both packages.

### Changed from the code this was extracted from

- Text may contain "data:" or "file:" when a space follows the colon ("Data: 12 rows"); `data:` and `file:` directly followed by something are still refused.
- Addresses must start with `https://` in full and may not contain spaces, backslashes or control characters.
- The Flutter widget validates the view itself and draws nothing when it fails; before, it relied on the server having checked.
- Prices are shown with the right number of decimals for currencies with none (JPY) or three (KWD).
