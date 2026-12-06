package org.tiqian.core;

/*
 * GENERATED from Unicode 18.0.0 DerivedGeneralCategory.txt by
 * tools/unicode-ranges/generate_unicode_ranges.py.
 * Source: https://www.unicode.org/Public/18.0.0/ucd/extracted/DerivedGeneralCategory.txt
 * SHA-256: d6b151d2d40ee9b1876d26f417980f45ffae47b6055ccf7203cb31f07a030f94
 * Copyright © 2026 Unicode, Inc.
 * Terms of Use: https://www.unicode.org/terms_of_use.html
 */
@:build(DataTables.rangesField("engine-haxe/data/unicode-word-character-ranges.txt", "RANGES"))
class UnicodeWordCharacterData {
    public static function contains(codePoint:Int):Bool {
        var low:Int = 0;
        var high:Int = Std.int(RANGES.length >> 1) - 1;
        while (low <= high) {
            final middle:Int = (low + high) >> 1;
            final base:Int = middle * 2;
            final start:Int = RANGES[base];
            final end:Int = RANGES[base + 1];
            if (codePoint < start) {
                high = middle - 1;
            } else if (codePoint > end) {
                low = middle + 1;
            } else {
                return true;
            }
        }
        return false;
    }
}
