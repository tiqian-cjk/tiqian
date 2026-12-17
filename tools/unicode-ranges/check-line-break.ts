// Run after boring gen ts. Exercise the engine without the Chinese tailoring or layout policies.
import { readFileSync } from "node:fs";
import { Uax14LineBreakAnalyzer } from "../../engine-haxe/out/ts/gen/org/tiqian/linebreak/Uax14LineBreakAnalyzer.ts";

const analyzer = new Uax14LineBreakAnalyzer(false, true);
const data = readFileSync(new URL("../../engine-haxe/data/line-break-test.txt", import.meta.url), "utf8");
let count = 0;
let failures = 0;
for (const [index, line] of data.split("\n").entries()) {
  if (line.startsWith("#") || !line.trim()) continue;
  const tokens = line.trim().split(/\s+/);
  const expected: number[] = [];
  let source = "";
  for (const token of tokens) {
    if (token === "÷") expected.push(source.length);
    else if (token !== "×") source += String.fromCodePoint(parseInt(token, 16));
  }
  const decisions = analyzer.analyze(source);
  const actual = decisions.filter(d => d.kind.kind !== "Forbidden").map(d => d.index);
  if (expected.join() !== actual.join()) {
    if (++failures <= 15) console.error(index + 1, line, {expected, actual, rules: decisions.map(d => d.reason)});
  }
  count++;
}
console.log(count - failures, "of", count, "Unicode line break cases passed");
if (failures || count !== 19346) process.exitCode = 1;

// These two policy switches intentionally diverge from the default corpus.
for (const [text, chinese, strict, expected] of [
  ["a§", false, true, "Forbidden"], // AI resolves to AL
  ["a§", true, true, "Allowed"],    // AI resolves to ID
  ["中ぁ", true, true, "Forbidden"], // CJ resolves to NS
  ["中ぁ", true, false, "Allowed"],  // CJ resolves to ID
] as const) {
  const first = new Uax14LineBreakAnalyzer(chinese, strict).analyze(text)[0];
  if (first.index !== 1 || first.kind.kind !== expected) {
    console.error({text, chinese, strict, expected, first});
    process.exitCode = 1;
  }
}
