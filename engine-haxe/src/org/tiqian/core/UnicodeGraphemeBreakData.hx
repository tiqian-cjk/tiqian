package org.tiqian.core;

/*
 * GENERATED from Unicode 18.0.0 GraphemeBreakProperty.txt and DerivedCoreProperties.txt by
 * tools/unicode-ranges/generate_unicode_ranges.py.
 * Source: https://www.unicode.org/Public/18.0.0/ucd/auxiliary/GraphemeBreakProperty.txt
 * SHA-256: 0839dcb79e4ac639ecd538b1abf7c9d22e3f9dd265b7e182d33627aa4d75b45a
 * Source: https://www.unicode.org/Public/18.0.0/ucd/DerivedCoreProperties.txt
 * SHA-256: 09c928886a178fcafd93c29e4bd59073a058e5a100b716d425cb563ab50f68c9
 * Copyright © 2026 Unicode, Inc.
 * Terms of Use: https://www.unicode.org/terms_of_use.html
 */

/** Grapheme_Cluster_Break and Indic_Conjunct_Break values per code point. */
@:build(DataTables.rangesField("engine-haxe/data/grapheme-break-ranges.txt", "RANGES"))
class UnicodeGraphemeBreakData {
    public static final OTHER:Int = 0;
    public static final CR:Int = 1;
    public static final LF:Int = 2;
    public static final CONTROL:Int = 3;
    public static final EXTEND:Int = 4;
    public static final ZWJ:Int = 5;
    public static final REGIONAL_INDICATOR:Int = 6;
    public static final PREPEND:Int = 7;
    public static final SPACING_MARK:Int = 8;
    public static final L:Int = 9;
    public static final V:Int = 10;
    public static final T:Int = 11;
    public static final LV:Int = 12;
    public static final LVT:Int = 13;

    public static final CONJUNCT_NONE:Int = 0;
    public static final CONJUNCT_LINKER:Int = 1;
    public static final CONJUNCT_CONSONANT:Int = 2;
    public static final CONJUNCT_EXTEND:Int = 3;

    /** Packed value: Indic_Conjunct_Break in bits 4–5, Grapheme_Cluster_Break in bits 0–3. */
    public static function lookup(codePoint:Int):Int {
        var low:Int = 0;
        var high:Int = Std.int(RANGES.length / 3) - 1;
        while (low <= high) {
            final middle:Int = (low + high) >> 1;
            final base:Int = middle * 3;
            if (codePoint < RANGES[base]) {
                high = middle - 1;
            } else if (codePoint > RANGES[base + 1]) {
                low = middle + 1;
            } else {
                return RANGES[base + 2];
            }
        }
        return 0;
    }

    public static function graphemeClusterBreak(packed:Int):Int {
        return packed & 0xF;
    }

    public static function indicConjunctBreak(packed:Int):Int {
        return packed >> 4;
    }
}
