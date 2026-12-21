package org.tiqian.core;

import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import std.Result;
class TextRangeTest {
    @:test
    public static function exposesLength():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextRangeTest").section("exposesLength");
        TracedAssertions.assertEquals(3, ResultTools.propagate(TextRange.create(2, 5)).length);
    
        return Ok(true);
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
