package org.tiqian.core;

import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

class TextRangeTest {
    @:test
    public static function exposesLength():Void {
        new TestTraceRecorder("TextRangeTest").section("exposesLength");
        TracedAssertions.assertEquals(3, CoreTestSupport.textRange(2, 5).length);
    }

    @:test
    public static function rejectsNegativeStart():Void {
        new TestTraceRecorder("TextRangeTest").section("rejectsNegativeStart");
        TracedAssertions.assertFailsWith(null, () -> {
            TextRange.create(-1, 1);
        });
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("TextRangeTest");
    }
}
