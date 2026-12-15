package org.tiqian.core;

/** Sorted (first, last, value) triples supplied by DataTables.rangesField. */
class UnicodeRangeLookup {
    public static function value(ranges:Array<Int>, codePoint:Int, missing:Int):Int {
        var low = 0;
        var high = Std.int(ranges.length / 3) - 1;
        while (low <= high) {
            final middle = (low + high) >> 1;
            final base = middle * 3;
            if (codePoint < ranges[base])
                high = middle - 1;
            else if (codePoint > ranges[base + 1])
                low = middle + 1;
            else
                return ranges[base + 2];
        }
        return missing;
    }
}
