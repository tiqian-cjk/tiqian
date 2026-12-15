package org.tiqian.core;

// CJK↔Western boundaries receive no automatic spacing. A boundary strictly inside a range

/** Source UTF-16 interaction boundaries for selection, hit testing, and spacing. */
class SourceInteractionBoundaries {
    private static final HIGH_SURROGATE_START:Int = 0xD800;
    private static final HIGH_SURROGATE_END:Int = 0xDBFF;
    private static final LOW_SURROGATE_START:Int = 0xDC00;
    private static final LOW_SURROGATE_END:Int = 0xDFFF;
    private static final PICTOGRAPHIC_NONE:Int = 0;
    /** `\p{Extended_Pictographic} Extend*` ends at the previous code point. */
    private static final PICTOGRAPHIC_SEQUENCE:Int = 1;
    /** `\p{Extended_Pictographic} Extend* ZWJ` ends at the previous code point. */
    private static final PICTOGRAPHIC_JOINER:Int = 2;

    public static function coerceToInteractionBoundary(text:String, offset:Int, range:TextRange, bias:SourceBoundaryBias):Int {
        final start:Int = clamp(range.start, 0, text.length);
        final end:Int = clamp(range.end, start, text.length);
        final target:Int = clamp(offset, start, end);
        if (target == start || target == end) {
            return target;
        }
        final boundaries:Array<Int> = interactionBoundariesByOffsets(text, start, end);
        var previous:Int = start;
        var next:Int = end;
        var index:Int = 0;
        while (index < boundaries.length) {
            final boundary:Int = boundaries[index];
            if (boundary == target) {
                return target;
            }
            if (boundary < target) {
                previous = boundary;
            } else {
                next = boundary;
                break;
            }
            index += 1;
        }
        if (bias == Backward) {
            return previous;
        }
        if (bias == Forward) {
            return next;
        }
        return target - previous < next - target ? previous : next;
    }

    public static function interactionBoundaries(text:String, range:TextRange):Array<Int> {
        final start:Int = clamp(range.start, 0, text.length);
        final end:Int = clamp(range.end, start, text.length);
        return interactionBoundariesByOffsets(text, start, end);
    }

    public static function sourceGraphemeBoundaries(text:String, range:TextRange):Array<Int> {
        return interactionBoundaries(text, range);
    }

    public static function codePointAtCompat(text:String, index:Int, end:Int):Int {
        final high:Int = text.charCodeAt(index);
        if (high < HIGH_SURROGATE_START || high > HIGH_SURROGATE_END || index + 1 >= end) {
            return high;
        }
        final low:Int = text.charCodeAt(index + 1);
        if (low < LOW_SURROGATE_START || low > LOW_SURROGATE_END) {
            return high;
        }
        return 0x10000 + ((high - HIGH_SURROGATE_START) << 10) + (low - LOW_SURROGATE_START);
    }

    private static function interactionBoundariesByOffsets(text:String, start:Int, end:Int):Array<Int> {
        final output:Array<Int> = [start];
        if (start >= end) {
            return output;
        }
        var codePoint:Int = codePointAtCompat(text, start, end);
        var packed:Int = UnicodeGraphemeBreakData.lookup(codePoint);
        var previousBreak:Int = UnicodeGraphemeBreakData.graphemeClusterBreak(packed);
        var regionalIndicatorRun:Int = previousBreak == UnicodeGraphemeBreakData.REGIONAL_INDICATOR ? 1 : 0;
        var pictographicState:Int = UnicodeExtendedPictographicData.contains(codePoint) ? PICTOGRAPHIC_SEQUENCE : PICTOGRAPHIC_NONE;
        var conjunctLinkerOpen:Bool = UnicodeGraphemeBreakData.indicConjunctBreak(packed) == UnicodeGraphemeBreakData.CONJUNCT_LINKER;
        var index:Int = start + charCount(codePoint);
        while (index < end) {
            codePoint = codePointAtCompat(text, index, end);
            packed = UnicodeGraphemeBreakData.lookup(codePoint);
            final currentBreak:Int = UnicodeGraphemeBreakData.graphemeClusterBreak(packed);
            final conjunct:Int = UnicodeGraphemeBreakData.indicConjunctBreak(packed);
            final pictographic:Bool = UnicodeExtendedPictographicData.contains(codePoint);
            if (isGraphemeBoundary(previousBreak, currentBreak, conjunct, pictographic, regionalIndicatorRun, pictographicState, conjunctLinkerOpen)) {
                output.push(index);
            }
            regionalIndicatorRun = currentBreak == UnicodeGraphemeBreakData.REGIONAL_INDICATOR ? regionalIndicatorRun + 1 : 0;
            if (pictographic) {
                pictographicState = PICTOGRAPHIC_SEQUENCE;
            } else if (pictographicState == PICTOGRAPHIC_SEQUENCE && currentBreak == UnicodeGraphemeBreakData.EXTEND) {
                pictographicState = PICTOGRAPHIC_SEQUENCE;
            } else if (pictographicState == PICTOGRAPHIC_SEQUENCE && currentBreak == UnicodeGraphemeBreakData.ZWJ) {
                pictographicState = PICTOGRAPHIC_JOINER;
            } else {
                pictographicState = PICTOGRAPHIC_NONE;
            }
            if (conjunct == UnicodeGraphemeBreakData.CONJUNCT_LINKER) {
                conjunctLinkerOpen = true;
            } else if (conjunct != UnicodeGraphemeBreakData.CONJUNCT_EXTEND) {
                conjunctLinkerOpen = false;
            }
            previousBreak = currentBreak;
            index += charCount(codePoint);
        }
        output.push(end);
        return output;
    }

    /** UAX #29 rules GB3–GB999 for the boundary before the current code point. */
    private static function isGraphemeBoundary(previous:Int, current:Int, conjunct:Int, pictographic:Bool, regionalIndicatorRun:Int,
            pictographicState:Int, conjunctLinkerOpen:Bool):Bool {
        if (previous == UnicodeGraphemeBreakData.CR && current == UnicodeGraphemeBreakData.LF) {
            return false;
        }
        if (previous == UnicodeGraphemeBreakData.CONTROL || previous == UnicodeGraphemeBreakData.CR || previous == UnicodeGraphemeBreakData.LF) {
            return true;
        }
        if (current == UnicodeGraphemeBreakData.CONTROL || current == UnicodeGraphemeBreakData.CR || current == UnicodeGraphemeBreakData.LF) {
            return true;
        }
        if (previous == UnicodeGraphemeBreakData.L
            && (current == UnicodeGraphemeBreakData.L || current == UnicodeGraphemeBreakData.V || current == UnicodeGraphemeBreakData.LV
                || current == UnicodeGraphemeBreakData.LVT)) {
            return false;
        }
        if ((previous == UnicodeGraphemeBreakData.LV || previous == UnicodeGraphemeBreakData.V)
            && (current == UnicodeGraphemeBreakData.V || current == UnicodeGraphemeBreakData.T)) {
            return false;
        }
        if ((previous == UnicodeGraphemeBreakData.LVT || previous == UnicodeGraphemeBreakData.T) && current == UnicodeGraphemeBreakData.T) {
            return false;
        }
        if (current == UnicodeGraphemeBreakData.EXTEND || current == UnicodeGraphemeBreakData.ZWJ) {
            return false;
        }
        if (current == UnicodeGraphemeBreakData.SPACING_MARK) {
            return false;
        }
        if (previous == UnicodeGraphemeBreakData.PREPEND) {
            return false;
        }
        if (conjunctLinkerOpen && conjunct == UnicodeGraphemeBreakData.CONJUNCT_CONSONANT) {
            return false;
        }
        if (pictographicState == PICTOGRAPHIC_JOINER && pictographic) {
            return false;
        }
        if (current == UnicodeGraphemeBreakData.REGIONAL_INDICATOR && regionalIndicatorRun % 2 == 1) {
            return false;
        }
        return true;
    }

    private static function charCount(codePoint:Int):Int {
        return codePoint > 0xFFFF ? 2 : 1;
    }

    private static function clamp(value:Int, low:Int, high:Int):Int {
        if (value < low) {
            return low;
        }
        if (value > high) {
            return high;
        }
        return value;
    }
}
