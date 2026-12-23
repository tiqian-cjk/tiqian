package org.tiqian.core;

import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

import std.Result;
class TextRangeTest {
    @:test
    public static function exposesLength():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextRangeTest").section("exposesLength");
        Test.equals(3, ResultTools.propagate(TextRange.create(2, 5)).length);
    
        return Ok(true);
    }

    @:test
    public static function rejectsNegativeStart():Void {
        new TestTraceRecorder("TextRangeTest").section("rejectsNegativeStart");
        Test.expectErr({
            TextRange.create(-1, 1);
        });
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("TextRangeTest");
    }
}
