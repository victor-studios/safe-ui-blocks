# safe-ui-blocks

[![CI](https://github.com/victor-studios/safe-ui-blocks/actions/workflows/ci.yml/badge.svg)](https://github.com/victor-studios/safe-ui-blocks/actions/workflows/ci.yml)
[![npm](https://img.shields.io/npm/v/@victor-studios/safe-ui-blocks)](https://www.npmjs.com/package/@victor-studios/safe-ui-blocks)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/victor-studios/safe-ui-blocks/badge)](https://scorecard.dev/viewer/?uri=github.com/victor-studios/safe-ui-blocks)

A small, closed set of UI blocks that a language model may send as JSON, and that your app may draw without trusting the model.

A model that answers with a screen instead of a paragraph is useful: a price, a table, a few photos, a button for the next step. Letting a model write HTML or pick arbitrary components is how you get script injection, tracking pixels, phishing links and layouts that never end. safe-ui-blocks is the narrow middle: 18 blocks, data only, every string and list size-limited, checked before anything is drawn.

- **`packages/schema`**: the schema, in TypeScript with [Zod](https://zod.dev) (`@victor-studios/safe-ui-blocks`). Use it on the server to check what the model produced.
- **`packages/flutter`**: a Flutter widget that draws a view with plain Material widgets (`safe_ui_blocks`). It runs the same checks again before it draws.
- **`fixtures/cases.json`**: 144 views that must be accepted or refused. Both packages are tested against this one file, so they cannot drift apart.

The TypeScript schema is [on npm](https://www.npmjs.com/package/@victor-studios/safe-ui-blocks): `npm install @victor-studios/safe-ui-blocks zod`. The Flutter package is not on pub.dev yet.

## What a view looks like

```json
{
  "title": "Trail shoes",
  "blocks": [
    { "block": "image", "url": "https://example.com/shoe.jpg", "alt": "A grey trail shoe" },
    { "block": "price", "amount": 1999, "currency": "EUR", "note": "example price" },
    { "block": "rating", "value": 4.5, "count": 12 },
    { "block": "facts", "rows": [{ "label": "Weight", "value": "280 g" }, { "label": "Drop", "value": "6 mm" }] },
    { "block": "chips", "items": ["Trail", "Waterproof"] },
    { "block": "action", "label": "Show other colours", "ask": "Show me this shoe in other colours" }
  ]
}
```

(The product and the price are made up.)

## Quick start

### Check a view on the server (TypeScript)

```ts
import { parseView } from "@victor-studios/safe-ui-blocks";

const result = parseView(modelOutput); // a parsed value, or the JSON text itself
if (result.ok) {
  send(result.view); // typed, trimmed, safe to hand to a client
} else {
  console.warn(result.errors); // ["blocks.0.url: Only https addresses."]
}
```

`parseView` never throws. `View`, `Block` and `LeafBlock` are the Zod schemas if you want to compose them, and `view.schema.json` is a JSON Schema for model APIs that take one (see its limits below). Zod is a peer dependency: version 3.23.8 or later, or version 4.

### Draw it (Flutter)

```dart
import 'dart:convert';
import 'package:safe_ui_blocks/safe_ui_blocks.dart';

BlocksView(
  view: jsonDecode(body),
  onAction: (ask) => chat.send(ask),            // the person's next message
  onOpenLink: (url) => openInAppBrowser(url),   // always https
)
```

A view that fails the checks is not drawn at all. Pass `invalidBuilder` to show something in its place.

## The blocks

| Block | Fields | Limits |
| --- | --- | --- |
| `heading` | `text`, `sub?` | 80 characters each |
| `text` | `text` | 1,200 characters |
| `image` | `url`, `alt?` | https only |
| `gallery` | `images[]` of `url`, `alt?` | 1 to 12 images |
| `facts` | `rows[]` of `label`, `value` | 1 to 20 rows |
| `price` | `amount`, `currency`, `note?` | `amount` is a whole number in the minor unit (1999 is 19.99); `currency` is three capital letters |
| `rating` | `value`, `count?` | 0 to 5 |
| `chips` | `items[]` | 1 to 20 |
| `list` | `items[]`, `ordered?` | 1 to 30 items of 200 characters |
| `steps` | `steps[]` | 1 to 30 |
| `table` | `columns[]`, `rows[][]` | up to 6 columns and 40 rows |
| `chart` | `kind` (`bars` or `line`), `title?`, `points[]` of `label`, `value` | 1 to 60 points |
| `map` | `label`, `lat`, `lng` | one pin |
| `timeline` | `events[]` of `when`, `what` | 1 to 30 |
| `progress` | `label`, `value`, `of` | `of` above zero |
| `link` | `label`, `url` | https only |
| `action` | `label`, `ask` | `ask` is at most 300 characters of plain words |
| `grid` | `columns?` (1 to 4), `cells[]` | 1 to 12 cells; a grid cannot hold a grid |

A view is a `title` and 1 to 30 blocks, and at most 30,000 characters as JSON.

## The rules, and what they stop

| Rule | What it stops |
| --- | --- |
| Every object is strict: an unknown key or an unknown block refuses the whole view. | `onclick`, `style`, `href` and anything else smuggled in beside the known fields. |
| Text fields refuse `<` followed by a letter, `/` or `!`. | HTML and script tags, should a client ever put the text into a web view. |
| Text fields refuse `javascript:` and `vbscript:`, and `data:` or `file:` directly followed by something. | Script-capable addresses hidden in text. |
| Text fields refuse `http://` and `https://`. | Links in prose that a client might make tappable. Addresses go in `image` and `link` blocks only. |
| Addresses must be `https://`, written out in full, with no user name, password, space, backslash or control character, at most 600 characters. | `javascript:`, `data:`, `file:`, app schemes, credentials in addresses, and addresses that parsers disagree about. |
| An `action` only carries words (`ask`). | A button that calls a tool, opens an address or runs anything. Your app sends the words back as the person's own message, and your normal checks apply to it. |
| Lists, strings, blocks and the whole view have size limits. Grids do not nest. | Views that are huge, deep or slow to draw. |

## What it does not do

Read this before you rely on it.

- **It does not make the content true.** A model can put a wrong price or a made-up rating in a perfectly valid view. The schema checks shape and safety, not facts.
- **It does not check where an https address leads.** An `image` block makes the device request that address, which tells that server the device's IP address and that the view was opened. A `link` can point at a phishing page. If that matters, allow only hosts you trust before you send the view, and show the host when a link is opened. The packages do not do either for you.
- **An `action` label can lie about its `ask`.** The label may say "See more" while the words sent are something else. Show the words in the conversation as the person's message (the usual way to use it), and treat them as untrusted input like any other message.
- **The text rule is deliberately blunt.** It refuses some honest text: `a <b` (less-than before a letter), or a sentence that quotes a web address. It is a second line of defence. The first is that clients draw text as text, never as markup.
- **The JSON Schema file is looser than the real schema.** JSON Schema cannot express the text rule, the https rule or the total size. Use it to guide a model's structured output, then check the result with `parseView`.
- **No input fields, no state, no streaming.** There are no text boxes, toggles or forms, no data binding, and a view is checked whole, not as it arrives.
- **The Flutter renderer is plain.** A `line` chart is a line with no axes or grid, a `map` is a pin icon with the label and coordinates (no map tiles), and prices are not formatted for a locale unless you pass a `priceBuilder`.
- **Dart and TypeScript agree on the 144 shared cases**, and are written to the same rules, but they are two implementations. Close to the 30,000-character limit they can disagree by a few characters, because the two languages write numbers slightly differently.

## How it compares

Facts are from each project's own README, read on 2026-12-15.

| | What it is | What it does better | Where safe-ui-blocks differs |
| --- | --- | --- | --- |
| [A2UI](https://github.com/a2ui-project/a2ui) | An open generative-UI framework: a streaming protocol, native renderers for web and mobile (including Flutter, via `a2ui_flutter`), agent SDKs, and a catalogue of components. Apache-2.0. | Far more complete: streaming, your own component catalogue, a data model, several platforms. If you are building a product around generated UI, start there. | One fixed set of blocks and one file of rules you can read in ten minutes. No protocol, no catalogue to design, nothing to stream. |
| [json-render](https://github.com/vercel-labs/json-render) | A framework that renders JSON specs constrained to a catalogue of components and actions you define, for React, Vue, Svelte, Solid and React Native. Apache-2.0. | Your own components, actions and state stores, progressive rendering while the model streams, 36 ready-made shadcn components. | No catalogue and no actions to define: the only action is "send these words". Ships a Flutter renderer and no web renderer. |
| [Adaptive Cards](https://github.com/microsoft/AdaptiveCards) | Microsoft's card format, with renderers for JavaScript, .NET, Android, iOS and more, used in Teams and Outlook. MIT. | Mature, widely deployed, has inputs and several action types, a designer and a schema explorer. | Much smaller, and written for model output: text fields refuse markup and addresses, and there is no action that opens an address or submits data. |
| [MCP-UI / MCP Apps](https://github.com/MCP-UI-Org/mcp-ui) | UI delivered over the Model Context Protocol as HTML resources that a host shows in an iframe. Apache-2.0. | Any web UI at all, and a standard that MCP hosts implement. | No HTML at all, so there is no iframe to sandbox. Far less expressive. |

In short: safe-ui-blocks is for when you want a model to answer with a small, native-looking screen, and would rather have a short list of things it can do than a framework.

## Repository layout

```
fixtures/cases.json       shared test cases (made by packages/schema/scripts/make-fixtures.ts)
packages/schema/          TypeScript + Zod schema, parseView, view.schema.json
packages/flutter/         Flutter widget and the same checks in Dart
packages/flutter/example/ a small Flutter app to try the widget
```

## Related

[site-door](https://github.com/victor-studios/site-door) (let agents call your own backend safely); [safe-fetch-mcp](https://github.com/victor-studios/safe-fetch-mcp) (an MCP fetch server that refuses private addresses).

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md). A view that is accepted but should not be is a security bug: report it privately, as [SECURITY.md](SECURITY.md) describes.

## Licence

[MIT](LICENSE).

---

Built by [Victor Studios](https://github.com/victor-studios). Documentation: [victor-studios.github.io/open-source](https://victor-studios.github.io/open-source/packages/safe-ui-blocks).
