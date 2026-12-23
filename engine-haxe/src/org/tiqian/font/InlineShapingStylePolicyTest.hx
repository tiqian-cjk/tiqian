package org.tiqian.font;

import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

class InlineShapingStylePolicyTest {
    @:test public static function reportsFirstPropertyWhenItDiverges():Void {
        new TestTraceRecorder("InlineShapingStylePolicyTest").section("reportsFirstPropertyWhenItDiverges");
        var a = InlineShapingStylePolicyTestSupport.vals(15);
        a[0] = "divergent";
        Test.equals("font-feature-settings", InlineShapingStylePolicy.firstDivergentProperty(a, InlineShapingStylePolicyTestSupport.vals(15)));
    }

    @:test public static function reportsMiddlePropertyWhenItIsFirstDivergence():Void {
        new TestTraceRecorder("InlineShapingStylePolicyTest").section("reportsMiddlePropertyWhenItIsFirstDivergence");
        var a = InlineShapingStylePolicyTestSupport.vals(15);
        a[3] = "divergent";
        Test.equals("font-kerning", InlineShapingStylePolicy.firstDivergentProperty(a, InlineShapingStylePolicyTestSupport.vals(15)));
    }

    @:test public static function returnsNullWhenAllValuesMatch():Void {
        new TestTraceRecorder("InlineShapingStylePolicyTest").section("returnsNullWhenAllValuesMatch");
        Test.ok(InlineShapingStylePolicy.firstDivergentProperty(InlineShapingStylePolicyTestSupport.vals(15),
            InlineShapingStylePolicyTestSupport.vals(15)) == null);
    }

    @:test public static function returnsNullForEmptyLists():Void {
        new TestTraceRecorder("InlineShapingStylePolicyTest").section("returnsNullForEmptyLists");
        Test.ok(InlineShapingStylePolicy.firstDivergentProperty([], []) == null);
    }

    @:test public static function longerValueListsStopAtThePropertyListBoundary():Void {
        new TestTraceRecorder("InlineShapingStylePolicyTest").section("longerValueListsStopAtThePropertyListBoundary");
        Test.ok(InlineShapingStylePolicy.firstDivergentProperty(InlineShapingStylePolicyTestSupport.vals(19),
            InlineShapingStylePolicyTestSupport.vals(19)) == null);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("InlineShapingStylePolicyTest");
    }
}
