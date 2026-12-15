import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { BLOCK_TYPES, Block, LeafBlock, VIEW_MAX_BLOCKS, VIEW_MAX_CHARS, View, headingsShown, isSafeUrl, isUnsafeText, parseView } from "../src/index.ts";
import type { View as ViewType } from "../src/index.ts";

test("parseView: returns the view with text trimmed", () => {
  const result = parseView({ title: "  Example  ", blocks: [{ block: "text", text: "  Hello.  " }] });
  assert.deepEqual(result, { ok: true, view: { title: "Example", blocks: [{ block: "text", text: "Hello." }] } });
});

test("parseView: never throws, whatever it is given", () => {
  for (const input of [undefined, null, 0, Number.NaN, "", "{", "not json", "[]", [], {}, () => 1, Symbol("x"), 10n, new Date(), "x".repeat(100_000)]) {
    const result = parseView(input);
    assert.equal(result.ok, false);
  }
  assert.deepEqual(parseView("{"), { ok: false, errors: ["view: Not valid JSON."] });
  assert.deepEqual(parseView("x".repeat(100_000)), { ok: false, errors: ["view: This view is too large."] });
});

test("parseView: says where each problem is", () => {
  const result = parseView({ title: "Example", blocks: [{ block: "text", text: "fine" }, { block: "image", url: "http://example.com/a.png" }] });
  assert.equal(result.ok, false);
  if (!result.ok) assert.deepEqual(result.errors, ["blocks.1.url: Only https addresses."]);
  const markup = parseView({ title: "<b>Example</b>", blocks: [{ block: "text", text: "fine" }] });
  if (!markup.ok) assert.deepEqual(markup.errors, ["title: Plain words only: no markup, scripts or links."]);
  const big = parseView({ title: "Big", blocks: Array.from({ length: 30 }, () => ({ block: "text", text: "w".repeat(1200) })) });
  if (!big.ok) assert.deepEqual(big.errors, ["view: This view is too large."]);
});

test("parseView: a __proto__ key sent as JSON is an extra key, and nothing is polluted", () => {
  const sent = JSON.parse('{"title":"Example","blocks":[{"block":"text","text":"Hello."}],"__proto__":{"polluted":true}}');
  assert.equal(parseView(sent).ok, false);
  assert.equal(({} as Record<string, unknown>).polluted, undefined);
  const inBlock = '{"title":"Example","blocks":[{"block":"text","text":"Hello.","constructor":{"prototype":{"polluted":true}}}]}';
  assert.equal(parseView(inBlock).ok, false);
  assert.equal(({} as Record<string, unknown>).polluted, undefined);
});

test("View: the limits are the exported numbers", () => {
  const text = { block: "text", text: "Hello." };
  assert.equal(View.safeParse({ title: "Example", blocks: Array.from({ length: VIEW_MAX_BLOCKS }, () => text) }).success, true);
  assert.equal(View.safeParse({ title: "Example", blocks: Array.from({ length: VIEW_MAX_BLOCKS + 1 }, () => text) }).success, false);
  assert.equal(VIEW_MAX_CHARS, 30_000);
});

test("Block and LeafBlock: a grid is a block but not a leaf", () => {
  const grid = { block: "grid", cells: [{ block: "text", text: "Hello." }] };
  assert.equal(Block.safeParse(grid).success, true);
  assert.equal(LeafBlock.safeParse(grid).success, false);
  assert.equal(BLOCK_TYPES.length, 18);
  assert.equal(new Set(BLOCK_TYPES).size, 18);
});

test("types: an inferred view is an ordinary object you can switch on", () => {
  const view: ViewType = { title: "Example", blocks: [{ block: "price", amount: 1999, currency: "EUR" }] };
  const first = view.blocks[0];
  assert.ok(first);
  const label = first.block === "price" ? `${first.amount / 100} ${first.currency}` : first.block;
  assert.equal(label, "19.99 EUR");
});

test("isSafeUrl: https only, written out in full, no credentials", () => {
  for (const url of ["https://example.com", "https://example.com/a?b=c#d", "https://sub.example.co.uk:8443/", "HTTPS://EXAMPLE.COM/", "https://example.com:65535/", "https://203.0.113.7/a", "https://exämple.com/", "https://0x7f.1/"]) assert.equal(isSafeUrl(url), true, url);
  for (const url of ["", "example.com", "http://example.com", "https://", "https:/example.com", "https:example.com", "//example.com", "https://user@example.com", "https://a:b@example.com", "https://example.com/a b", "https://exa\tmple.com", "https://example.com/\u0000", "https://example.com/\u007f", "https://example.com\\a", "https:///example.com", "https://example.com:65536", "https://ex<ample.com", "https://ex^ample.com", "https://ex%ample.com", "https://256.256.256.256", "https://1.2.3.4.5", "https://[fe80::1%25eth0]", " https://example.com", "javascript:alert(1)", `https://example.com/${"a".repeat(600)}`])
    assert.equal(isSafeUrl(url), false, url);
});

test("isUnsafeText: markup, script schemes and addresses, but not ordinary prose", () => {
  for (const text of ["<b>", "</p>", "<!doctype html>", "< img", "javascript:x", "JAVASCRIPT:x", "javascript: x", "vbscript:x", "data:text/html", "file:///x", "go to http://example.com", "https://example.com"]) assert.equal(isUnsafeText(text), true, text);
  for (const text of ["Hello.", "5 < 10", "a > b", "x <3", "Data: 12 rows", "File: report", "the data: section", "metadata:yes", "Tom & Jerry", "https is a protocol", "50% off", "{braces} [and] (parens)", "back`tick"]) assert.equal(isUnsafeText(text), false, text);
});

test("headingsShown: hides column names that are field names", () => {
  assert.equal(headingsShown(["Size", "Length"]), true);
  assert.equal(headingsShown(["Name", "Price in EUR"]), true, "one real heading is enough");
  assert.equal(headingsShown(["label", "value"]), false);
  assert.equal(headingsShown(["Label", " VALUE "]), false);
  assert.equal(headingsShown(["unit_price", "createdAt", "col1", "Column_2", "field3"]), false);
  assert.equal(headingsShown([]), false);
  assert.equal(headingsShown(undefined), false);
  assert.equal(headingsShown(["", " "]), false);
});

test("view.schema.json: lists every block and forbids extra keys", () => {
  const schema = readFileSync(new URL("../view.schema.json", import.meta.url), "utf8");
  for (const type of BLOCK_TYPES) assert.ok(schema.includes(`"const": "${type}"`), type);
  const parsed = JSON.parse(schema) as { additionalProperties?: boolean; properties: { blocks: { maxItems: number } } };
  assert.equal(parsed.additionalProperties, false);
  assert.equal(parsed.properties.blocks.maxItems, VIEW_MAX_BLOCKS);
});

test("package: no install scripts, and zod is a peer, not a dependency", () => {
  const pkg = JSON.parse(readFileSync(new URL("../package.json", import.meta.url), "utf8")) as { scripts: Record<string, string>; dependencies?: object; peerDependencies: Record<string, string> };
  for (const hook of ["preinstall", "install", "postinstall", "prepare"]) assert.equal(pkg.scripts[hook], undefined, hook);
  assert.equal(pkg.dependencies, undefined);
  assert.ok(pkg.peerDependencies.zod);
});
