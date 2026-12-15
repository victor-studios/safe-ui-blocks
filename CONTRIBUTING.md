# Contributing

Thanks for helping. The most valuable contribution is a view that is accepted and should not be (report those privately, see [SECURITY.md](SECURITY.md)), or one that is refused and should not be.

## Set up

```sh
# schema (Node 22.18 or newer)
cd packages/schema
npm install
npm test                 # runs the TypeScript directly; no build needed
npm run lint && npm run typecheck

# Flutter (Flutter 3.29 or newer)
cd packages/flutter
flutter pub get
flutter analyze && flutter test
```

## One set of rules, two implementations

The rules live in `packages/schema/src/index.ts` (Zod) and again in `packages/flutter/lib/src/validate.dart` (hand-written Dart). `fixtures/cases.json` keeps them honest: every case is run against both.

When you change what is accepted or refused:

1. Add cases to `packages/schema/scripts/make-fixtures.ts`, both accepted and refused, and run `npm run fixtures`. That script does not import the schema: you state by hand whether each case is valid.
2. Change the Zod schema and the Dart validator.
3. Run both test suites. Run `npm run json-schema` if the shape changed.
4. Add a line to `CHANGELOG.md`, and update the tables in the README.

## What will and will not be merged

- **New blocks** are welcome when they are data only, have limits on every field, and come with a Flutter widget and cases. Open an issue first.
- **Not merged:** anything that lets a view carry markup, styles, scripts, non-https addresses, or an action that does more than send words. Free-form "props" objects. Nesting deeper than a grid of leaf blocks.
- **No runtime dependencies** beyond Zod (peer) and Flutter.
- Examples use made-up products and `example.com`. No real prices, brands or people.

## Licence of contributions

By contributing you agree that your changes are licensed under the MIT licence.

## Response times

This project is maintained by a small team. We read every issue and pull request, but replies are best effort and can take a few days. Small, focused pull requests with a test are the quickest to review and merge. For a security problem, follow [SECURITY.md](SECURITY.md) instead of opening an issue.
