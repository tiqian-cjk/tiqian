package org.tiqian.core;

import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.core.CoreTestSupport;
import org.tiqian.test.trace.TracedAssertions;

class EastAsianSpacingLookupCoverageTest {
    @:test
    public static function lookupCoversEveryGeneratedValueAndBothMissDirections():Void {
        new TestTraceRecorder("EastAsianSpacingLookupCoverageTest").section("lookupCoversEveryGeneratedValueAndBothMissDirections");
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Conditional), Std.string(CoreTestSupport.expectOk(EastAsianSpacingData.lookup(0x21), "EastAsianSpacingData.lookup")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(CoreTestSupport.expectOk(EastAsianSpacingData.lookup(0x41), "EastAsianSpacingData.lookup")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(CoreTestSupport.expectOk(EastAsianSpacingData.lookup(0x30), "EastAsianSpacingData.lookup")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(CoreTestSupport.expectOk(EastAsianSpacingData.lookup(0x4E00), "EastAsianSpacingData.lookup")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(CoreTestSupport.expectOk(EastAsianSpacingData.lookup(0x9FFF), "EastAsianSpacingData.lookup")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(CoreTestSupport.expectOk(EastAsianSpacingData.lookup(0x02), "EastAsianSpacingData.lookup")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(CoreTestSupport.expectOk(EastAsianSpacingData.lookup(0x10FFFF), "EastAsianSpacingData.lookup")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(CoreTestSupport.expectOk(EastAsianSpacingData.lookup(0x22), "EastAsianSpacingData.lookup")));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("EastAsianSpacingLookupCoverageTest");
    }
}
