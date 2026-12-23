package org.tiqian.clreq;

import org.tiqian.core.IntRange;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

class NumberSymbolCohesionTest {
    @:test
    public static function bareNumberIsItsOwnGroup():Void {
        new TestTraceRecorder("NumberSymbolCohesionTest").section("bareNumberIsItsOwnGroup");
        Test.equals(["2024"], NumberSymbolCohesionTestHelpers.groups("在2024年"));
        Test.equals([], NumberSymbolCohesionTestHelpers.groups("纯中文没有数字"));
    }

    @:test
    public static function bindsDigitsWithSuffixUnitPrefixSignAndCurrency():Void {
        new TestTraceRecorder("NumberSymbolCohesionTest").section("bindsDigitsWithSuffixUnitPrefixSignAndCurrency");
        Test.equals(["50%"], NumberSymbolCohesionTestHelpers.groups("增长50%了"));
        Test.equals(["37℃"], NumberSymbolCohesionTestHelpers.groups("温37℃高"));
        Test.equals(["90°"], NumberSymbolCohesionTestHelpers.groups("转90°角"));
        Test.equals(["+5"], NumberSymbolCohesionTestHelpers.groups("是+5度"));
        Test.equals(["±2"], NumberSymbolCohesionTestHelpers.groups("误差±2毫米"));
        Test.equals(["¥100"], NumberSymbolCohesionTestHelpers.groups("价¥100元"));
        Test.equals(["100₫"], NumberSymbolCohesionTestHelpers.groups("约100₫的"));
    }

    @:test
    public static function keepsInteriorDecimalAndThousandsSeparators():Void {
        new TestTraceRecorder("NumberSymbolCohesionTest").section("keepsInteriorDecimalAndThousandsSeparators");
        Test.equals(["3.14"], NumberSymbolCohesionTestHelpers.groups("π≈3.14啦"));
        Test.equals(["1,000"], NumberSymbolCohesionTestHelpers.groups("共1,000人"));
        Test.equals(["100"], NumberSymbolCohesionTestHelpers.groups("有100。"));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("NumberSymbolCohesionTest");
    }
}

class NumberSymbolCohesionTestHelpers {
    public static function groups(text:String):Array<String> {
        final ranges:Array<IntRange> = NumberSymbolCohesion.unbreakableRanges(text);
        final result:Array<String> = [];
        var index:Int = 0;
        while (index < ranges.length) {
            result.push(text.substring(ranges[index].start, ranges[index].end + 1));
            index += 1;
        }
        return result;
    }
}
