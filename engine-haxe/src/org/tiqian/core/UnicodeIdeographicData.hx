package org.tiqian.core;

/** Unicode Ideographic property for single-grapheme selection. */
@:build(DataTables.rangesField("engine-haxe/data/ideographic-ranges.txt", "RANGES"))
class UnicodeIdeographicData {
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
