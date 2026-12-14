#!/usr/bin/env node
/**
 * Writes view.schema.json, a JSON Schema (draft 2020-12) of a view, for tools that take JSON Schema and not Zod:
 * structured-output settings of model APIs, editors, validators in other languages.
 *
 * JSON Schema cannot say everything the Zod schema says. The text rule (no markup, no script schemes, no addresses),
 * the https rule and the total size limit are not in it. Treat it as a guide for the producer, and always check what
 * comes back with `parseView`.
 *
 *   node scripts/make-json-schema.ts           write the file (needs zod 4)
 *   node scripts/make-json-schema.ts --check   exit 1 when the file is out of date
 */
import { readFileSync, writeFileSync } from "node:fs";
import * as zod from "zod";
import { VIEW_MAX_CHARS, View } from "../src/index.ts";

const toJSONSchema = (zod as { toJSONSchema?: (schema: unknown, options?: object) => Record<string, unknown> }).toJSONSchema;
if (!toJSONSchema) {
  console.log("zod 3 is installed; it cannot write JSON Schema. Skipped.");
  process.exit(0);
}

const schema = {
  $schema: "https://json-schema.org/draft/2020-12/schema",
  $id: "https://github.com/victor-studios/safe-ui-blocks/blob/main/packages/schema/view.schema.json",
  title: "safe-ui-blocks view",
  description: `A screen as data: a title and up to 30 blocks. Text fields hold plain words only (no markup, no script schemes, no web addresses); image and link addresses must be https; the whole view is at most ${VIEW_MAX_CHARS} characters of JSON. Those three rules are not expressed below: check them with parseView.`,
  ...toJSONSchema(View, { target: "draft-2020-12", unrepresentable: "any", io: "input" }),
};
schema.$schema = "https://json-schema.org/draft/2020-12/schema";

const file = new URL("../view.schema.json", import.meta.url);
const out = `${JSON.stringify(schema, null, 2)}\n`;
if (process.argv.includes("--check")) {
  if (readFileSync(file, "utf8") !== out) {
    console.error('view.schema.json is out of date. Run "npm run json-schema".');
    process.exit(1);
  }
  console.log("view.schema.json is up to date");
} else {
  writeFileSync(file, out);
  console.log(`view.schema.json written (${out.length} characters)`);
}
