// Generates the engine unicode_tables.rs from the Unicode
// property classes of this Node's regex engine. The plain-text issue checks of
// the snapshot orchestration read \p{Extended_Pictographic}, \p{Cf},
// \p{Script=Han} and \p{Script=Common}. Prepared DOM also reads
// \p{Script=Latin} for shaping boundaries. Regenerate after a Node Unicode
// upgrade and review the diff against the js oracle.
//
// node scripts/generate-unicode-tables.ts (from platforms/web/server/precompute/engine)

import { writeFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here: string = dirname(fileURLToPath(import.meta.url));
const MAX_CODE_POINT: number = 0x10ffff;

function rangesOf(predicate: (point: string) => boolean): [number, number][] {
  const ranges: [number, number][] = [];
  let start: number = -1;
  for (let point: number = 0; point <= MAX_CODE_POINT; point += 1) {
    const hit: boolean = predicate(String.fromCodePoint(point));
    if (hit && start < 0) start = point;
    if (!hit && start >= 0) {
      ranges.push([start, point - 1]);
      start = -1;
    }
  }
  if (start >= 0) ranges.push([start, MAX_CODE_POINT]);
  return ranges;
}

const EXTENDED_PICTOGRAPHIC: RegExp = /\p{Extended_Pictographic}/u;
const FORMAT: RegExp = /\p{Cf}/u;
const SCRIPT_HAN: RegExp = /\p{Script=Han}/u;
const SCRIPT_COMMON: RegExp = /\p{Script=Common}/u;
const SCRIPT_LATIN: RegExp = /\p{Script=Latin}/u;

function emit(name: string, source: string, ranges: [number, number][]): string {
  const lines: string[] = [
    `/// ${source}`,
    `pub static ${name}: &[(u32, u32)] = &[`,
  ];
  for (const [low, high] of ranges) {
    lines.push(`    (0x${low.toString(16)}, 0x${high.toString(16)}),`);
  }
  lines.push("];");
  return lines.join("\n");
}

const body: string = [
  "//! Generated Unicode range tables for precompute. DO NOT",
  "//! EDIT: regenerate with scripts/generate-unicode-tables.ts, which reads",
  "//! the property classes of the Node build that runs it.",
  "",
  emit(
    "EXTENDED_PICTOGRAPHIC",
    "The \\\\p{Extended_Pictographic} class.",
    rangesOf((point: string): boolean => EXTENDED_PICTOGRAPHIC.test(point)),
  ),
  "",
  emit(
    "FORMAT_CHARACTERS",
    "The \\\\p{Cf} class.",
    rangesOf((point: string): boolean => FORMAT.test(point)),
  ),
  "",
  emit(
    "SCRIPT_HAN",
    "The \\\\p{Script=Han} class.",
    rangesOf((point: string): boolean => SCRIPT_HAN.test(point)),
  ),
  "",
  emit(
    "SCRIPT_COMMON",
    "The \\\\p{Script=Common} class.",
    rangesOf((point: string): boolean => SCRIPT_COMMON.test(point)),
  ),
  "",
  emit(
    "SCRIPT_LATIN",
    "The \\\\p{Script=Latin} class.",
    rangesOf((point: string): boolean => SCRIPT_LATIN.test(point)),
  ),
  "",
  "/// True when `point` falls inside one of the table's ranges.",
  "pub fn table_contains(table: &[(u32, u32)], point: u32) -> bool {",
  "    table",
  "        .binary_search_by(|&(low, high)| {",
  "            if point < low {",
  "                std::cmp::Ordering::Greater",
  "            } else if point > high {",
  "                std::cmp::Ordering::Less",
  "            } else {",
  "                std::cmp::Ordering::Equal",
  "            }",
  "        })",
  "        .is_ok()",
  "}",
  "",
].join("\n");

const outPath: string = resolve(here, "../src/unicode_tables.rs");
writeFileSync(outPath, body);
process.stdout.write(
  `unicode tables: ${outPath} (pictographic, format, han, common, latin)\n`,
);
