package org.tiqian.core;

/** Shared, immutable index built by UnicodePropertyTables from the range files. */
@:build(UnicodePropertyTables.build())
class UnicodeProperties {
    // Groups contain 16 pages of 256 code points. Both levels share identical entries.
    private static function recordIndex(cp:Int):Int {
        if (cp < 0 || cp > 0x10FFFF)
            return 0;
        if (cp < 128)
            return DATA[ASCII + cp];
        final group = DATA[GROUPS + (cp >> 12)];
        final page = DATA[PAGES + group + ((cp >> 8) & 15)];
        var low = DATA[OFFSETS + page];
        var high = DATA[OFFSETS + page + 1] - 1;
        final offset = cp & 255;
        // Find the first inclusive run end covering this offset.
        while (low < high) {
            final middle = (low + high) >> 1;
            if (DATA[ENDS + middle] < offset)
                low = middle + 1;
            else
                high = middle;
        }
        return DATA[IDS + low];
    }

    public static function lineBreak(cp:Int):Int {
        return DATA[PROPERTIES + recordIndex(cp)] & 0x7FF;
    }

    public static function graphemeBreak(cp:Int):Int {
        return (DATA[PROPERTIES + recordIndex(cp)] >> 11) & 63;
    }

    public static function fontScriptClass(cp:Int):Int {
        return (DATA[PROPERTIES + recordIndex(cp)] >> 17) & 7;
    }

    public static function isLatinUppercase(cp:Int):Bool {
        return (DATA[PROPERTIES + recordIndex(cp)] & (1 << 20)) != 0;
    }

    public static function scriptTag(cp:Int):Int {
        return DATA[SCRIPTS + DATA[SCRIPT_IDS + recordIndex(cp)]];
    }
}
