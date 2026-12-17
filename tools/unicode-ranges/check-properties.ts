// Run after boring gen ts. Use the original ranges as an independent, dense reference.
import { readFileSync } from "node:fs";
import { UnicodeGraphemeBreakData } from "../../engine-haxe/out/ts/gen/org/tiqian/core/UnicodeGraphemeBreakData.ts";
import { UnicodeProperties } from "../../engine-haxe/out/ts/gen/org/tiqian/core/UnicodeProperties.ts";
import { UnicodeFontScriptClass } from "../../engine-haxe/out/ts/gen/org/tiqian/font/UnicodeFontScriptClass.ts";
import { UnicodeLineBreakData } from "../../engine-haxe/out/ts/gen/org/tiqian/linebreak/UnicodeLineBreakData.ts";
import { UnicodeShapingScript } from "../../engine-haxe/out/ts/gen/org/tiqian/shaping/UnicodeShapingScript.ts";

function check(name: string, fallback: number, lookup: (cp: number) => number) {
  const expected = new Uint32Array(0x110000).fill(fallback);
  const path = new URL(`../../engine-haxe/data/${name}-ranges.txt`, import.meta.url);
  for (const raw of readFileSync(path, "utf8").split("\n")) {
    const line = raw.replace(/#.*/, "").trim();
    if (!line) continue;
    const [start, end, value] = line.split(/\s+/).map(field => parseInt(field, 16));
    expected.fill(value, start, end + 1);
  }
  for (let cp = -1; cp <= expected.length; cp++) {
    const actual = lookup(cp);
    const reference = expected[cp] ?? fallback;
    if (actual !== reference) {
      throw new Error(`${name} at U+${cp.toString(16)}: got ${actual}, expected ${reference}`);
    }
    if (name === "script") {
      const specific = reference === 0x5a797979 || reference === 0x5a696e68 ? 0 : reference;
      if (UnicodeShapingScript.specificTag(cp) !== specific) {
        throw new Error(`Unexpected specific script at U+${cp.toString(16)}`);
      }
    }
  }
  console.log(name, expected.length, "code points and both out-of-range inputs passed");
}

check("line-break-class", UnicodeLineBreakData.XX, UnicodeLineBreakData.lookup);
check("grapheme-break", 0, UnicodeGraphemeBreakData.lookup);
check("font-script-class", 0, UnicodeFontScriptClass.of);
check("latin-uppercase", 0, cp => Number(UnicodeProperties.isLatinUppercase(cp)));
check("script", 0, UnicodeProperties.scriptTag);
