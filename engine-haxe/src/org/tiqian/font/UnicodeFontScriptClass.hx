package org.tiqian.font;

import org.tiqian.core.UnicodeRangeLookup;
import org.tiqian.core.SourceInteractionBoundaries;
import org.tiqian.font.FontPolicy.FontDecision;

/** Ordered classification rules in ADR 0067 and generate_unicode_ranges.py. */
@:build(DataTables.rangesField("engine-haxe/data/font-script-class-ranges.txt", "RANGES"))
class UnicodeFontScriptClass {
    public static final EAST_ASIAN:Int = 1;
    public static final LATIN:Int = 2;
    public static final OTHER_LEFT_TO_RIGHT:Int = 3;
    public static final RIGHT_TO_LEFT:Int = 4;

    public static function of(cp:Int):Int {
        return UnicodeRangeLookup.value(RANGES, cp, 0);
    }

    public static function western(value:Int):Bool {
        return value == LATIN || value == OTHER_LEFT_TO_RIGHT;
    }

    public static function withClassificationReason(text:String, decision:FontDecision):FontDecision {
        if (decision.role != FontRole.Unknown)
            return decision;
        final cp = SourceInteractionBoundaries.codePointAtCompat(text, decision.range.start, decision.range.end);
        if (of(cp) != RIGHT_TO_LEFT)
            return decision;
        return new FontDecision(decision.range, decision.candidate, decision.role, decision.reason + ":RightToLeftScriptPendingBidi");
    }
}
