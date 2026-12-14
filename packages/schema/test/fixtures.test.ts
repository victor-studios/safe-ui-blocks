import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { BLOCK_TYPES, parseView } from "../src/index.ts";

interface Case {
  name: string;
  valid: boolean;
  view: unknown;
}
const { cases } = JSON.parse(readFileSync(new URL("../../../fixtures/cases.json", import.meta.url), "utf8")) as { cases: Case[] };

test("fixtures: there are plenty of both kinds", () => {
  assert.ok(cases.filter((c) => c.valid).length >= 20);
  assert.ok(cases.filter((c) => !c.valid).length >= 100);
});

for (const c of cases) {
  test(`fixtures: ${c.valid ? "accepts" : "refuses"} ${c.name}`, () => {
    const result = parseView(c.view);
    assert.equal(result.ok, c.valid, result.ok ? "accepted" : result.errors.join("; "));
    if (!result.ok) {
      assert.ok(result.errors.length > 0);
      for (const line of result.errors) assert.match(line, /^[\w.]+: ./);
    }
    // The same answer when the view arrives as JSON text.
    assert.equal(parseView(JSON.stringify(c.view)).ok, c.valid);
  });
}

test("fixtures: the accepted cases use every block type", () => {
  const seen = new Set<string>();
  const walk = (value: unknown): void => {
    if (Array.isArray(value)) value.forEach(walk);
    else if (value && typeof value === "object") {
      const block = (value as { block?: unknown }).block;
      if (typeof block === "string") seen.add(block);
      Object.values(value).forEach(walk);
    }
  };
  for (const c of cases) if (c.valid) walk(c.view);
  assert.deepEqual([...seen].sort(), [...BLOCK_TYPES].sort());
});
