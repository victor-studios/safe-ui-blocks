import { z } from "zod";

/**
 * safe-ui-blocks: a small, closed vocabulary of UI blocks that a language model (or any untrusted producer) may send,
 * and that a client may draw without trusting the sender.
 *
 * A view is data only: a title and a short list of blocks. Nothing in it is markup, a script, a style or a free-form
 * action. The only addresses allowed are https images and https links, and an action button only carries words to send
 * back as the person's own message. Every object is strict and every list and string has a size limit, so a view
 * cannot grow without bound.
 */

/**
 * Markup, script-capable schemes, and bare web addresses. None of them belongs in a text field.
 * - `<` followed by a letter, `/` or `!` (a tag, a closing tag, a comment or doctype);
 * - `javascript:` and `vbscript:` anywhere; `data:` and `file:` when something follows the colon directly
 *   ("data:text/html" is refused, the prose "Data: 12 rows" is not);
 * - `http://` and `https://`: addresses go in an image or link block, where they are checked.
 */
const UNSAFE = /<\s*\/?\s*[a-z!]|\b(?:javascript|vbscript):|\b(?:data|file):(?=\S)|\bhttps?:\/\//i;

/** True when a text field would be refused for holding markup, a script scheme or a web address. */
export function isUnsafeText(text: string): boolean {
  return UNSAFE.test(text);
}

const plain = (max: number) =>
  z
    .string()
    .trim()
    .min(1)
    .max(max)
    .refine((text) => !UNSAFE.test(text), "Plain words only: no markup, scripts or links.");

/** Up to 80 characters: labels, titles, chips. */
const Short = plain(80);
/** Up to 200 characters: list items, table cells, fact values. */
const Line = plain(200);
/** Up to 1,200 characters: a text block. */
const Paragraph = plain(1200);

/** True for an https address with no user name or password, at most 600 characters. */
export function isSafeUrl(url: string): boolean {
  // Written out in full, with nothing a lenient parser would have to repair: no spaces, control characters or backslashes.
  if (url.length > 600 || !/^https:\/\/(?!\/)[^\s\\]+$/i.test(url)) return false;
  for (let i = 0; i < url.length; i++) {
    const code = url.charCodeAt(i);
    if (code < 0x20 || code === 0x7f) return false;
  }
  try {
    const parsed = new URL(url);
    return parsed.protocol === "https:" && parsed.hostname !== "" && !parsed.username && !parsed.password;
  } catch {
    return false;
  }
}

const Https = z.string().trim().max(600).refine(isSafeUrl, "Only https addresses.");

const Heading = z.object({ block: z.literal("heading"), text: Short, sub: Short.optional() }).strict();
const Image = z.object({ block: z.literal("image"), url: Https, alt: Short.optional() }).strict();
const Gallery = z
  .object({
    block: z.literal("gallery"),
    images: z
      .array(z.object({ url: Https, alt: Short.optional() }).strict())
      .min(1)
      .max(12),
  })
  .strict();
const Text = z.object({ block: z.literal("text"), text: Paragraph }).strict();
const Facts = z
  .object({
    block: z.literal("facts"),
    rows: z
      .array(z.object({ label: Short, value: Line }).strict())
      .min(1)
      .max(20),
  })
  .strict();
/** `amount` is in the currency's minor unit (cents), so 1999 with "EUR" is 19.99 EUR. */
const Price = z
  .object({
    block: z.literal("price"),
    amount: z.number().int().min(0).max(1_000_000_000_000),
    currency: z.string().regex(/^[A-Z]{3}$/),
    note: Short.optional(),
  })
  .strict();
const Rating = z
  .object({
    block: z.literal("rating"),
    value: z.number().min(0).max(5),
    count: z.number().int().min(0).max(100_000_000).optional(),
  })
  .strict();
const Chips = z.object({ block: z.literal("chips"), items: z.array(Short).min(1).max(20) }).strict();
const List = z.object({ block: z.literal("list"), items: z.array(Line).min(1).max(30), ordered: z.boolean().optional() }).strict();
const Table = z
  .object({
    block: z.literal("table"),
    columns: z.array(Short).min(1).max(6),
    rows: z.array(z.array(Line).max(6)).min(1).max(40),
  })
  .strict();
const Chart = z
  .object({
    block: z.literal("chart"),
    kind: z.enum(["bars", "line"]),
    title: Short.optional(),
    points: z
      .array(z.object({ label: Short, value: z.number().finite() }).strict())
      .min(1)
      .max(60),
  })
  .strict();
const MapPin = z
  .object({
    block: z.literal("map"),
    label: Short,
    lat: z.number().min(-90).max(90),
    lng: z.number().min(-180).max(180),
  })
  .strict();
const Timeline = z
  .object({
    block: z.literal("timeline"),
    events: z
      .array(z.object({ when: Short, what: Line }).strict())
      .min(1)
      .max(30),
  })
  .strict();
const Steps = z.object({ block: z.literal("steps"), steps: z.array(Line).min(1).max(30) }).strict();
const Progress = z
  .object({
    block: z.literal("progress"),
    label: Short,
    value: z.number().min(0).max(1_000_000),
    of: z.number().positive().max(1_000_000),
  })
  .strict();
const Link = z.object({ block: z.literal("link"), label: Short, url: Https }).strict();
/** A tap that sends `ask` back as the person's own message. It never runs anything by itself. */
const Action = z.object({ block: z.literal("action"), label: Short, ask: plain(300) }).strict();

/** Blocks that may sit inside a grid. A grid holds no grid, so a layout is never deeper than two levels. */
export const LeafBlock = z.discriminatedUnion("block", [Heading, Image, Gallery, Text, Facts, Price, Rating, Chips, List, Table, Chart, MapPin, Timeline, Steps, Progress, Link, Action]);
export type LeafBlock = z.infer<typeof LeafBlock>;

const Grid = z
  .object({
    block: z.literal("grid"),
    columns: z.number().int().min(1).max(4).optional(),
    cells: z.array(LeafBlock).min(1).max(12),
  })
  .strict();

/** Any block: a leaf block or a grid of leaf blocks. */
export const Block = z.union([LeafBlock, Grid]);
export type Block = z.infer<typeof Block>;

/** Every value `block` can take. */
export const BLOCK_TYPES = ["heading", "image", "gallery", "text", "facts", "price", "rating", "chips", "list", "table", "chart", "map", "timeline", "steps", "progress", "link", "action", "grid"] as const;
export type BlockType = (typeof BLOCK_TYPES)[number];

/** The most blocks one view may hold at the top level. */
export const VIEW_MAX_BLOCKS = 30;
/** The most characters one view may take as JSON. */
export const VIEW_MAX_CHARS = 30_000;

/** A whole screen: a title and its blocks. */
export const View = z
  .object({ title: Short, blocks: z.array(Block).min(1).max(VIEW_MAX_BLOCKS) })
  .strict()
  .refine((view) => JSON.stringify(view).length <= VIEW_MAX_CHARS, "This view is too large.");
export type View = z.infer<typeof View>;

export type ParseResult = { ok: true; view: View } | { ok: false; errors: string[] };

/**
 * Checks untrusted input. Give it a parsed value, or the JSON text itself. It never throws:
 * a view that fails comes back as a list of plain sentences, each starting with where the problem is.
 */
export function parseView(input: unknown): ParseResult {
  let value = input;
  if (typeof input === "string") {
    if (input.length > VIEW_MAX_CHARS * 2) return { ok: false, errors: ["view: This view is too large."] };
    try {
      value = JSON.parse(input);
    } catch {
      return { ok: false, errors: ["view: Not valid JSON."] };
    }
  }
  const result = View.safeParse(value);
  if (result.success) return { ok: true, view: result.data };
  return { ok: false, errors: result.error.issues.map((issue) => `${issue.path.length > 0 ? issue.path.join(".") : "view"}: ${issue.message}`) };
}

const FIELD_WORDS = new Set(["label", "value", "key", "field", "name", "title", "detail", "details", "text", "item", "data", "info", "type", "description", "content", "val", "k", "v"]);

/**
 * Whether a table's column names are real headings a person should see. A model that turns data into a table often
 * names the columns after its fields ("label", "value", "unit_price", "col1"). Those should not be drawn as headings.
 * False when every column is a generic field word or reads like code (snake_case, camelCase, col1).
 */
export function headingsShown(columns: readonly string[] | undefined): boolean {
  if (!columns?.length) return false;
  return !columns.every((column) => {
    const c = column.trim();
    return !c || FIELD_WORDS.has(c.toLowerCase()) || /^[a-z]+(?:_[a-z0-9]+)+$/.test(c) || /^[a-z]+[A-Z][A-Za-z0-9]*$/.test(c) || /^(?:col|column|field)_?\d+$/i.test(c);
  });
}
