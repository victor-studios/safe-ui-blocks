# Security policy

safe-ui-blocks exists to keep untrusted model output from doing harm, so a hole in it is a security bug.

## Reporting a vulnerability

Please **do not open a public issue**. On this repository, open **Security → Report a vulnerability**. Include the package (schema or Flutter), the version or commit, and the view that shows the problem. We aim to answer within 48 hours and to release a fix, or a clear statement of why it is not one, within 14 days.

## In scope

- A view that `parseView` or `validateView` accepts although it breaks a rule in the README: an address that is not https, markup or a script scheme in a text field, an unknown key, a size over the limit.
- A view that one package accepts and the other refuses, away from the documented few characters around the 30,000-character limit.
- Anything that makes the Flutter widget request an address, open a link or call a handler without a tap, apart from loading the https pictures of a valid view.
- A valid view that crashes or hangs the widget or the validator.

## Known limits (not vulnerabilities)

These are documented in the README under "What it does not do".

- A valid view can hold false content, and an action's label can differ from the words it sends.
- An https picture address makes the device contact that server; an https link can lead anywhere. Hosts are not checked.
- `view.schema.json` is looser than the schema.

## Supported versions

The latest release. Before 1.0, fixes are not back-ported.
