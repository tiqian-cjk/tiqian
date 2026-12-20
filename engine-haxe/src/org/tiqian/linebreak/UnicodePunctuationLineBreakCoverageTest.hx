package org.tiqian.linebreak;

import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.core.CoreTestSupport;
import org.tiqian.linebreak.UnicodePunctuationLineBreak.UnicodePunctuationLineBreakClass;
import org.tiqian.test.trace.TracedAssertions;

class UnicodePunctuationLineBreakCoverageTest {
    @:test public static function lookupClassesCoverTheUaxTailorablePunctuationClasses():Void {
        new TestTraceRecorder("UnicodePunctuationLineBreakCoverageTest").section("lookupClassesCoverTheUaxTailorablePunctuationClasses");
        TracedAssertions.assertEqualsRendered("BreakAfter", Std.string(CoreTestSupport.expectOk(UnicodePunctuationLineBreak.classOf(0x7C), "UnicodePunctuationLineBreak.classOf")));
        TracedAssertions.assertEqualsRendered("BreakBoth", Std.string(CoreTestSupport.expectOk(UnicodePunctuationLineBreak.classOf(0x2014), "UnicodePunctuationLineBreak.classOf")));
        TracedAssertions.assertEqualsRendered("HyphenHH", Std.string(CoreTestSupport.expectOk(UnicodePunctuationLineBreak.classOf(0x58A), "UnicodePunctuationLineBreak.classOf")));
        TracedAssertions.assertEqualsRendered("Nonstarter", Std.string(CoreTestSupport.expectOk(UnicodePunctuationLineBreak.classOf(0x203C), "UnicodePunctuationLineBreak.classOf")));
    }

    @:test public static function nonScalarCodePointsAreRejected():Void {
        new TestTraceRecorder("UnicodePunctuationLineBreakCoverageTest").section("nonScalarCodePointsAreRejected");
        TracedAssertions.assertFailsWith(null, () -> UnicodePunctuationLineBreak.classOf(-1));
        TracedAssertions.assertFailsWith(null, () -> UnicodePunctuationLineBreak.classOf(0x110000));
        TracedAssertions.assertFailsWith(null, () -> UnicodePunctuationLineBreak.classOf(0xD800));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("UnicodePunctuationLineBreakCoverageTest");
    }
}
