# @victor-studios/safe-ui-blocks

The schema of [safe-ui-blocks](https://github.com/victor-studios/safe-ui-blocks): a closed, size-limited set of UI blocks that a language model may send as JSON and a client may draw without trusting it. TypeScript, ESM, types included. [Zod](https://zod.dev) is a peer dependency (3.23.8 or later, or 4).

```ts
import { parseView } from "@victor-studios/safe-ui-blocks";

const result = parseView(modelOutput); // a parsed value, or JSON text
if (result.ok) send(result.view);
else console.warn(result.errors); // ["blocks.0.url: Only https addresses."]
```

## API

| Export | What it is |
| --- | --- |
| `parseView(input)` | Checks a value or JSON text. Returns `{ ok: true, view }` or `{ ok: false, errors }`. Never throws. |
| `View`, `Block`, `LeafBlock` | The Zod schemas, and the types of the same names. |
| `BLOCK_TYPES` | The 18 block names. |
| `VIEW_MAX_BLOCKS`, `VIEW_MAX_CHARS` | 30 blocks, 30,000 characters of JSON. |
| `isSafeUrl(url)` | The https rule used for images and links. |
| `isUnsafeText(text)` | The rule that refuses markup, script schemes and web addresses in text. |
| `headingsShown(columns)` | Whether a table's column names are real headings, or field names such as `label` and `col1` that a renderer should not draw. |
| `@victor-studios/safe-ui-blocks/view.schema.json` | JSON Schema (draft 2020-12) of a view, for model APIs that take one. It cannot express the text rule, the https rule or the total size: always check the result with `parseView`. |

## Asking a model for a view

Give the model the JSON Schema where the API accepts one, or describe the blocks in the prompt, and check whatever comes back:

```ts
import schema from "@victor-studios/safe-ui-blocks/view.schema.json" with { type: "json" };
// pass `schema` as the structured-output or tool-input schema of your model call, then:
const result = parseView(text);
if (!result.ok) retryWith(result.errors); // the errors are plain sentences a model can act on
```

What the schema stops, what it does not, and how it compares with A2UI, json-render and Adaptive Cards: see the [main README](https://github.com/victor-studios/safe-ui-blocks#readme).

Licence: MIT.
