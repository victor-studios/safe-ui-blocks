#!/usr/bin/env node
/**
 * Writes fixtures/cases.json: views that must be accepted and views that must be refused, each with a name.
 * The TypeScript schema and the Dart validator are both tested against this one file, so they cannot drift apart.
 * This script does not import the schema: what is valid is written down here by hand.
 *
 *   node scripts/make-fixtures.ts           write the file
 *   node scripts/make-fixtures.ts --check   exit 1 when the file is out of date
 */
import { readFileSync, writeFileSync } from "node:fs";

type Json = null | boolean | number | string | Json[] | { [key: string]: Json };
interface Case {
  name: string;
  valid: boolean;
  view: Json;
}

const cases: Case[] = [];
const names = new Set<string>();
function add(valid: boolean, name: string, view: Json): void {
  if (names.has(name)) throw new Error(`Two cases are called "${name}"`);
  names.add(name);
  cases.push({ name, valid, view });
}
const ok = (name: string, view: Json) => add(true, name, view);
const bad = (name: string, view: Json) => add(false, name, view);
/** A view holding one block. */
const one = (block: Json): Json => ({ title: "Example", blocks: [block] });
const text = (words: string): Json => ({ block: "text", text: words });
const IMG = "https://example.com/a.png";

const everyLeaf: Json[] = [
  { block: "heading", text: "Trail shoes", sub: "Example Shop" },
  { block: "image", url: "https://example.com/shoe.jpg", alt: "A grey trail shoe" },
  { block: "gallery", images: [{ url: "https://example.com/1.jpg", alt: "Side" }, { url: "https://example.com/2.jpg" }] },
  { block: "text", text: "Light shoes for rocky paths. Made-up product, for illustration only." },
  { block: "facts", rows: [{ label: "Weight", value: "280 g" }, { label: "Drop", value: "6 mm" }] },
  { block: "price", amount: 1999, currency: "EUR", note: "example price" },
  { block: "rating", value: 4.5, count: 12 },
  { block: "chips", items: ["Trail", "Waterproof"] },
  { block: "list", items: ["Rinse after use", "Dry away from heat"], ordered: false },
  { block: "table", columns: ["Size", "Length"], rows: [["42", "27 cm"], ["43", "27.5 cm"]] },
  { block: "chart", kind: "bars", title: "Example data", points: [{ label: "Mon", value: 3 }, { label: "Tue", value: -1.5 }] },
  { block: "map", label: "Example Shop", lat: 46.05, lng: 14.5 },
  { block: "timeline", events: [{ when: "Day 1", what: "Order placed" }, { when: "Day 3", what: "Order delivered" }] },
  { block: "steps", steps: ["Open the box", "Try them on"] },
  { block: "progress", label: "Steps today", value: 4200, of: 10000 },
  { block: "link", label: "Size guide", url: "https://example.com/sizes" },
  { block: "action", label: "Show other colours", ask: "Show me this shoe in other colours" },
];

// ---- accepted ----
ok("smallest view", one(text("Hello.")));
ok("every leaf block", { title: "Every block", blocks: everyLeaf });
ok("grid of leaf blocks", one({ block: "grid", columns: 2, cells: everyLeaf.slice(0, 12) }));
ok("grid without a column count", one({ block: "grid", cells: [text("One"), text("Two")] }));
ok("thirty blocks, the most allowed", { title: "Full", blocks: Array.from({ length: 30 }, (_, i) => text(`Block ${i + 1}`)) });
ok("title of exactly 80 characters", { title: "t".repeat(80), blocks: [text("Hello.")] });
ok("text of exactly 1200 characters", one(text("w".repeat(1200))));
ok("text with spaces around it", { title: "  Example  ", blocks: [text("  Hello.  ")] });
ok("text in several scripts", one(text("Dobrodošli. 你好. مرحبا. Ünïcödé.")));
ok("prose that uses the words data and file before a colon", one(text("Data: 12 rows. File: the March report.")));
ok("less-than before a digit", one(text("Use when 5 < 10 and 3 > 2.")));
ok("ampersands and quotes are just characters", one(text('Tom & Jerry said "hello" & left.')));
ok("price of zero", one({ block: "price", amount: 0, currency: "USD" }));
ok("rating at both ends", { title: "Example", blocks: [{ block: "rating", value: 0 }, { block: "rating", value: 5, count: 0 }] });
ok("chart with a line and negative values", one({ block: "chart", kind: "line", points: [{ label: "A", value: -5 }, { label: "B", value: 0 }, { label: "C", value: 2.5 }] }));
ok("progress past its total", one({ block: "progress", label: "Sold", value: 120, of: 100 }));
ok("table with short rows", one({ block: "table", columns: ["A", "B", "C"], rows: [["1"], [], ["1", "2", "3"]] }));
ok("table at its limits", one({ block: "table", columns: ["A", "B", "C", "D", "E", "F"], rows: Array.from({ length: 40 }, () => ["1", "2", "3", "4", "5", "6"]) }));
ok("map at the corners", { title: "Example", blocks: [{ block: "map", label: "South-west", lat: -90, lng: -180 }, { block: "map", label: "North-east", lat: 90, lng: 180 }] });
ok("https address with a port, a path and a query", one({ block: "link", label: "Open", url: "https://shop.example.com:8443/a/b?x=1&y=2#top" }));
ok("https address written in capitals", one({ block: "image", url: "HTTPS://EXAMPLE.COM/A.PNG" }));
ok("https address with the highest port", one({ block: "link", label: "Open", url: "https://example.com:65535/" }));
ok("https address with an IPv4 host", one({ block: "link", label: "Open", url: "https://203.0.113.7/a" }));
ok("https address with an international host", one({ block: "link", label: "Open", url: "https://xn--e1afmkfd.xn--p1ai/a" }));
ok("address of exactly 600 characters", one({ block: "image", url: `https://example.com/${"a".repeat(580)}` }));
ok("action that asks in 300 characters", one({ block: "action", label: "More", ask: "a".repeat(300) }));

// ---- refused: shape ----
bad("null", null);
bad("a list", [text("Hello.")]);
bad("a string", "Example");
bad("a number", 7);
bad("no title", { blocks: [text("Hello.")] });
bad("no blocks", { title: "Example" });
bad("empty blocks", { title: "Example", blocks: [] });
bad("thirty-one blocks", { title: "Full", blocks: Array.from({ length: 31 }, () => text("Block")) });
bad("blocks is an object", { title: "Example", blocks: { block: "text", text: "Hello." } });
bad("title is a number", { title: 5, blocks: [text("Hello.")] });
bad("extra key on the view", { title: "Example", blocks: [text("Hello.")], style: "color:red" });
bad("extra key on a block", one({ block: "text", text: "Hello.", onclick: "run()" }));
bad("extra key inside a gallery image", one({ block: "gallery", images: [{ url: IMG, href: "https://example.com/" }] }));
bad("unknown block", one({ block: "html", html: "Hello." }));
bad("block with no type", one({ text: "Hello." }));
bad("block is a string", one("Hello."));
bad("block is null", one(null));
bad("a view larger than 30,000 characters", { title: "Big", blocks: Array.from({ length: 30 }, () => text("w".repeat(1200))) });

// ---- refused: text ----
bad("empty title", { title: "", blocks: [text("Hello.")] });
bad("title of spaces only", { title: "   ", blocks: [text("Hello.")] });
bad("title of 81 characters", { title: "t".repeat(81), blocks: [text("Hello.")] });
bad("text of 1201 characters", one(text("w".repeat(1201))));
bad("empty text", one(text("")));
bad("html tag in text", one(text("Hello <b>world</b>.")));
bad("script tag in text", one(text("<script>alert(1)</script>")));
bad("script tag with spaces", one(text("< script >alert(1)")));
bad("closing tag only", one(text("Hello </div>")));
bad("html comment", one(text("Hello <!-- hidden -->")));
bad("image tag in a heading", one({ block: "heading", text: "<img src=x onerror=alert(1)>" }));
bad("tag in a table cell", one({ block: "table", columns: ["A"], rows: [["<i>x</i>"]] }));
bad("tag in a chip", one({ block: "chips", items: ["<u>new</u>"] }));
bad("tag in a fact value", one({ block: "facts", rows: [{ label: "Note", value: "<a href=x>x</a>" }] }));
bad("less-than before a letter", one(text("if a <b then stop")));
bad("javascript scheme in text", one(text("javascript:alert(1)")));
bad("javascript scheme in capitals", one(text("JaVaScRiPt:alert(1)")));
bad("javascript scheme followed by a space", one(text("javascript: alert(1)")));
bad("vbscript scheme in text", one(text("vbscript:msgbox(1)")));
bad("data scheme in text", one(text("data:text/html,hello")));
bad("file scheme in text", one(text("open file:///etc/hosts")));
bad("http address in text", one(text("See http://example.com for more")));
bad("https address in text", one(text("See https://example.com for more")));
bad("https address in an action's words", one({ block: "action", label: "Go", ask: "Open https://example.com/login" }));
bad("https address in a link label", one({ block: "link", label: "https://example.com", url: "https://example.org/" }));
bad("action that asks in 301 characters", one({ block: "action", label: "More", ask: "a".repeat(301) }));
bad("action with an address", one({ block: "action", label: "Go", ask: "Go on", url: "https://example.com/" }));

// ---- refused: addresses ----
for (const [name, url] of [
  ["http image", "http://example.com/a.png"],
  ["javascript image", "javascript:alert(1)"],
  ["data image", "data:image/png;base64,AAAA"],
  ["file image", "file:///etc/hosts"],
  ["relative image", "/images/a.png"],
  ["protocol-relative image", "//example.com/a.png"],
  ["image address with a user name and password", "https://user:pass@example.com/a.png"],
  ["image address with a user name", "https://user@example.com/a.png"],
  ["image address with no host", "https://"],
  ["image address with one slash", "https:/example.com/a.png"],
  ["image address with no slashes", "https:example.com/a.png"],
  ["image address with a backslash", "https://example.com\\@evil.example/a.png"],
  ["image address with a space", "https://example.com/a b.png"],
  ["image address with a line break", "https://example.com/a\n.png"],
  ["image address of 601 characters", `https://example.com/${"a".repeat(581)}`],
  ["empty image address", ""],
  ["image address with three slashes", "https:///example.com/a.png"],
  ["image address with a port above 65535", "https://example.com:65536/a.png"],
  ["image address with a huge port", "https://example.com:99999999999999999999/a.png"],
  ["image address with a less-than sign in the host", "https://ex<ample.com/a.png"],
  ["image address with a caret in the host", "https://ex^ample.com/a.png"],
  ["image address with a bar in the host", "https://ex|ample.com/a.png"],
  ["image address with a stray percent sign in the host", "https://ex%ample.com/a.png"],
  ["image address with an encoded less-than sign in the host", "https://ex%3Cample.com/a.png"],
  ["image address with an IPv4 number out of range", "https://256.256.256.256/a.png"],
  ["image address with five IPv4 parts", "https://1.2.3.4.5/a.png"],
  ["image address with an IPv6 zone", "https://[fe80::1%25eth0]/a.png"],
] as const) {
  bad(name, one({ block: "image", url }));
}
bad("ftp link", one({ block: "link", label: "Files", url: "ftp://example.com/" }));
bad("mailto link", one({ block: "link", label: "Write", url: "mailto:someone@example.com" }));
bad("tel link", one({ block: "link", label: "Call", url: "tel:+10000000000" }));
bad("app link", one({ block: "link", label: "Open", url: "myapp://open/settings" }));
bad("http image inside a gallery", one({ block: "gallery", images: [{ url: IMG }, { url: "http://example.com/b.png" }] }));
bad("address that is a number", one({ block: "image", url: 5 }));

// ---- refused: numbers and limits ----
bad("negative price", one({ block: "price", amount: -1, currency: "EUR" }));
bad("price with a fraction", one({ block: "price", amount: 19.99, currency: "EUR" }));
bad("price as text", one({ block: "price", amount: "1999", currency: "EUR" }));
bad("currency in lower case", one({ block: "price", amount: 1999, currency: "eur" }));
bad("currency of four letters", one({ block: "price", amount: 1999, currency: "EURO" }));
bad("currency symbol", one({ block: "price", amount: 1999, currency: "$" }));
bad("rating above five", one({ block: "rating", value: 5.1 }));
bad("rating below zero", one({ block: "rating", value: -0.5 }));
bad("rating count with a fraction", one({ block: "rating", value: 4, count: 1.5 }));
bad("twenty-one chips", one({ block: "chips", items: Array.from({ length: 21 }, (_, i) => `Chip ${i}`) }));
bad("no chips", one({ block: "chips", items: [] }));
bad("thirty-one list items", one({ block: "list", items: Array.from({ length: 31 }, () => "Item") }));
bad("list item that is a number", one({ block: "list", items: ["One", 2] }));
bad("ordered is a word", one({ block: "list", items: ["One"], ordered: "yes" }));
bad("seven table columns", one({ block: "table", columns: ["A", "B", "C", "D", "E", "F", "G"], rows: [["1"]] }));
bad("table row with seven cells", one({ block: "table", columns: ["A"], rows: [["1", "2", "3", "4", "5", "6", "7"]] }));
bad("forty-one table rows", one({ block: "table", columns: ["A"], rows: Array.from({ length: 41 }, () => ["1"]) }));
bad("table cell that is a number", one({ block: "table", columns: ["A"], rows: [[1]] }));
bad("table with no rows", one({ block: "table", columns: ["A"], rows: [] }));
bad("pie chart", one({ block: "chart", kind: "pie", points: [{ label: "A", value: 1 }] }));
bad("sixty-one chart points", one({ block: "chart", kind: "bars", points: Array.from({ length: 61 }, (_, i) => ({ label: `P${i}`, value: i })) }));
bad("chart value as text", one({ block: "chart", kind: "bars", points: [{ label: "A", value: "1" }] }));
bad("chart value that is null", one({ block: "chart", kind: "bars", points: [{ label: "A", value: null }] }));
bad("latitude above ninety", one({ block: "map", label: "Nowhere", lat: 90.1, lng: 0 }));
bad("longitude below minus 180", one({ block: "map", label: "Nowhere", lat: 0, lng: -180.5 }));
bad("progress out of zero", one({ block: "progress", label: "Done", value: 1, of: 0 }));
bad("negative progress", one({ block: "progress", label: "Done", value: -1, of: 10 }));
bad("thirty-one timeline events", one({ block: "timeline", events: Array.from({ length: 31 }, () => ({ when: "Day", what: "Thing" })) }));
bad("thirty-one steps", one({ block: "steps", steps: Array.from({ length: 31 }, () => "Step") }));
bad("thirteen gallery images", one({ block: "gallery", images: Array.from({ length: 13 }, () => ({ url: IMG })) }));
bad("twenty-one facts", one({ block: "facts", rows: Array.from({ length: 21 }, () => ({ label: "A", value: "B" })) }));
bad("fact value of 201 characters", one({ block: "facts", rows: [{ label: "A", value: "v".repeat(201) }] }));

// ---- refused: grids ----
bad("grid inside a grid", one({ block: "grid", cells: [{ block: "grid", cells: [text("Deep")] }] }));
bad("grid with five columns", one({ block: "grid", columns: 5, cells: [text("One")] }));
bad("grid with no columns", one({ block: "grid", columns: 0, cells: [text("One")] }));
bad("grid with two and a half columns", one({ block: "grid", columns: 2.5, cells: [text("One")] }));
bad("grid with thirteen cells", one({ block: "grid", cells: Array.from({ length: 13 }, () => text("Cell")) }));
bad("grid with no cells", one({ block: "grid", cells: [] }));
bad("grid holding an unknown block", one({ block: "grid", cells: [{ block: "iframe", url: "https://example.com/" }] }));
bad("grid holding a bad address", one({ block: "grid", cells: [{ block: "image", url: "http://example.com/a.png" }] }));

const file = new URL("../../../fixtures/cases.json", import.meta.url);
const out = `${JSON.stringify({ about: "Shared test cases for safe-ui-blocks. Made by packages/schema/scripts/make-fixtures.ts; do not edit by hand.", cases }, null, 1)}\n`;
if (process.argv.includes("--check")) {
  if (readFileSync(file, "utf8") !== out) {
    console.error('fixtures/cases.json is out of date. Run "npm run fixtures" in packages/schema.');
    process.exit(1);
  }
  console.log("fixtures/cases.json is up to date");
} else {
  writeFileSync(file, out);
  console.log(`${cases.filter((c) => c.valid).length} accepted and ${cases.filter((c) => !c.valid).length} refused cases written`);
}
