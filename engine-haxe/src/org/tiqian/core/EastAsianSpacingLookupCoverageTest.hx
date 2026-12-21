package org.tiqian.core;

import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import std.Result;
class EastAsianSpacingLookupCoverageTest {
    @:test
    public static function lookupCoversEveryGeneratedValueAndBothMissDirections():Result<Bool, TiqianError> {
        new TestTraceRecorder("EastAsianSpacingLookupCoverageTest").section("lookupCoversEveryGeneratedValueAndBothMissDirections");
        final v1:EastAsianSpacingValue = ResultTools.propagate(EastAsianSpacingData.lookup(0x21));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Conditional), Std.string(v1));
        final v2:EastAsianSpacingValue = ResultTools.propagate(EastAsianSpacingData.lookup(0x41));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(v2));
        final v3:EastAsianSpacingValue = ResultTools.propagate(EastAsianSpacingData.lookup(0x30));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(v3));
        final v4:EastAsianSpacingValue = ResultTools.propagate(EastAsianSpacingData.lookup(0x4E00));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(v4));
        final v5:EastAsianSpacingValue = ResultTools.propagate(EastAsianSpacingData.lookup(0x9FFF));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(v5));
        final v6:EastAsianSpacingValue = ResultTools.propagate(EastAsianSpacingData.lookup(0x02));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(v6));
        final v7:EastAsianSpacingValue = ResultTools.propagate(EastAsianSpacingData.lookup(0x10FFFF));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(v7));
        final v8:EastAsianSpacingValue = ResultTools.propagate(EastAsianSpacingData.lookup(0x22));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(v8));
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("EastAsianSpacingLookupCoverageTest");
    }
}
