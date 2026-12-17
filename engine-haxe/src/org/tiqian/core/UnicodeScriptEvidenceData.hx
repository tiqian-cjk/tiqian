package org.tiqian.core;

/*
 * GENERATED from Unicode 18.0.0 Scripts.txt by
 * tools/unicode-ranges/generate_unicode_ranges.py.
 * Source: https://www.unicode.org/Public/18.0.0/ucd/Scripts.txt
 * SHA-256: 0071fd81b6aeae25f6e8bce8efec3066a6476a91b49bdb2f52dc76e817862a6a
 * Copyright © 2026 Unicode, Inc.
 * Terms of Use: https://www.unicode.org/terms_of_use.html
 */
@:build(DataTables.rangesField("engine-haxe/data/unicode-script-evidence-ranges.txt", "RANGES"))
class UnicodeScriptEvidenceData {
    public static function classify(codePoint:Int):UnicodeScriptEvidence {
        var low:Int = 0;
        var high:Int = Std.int(RANGES.length / 3) - 1;
        while (low <= high) {
            final middle:Int = (low + high) >> 1;
            final base:Int = middle * 3;
            final start:Int = RANGES[base];
            final end:Int = RANGES[base + 1];
            if (codePoint < start) {
                high = middle - 1;
            } else if (codePoint > end) {
                low = middle + 1;
            } else if (RANGES[base + 2] == 1) {
                return EastAsian;
            } else {
                return Other;
            }
        }
        return Neutral;
    }
}
