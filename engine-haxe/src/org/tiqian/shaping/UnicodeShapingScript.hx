package org.tiqian.shaping;

import org.tiqian.core.SourceInteractionBoundaries;
import org.tiqian.core.TextRange;
import org.tiqian.font.FontRole;
import org.tiqian.core.TextStyle;
import org.tiqian.font.FontPolicy.FontDecision;
import org.tiqian.shaping.TextShaper.ShapingInput;

/** ISO 15924 tags packed as four big-endian ASCII bytes in script-ranges.txt. */
@:build(DataTables.rangesField("engine-haxe/data/script-ranges.txt", "RANGES"))
class UnicodeShapingScript {
    private static final COMMON:Int = 0x5A797979; // Zyyy
    private static final INHERITED:Int = 0x5A696E68; // Zinh
    private static final LATIN:Int = 0x4C61746E; // Latn

    public static function input(text:String, range:TextRange, style:TextStyle, decision:FontDecision,
            displayText:String, ?features:std.ReadOnlyArray<String>):ShapingInput {
        return new ShapingInput(text, range, style, decision, displayText, features, forRange(text, range, decision.role));
    }

    // Index the static table in place. Passing it as Array<Int> copies it on the Web.
    private static function scriptTag(cp:Int):Int {
        var low = 0;
        var high = Std.int(RANGES.length / 3) - 1;
        while (low <= high) {
            final middle = (low + high) >> 1;
            final base = middle * 3;
            if (cp < RANGES[base])
                high = middle - 1;
            else if (cp > RANGES[base + 1])
                low = middle + 1;
            else
                return RANGES[base + 2];
        }
        return 0;
    }

    /** Zero means that the character does not establish a script for the run. */
    public static function specificTag(cp:Int):Int {
        final tag = scriptTag(cp);
        return tag == COMMON || tag == INHERITED ? 0 : tag;
    }

    public static function forRange(text:String, range:TextRange, role:FontRole):Null<String> {
        if (role == FontRole.CjkText || role == FontRole.CjkPunctuation)
            return "Hani";
        if (role != FontRole.WesternText)
            return null;
        var index = range.start;
        while (index < range.end) {
            final cp = SourceInteractionBoundaries.codePointAtCompat(text, index, range.end);
            final tag = specificTag(cp);
            if (tag == LATIN)
                return "Latn";
            if (tag != 0)
                return String.fromCharCode(tag >> 24) + String.fromCharCode((tag >> 16) & 255)
                    + String.fromCharCode((tag >> 8) & 255) + String.fromCharCode(tag & 255);
            index += cp > 0xFFFF ? 2 : 1;
        }
        return "Latn";
    }
}
