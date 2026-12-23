package org.tiqian.linebreak;

import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.linebreak.UnicodePunctuationLineBreak.UnicodePunctuationLineBreakClass;
import std.Test;

import org.tiqian.core.TiqianError;
import std.Result;
class UnicodePunctuationLineBreakCoverageTest {
    @:test public static function lookupClassesCoverTheUaxTailorablePunctuationClasses():Result<Bool, TiqianError> {
        new TestTraceRecorder("UnicodePunctuationLineBreakCoverageTest").section("lookupClassesCoverTheUaxTailorablePunctuationClasses");
        final c1:UnicodePunctuationLineBreakClass = ResultTools.propagate(UnicodePunctuationLineBreak.classOf(0x7C));
        Test.equals("BreakAfter", Std.string(c1));
        final c2:UnicodePunctuationLineBreakClass = ResultTools.propagate(UnicodePunctuationLineBreak.classOf(0x2014));
        Test.equals("BreakBoth", Std.string(c2));
        final c3:UnicodePunctuationLineBreakClass = ResultTools.propagate(UnicodePunctuationLineBreak.classOf(0x58A));
        Test.equals("HyphenHH", Std.string(c3));
        final c4:UnicodePunctuationLineBreakClass = ResultTools.propagate(UnicodePunctuationLineBreak.classOf(0x203C));
        Test.equals("Nonstarter", Std.string(c4));
    
        return Ok(true);
    }

    @:test public static function nonScalarCodePointsAreRejected():Void {
        new TestTraceRecorder("UnicodePunctuationLineBreakCoverageTest").section("nonScalarCodePointsAreRejected");
        Test.expectErr(UnicodePunctuationLineBreak.classOf(-1));
        Test.expectErr(UnicodePunctuationLineBreak.classOf(0x110000));
        Test.expectErr(UnicodePunctuationLineBreak.classOf(0xD800));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("UnicodePunctuationLineBreakCoverageTest");
    }
}
