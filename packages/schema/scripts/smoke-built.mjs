// Loads the built package the way a user would. Run after `npm run build`.
import assert from "node:assert/strict";

const pkg = await import("../dist/index.js");
const good = pkg.parseView({ title: "Example", blocks: [{ block: "text", text: "Hello." }] });
const bad = pkg.parseView({ title: "Example", blocks: [{ block: "image", url: "http://example.com/a.png" }] });
assert.equal(good.ok, true);
assert.deepEqual(bad, { ok: false, errors: ["blocks.0.url: Only https addresses."] });
assert.equal(pkg.BLOCK_TYPES.length, 18);
console.log(`built package ok on Node ${process.versions.node}`);
