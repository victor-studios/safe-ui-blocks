# Changelog

All notable changes are written here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the packages follow [Semantic Versioning](https://semver.org/). Both packages share one version number. Before 1.0, a change in what is accepted or refused is a minor version.

## [Unreleased]

### Fixed

- Flutter: a rating, a chart or a timeline in a narrow space, such as a rating in a grid of two columns on a phone, ran past its edge.
- Flutter: large chart numbers were cut to 9223372036854775807, and 0.1 + 0.2 was written as 0.30000000000000004.
- Flutter: the bars of a chart had different room, depending on how long each number was, so their lengths could not be compared.

## [0.1.0] - 2026-12-18

First version.

### Added

- `@victor-studios/safe-ui-blocks` (npm): Zod schemas `View`, `Block`, `LeafBlock` for 18 blocks; `parseView`; `isSafeUrl`, `isUnsafeText`, `headingsShown`; `view.schema.json`.
- `safe_ui_blocks` (Flutter, not yet published): `BlocksView`, `validateView`, `BlocksTheme`, `formatPrice`.
- `fixtures/cases.json`: 23 views that must be accepted and 107 that must be refused, run against both packages.

### Changed from the code this was extracted from

- Text may contain "data:" or "file:" when a space follows the colon ("Data: 12 rows"); `data:` and `file:` directly followed by something are still refused.
- Addresses must start with `https://` in full and may not contain spaces, backslashes or control characters.
- The Flutter widget validates the view itself and draws nothing when it fails; before, it relied on the server having checked.
- Prices are shown with the right number of decimals for currencies with none (JPY) or three (KWD).

### Also in 0.1.0 (made before it was published)

#### Added

- Flutter: a `chart` block of kind `line` is drawn as a line, with the first and last labels under it, the lowest and highest values at the side, and the points read out to screen readers. Kind `bars` is drawn as before.
- Flutter: `BlocksView.priceBuilder` lets an app write prices itself, for example with its own locale formatting. Without it, prices are written by `formatPrice` as before.
- Flutter: `majorAmount` turns an amount in the minor unit into the main unit (1999 EUR is 19.99, 500 JPY is 500).
- Flutter: a runnable example app in `packages/flutter/example`, tested in CI.

#### Fixed

- Dart accepted https addresses that the TypeScript check and browsers refuse: a port above 65535, a host with `<`, `>`, `^`, `|` or a stray `%`, an IPv4 address out of range or with five parts, and an IPv6 zone (`[fe80::1%25eth0]`). It now refuses them, as TypeScript does.
- TypeScript accepted `https:///example.com` (three slashes); Dart already refused it. Both refuse it now.
- `BlocksView` skipped the check when it was given the same object again, so a view changed in place after the first check was drawn unchecked. It now checks on every update.
- A table row with more cells than there are columns lost its extra cells when drawn; they are kept.
- `fixtures/cases.json` grew from 130 to 144 cases to cover the above (26 accepted, 118 refused).
- README no longer names a private product.
