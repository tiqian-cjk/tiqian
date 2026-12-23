package org.tiqian.core;

import org.tiqian.core.Ic;
import org.tiqian.core.Units.FloatIc;
import org.tiqian.core.Units.IntIc;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

class CoreUnitsGeometryTestSupport {
    public static function icCount(v:Ic):Float
        return v.count();
}

class CoreUnitsGeometryTest {

    @:test
    public static function icPlusReturnsSum():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("icPlusReturnsSum");
        Test.equals(CoreUnitsGeometryTestSupport.icCount(new Ic(5.0)), CoreUnitsGeometryTestSupport.icCount(Ic.plus(new Ic(2.0), new Ic(3.0))));
    }

    @:test
    public static function icUnaryMinusReturnsNegated():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("icUnaryMinusReturnsNegated");
        Test.equals(CoreUnitsGeometryTestSupport.icCount(new Ic(-3.0)), CoreUnitsGeometryTestSupport.icCount(Ic.unaryMinus(new Ic(3.0))));
    }

    @:test
    public static function floatIcExtensionCreatesIc():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("floatIcExtensionCreatesIc");
        Test.equals(CoreUnitsGeometryTestSupport.icCount(new Ic(2.0)), CoreUnitsGeometryTestSupport.icCount(FloatIc.ic(2.0)));
    }

    @:test
    public static function intIcExtensionCreatesIc():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("intIcExtensionCreatesIc");
        Test.equals(CoreUnitsGeometryTestSupport.icCount(new Ic(5.0)), CoreUnitsGeometryTestSupport.icCount(IntIc.ic(5)));
    }

    @:test
    public static function icToPxMultipliesByEmSize():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("icToPxMultipliesByEmSize");
        Test.equals(24.0, new Ic(3.0).toPx(8.0));
    }

    @:test
    public static function rectHeightReturnsDifference():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("rectHeightReturnsDifference");
        Test.equals(20.0, new Rect(0.0, 0.0, 10.0, 20.0).height);
    }

    @:test
    public static function rectWidthReturnsDifference():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("rectWidthReturnsDifference");
        Test.equals(10.0, new Rect(0.0, 0.0, 10.0, 20.0).width);
    }

    @:test
    public static function textRangeRejectsStartGreaterThanEnd():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("textRangeRejectsStartGreaterThanEnd");
        Test.expectErr(TextRange.create(5, 2));
    }

    @:test
    public static function textRangeRejectsNegativeStart():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("textRangeRejectsNegativeStart");
        Test.expectErr(TextRange.create(-1, 1));
    }

    @:test
    public static function layoutConstraintsRejectsNonPositiveMaxWidth():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("layoutConstraintsRejectsNonPositiveMaxWidth");
        Test.expectErr(LayoutConstraints.create(-1.0, Math.POSITIVE_INFINITY, 2147483647));
    }

    @:test
    public static function layoutConstraintsRejectsNonPositiveMaxHeight():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("layoutConstraintsRejectsNonPositiveMaxHeight");
        Test.expectErr(LayoutConstraints.create(100.0, -1.0, 2147483647));
    }

    @:test
    public static function layoutConstraintsRejectsNonPositiveMaxLines():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("layoutConstraintsRejectsNonPositiveMaxLines");
        Test.expectErr(LayoutConstraints.create(100.0, 100.0, 0));
    }

    @:test
    public static function maxLinesDecisionInfoRecordsTruncationDetails():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("maxLinesDecisionInfoRecordsTruncationDetails");
        final info = new MaxLinesDecisionInfo(5, 3, "MaxLinesLineTruncation");
        Test.equals(5, info.laidOutLines);
        Test.equals(3, info.visibleLines);
        Test.equals("MaxLinesLineTruncation", info.reason);
    }

    @:test
    public static function layoutDebugInfoAcceptsMaxLinesDecision():Void {
        new TestTraceRecorder("CoreUnitsGeometryTest").section("layoutDebugInfoAcceptsMaxLinesDecision");
        final debug = new LayoutDebugInfo(new MaxLinesDecisionInfo(5, 3, "MaxLinesLineTruncation"), [], [], [], [], []);
        final decision = debug.maxLinesDecision;
        if (decision == null) {
            Test.fail("Assertion failed.");
            return;
        }
        Test.equals(5, decision.laidOutLines);
        Test.equals(3, decision.visibleLines);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("CoreUnitsGeometryTest");
    }
}

