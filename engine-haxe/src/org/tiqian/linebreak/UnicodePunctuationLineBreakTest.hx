package org.tiqian.linebreak;

import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.linebreak.UnicodePunctuationLineBreak.UnicodePunctuationLineBreakClass;
import org.tiqian.test.trace.TracedAssertions;

import org.tiqian.core.TiqianError;
import std.Result;
class UnicodePunctuationLineBreakTest {
    @:test public static function exposesPinnedWesternAndCjkPunctuationClasses():Result<Bool, TiqianError> {
        new TestTraceRecorder("UnicodePunctuationLineBreakTest").section("exposesPinnedWesternAndCjkPunctuationClasses");
        final cps:Array<Int> = [40, 41, 123, 125, 33, 44, 47, 45, 0x2026, 0x201C, 0x201D, 0xFF08, 0xFF09];
        final k:Array<UnicodePunctuationLineBreakClass> = [
            OpenPunctuation,
            CloseParenthesis,
            OpenPunctuation,
            ClosePunctuation,
            Exclamation,
            InfixNumericSeparator,
            SymbolsAllowingBreakAfter,
            Hyphen,
            Inseparable,
            Quotation,
            Quotation,
            OpenPunctuation,
            ClosePunctuation
        ];
        var i = 0;
        while (i < cps.length) {
            final actualPropagated1 = ResultTools.propagate(UnicodePunctuationLineBreak.classOf(cps[i]));
            TracedAssertions.assertEqualsRendered(Std.string(k[i]), Std.string(actualPropagated1), String.fromCharCode(cps[i]));
            i++;
        }
    
        return Ok(true);
    }

    @:test public static function ordinaryLettersAreOutsideThePunctuationSubset():Result<Bool, TiqianError> {
        new TestTraceRecorder("UnicodePunctuationLineBreakTest").section("ordinaryLettersAreOutsideThePunctuationSubset");
        final actualPropagated2 = ResultTools.propagate(UnicodePunctuationLineBreak.classOf(65));
        TracedAssertions.assertEqualsRendered("Other", Std.string(actualPropagated2));
        final actualPropagated3 = ResultTools.propagate(UnicodePunctuationLineBreak.classOf(0x4E2D));
        TracedAssertions.assertEqualsRendered("Other", Std.string(actualPropagated3));
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("UnicodePunctuationLineBreakTest");
    }
}
