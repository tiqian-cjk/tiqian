package org.tiqian.linebreak;

import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.linebreak.Hyphenator.NoHyphenator;
import std.Test;

class LiangHyphenatorTest {
    @:test public static function noHyphenatorYieldsNoOpportunities():Void {
        new TestTraceRecorder("LiangHyphenatorTest").section("noHyphenatorYieldsNoOpportunities");
        Test.equals(([] : std.ReadOnlyArray<Int>), new NoHyphenator().hyphenate("international"));
    }

    @:test public static function oddLevelGapBecomesABreakOutsideTheMargins():Void {
        new TestTraceRecorder("LiangHyphenatorTest").section("oddLevelGapBecomesABreakOutsideTheMargins");
        final h = new LiangHyphenator(LiangHyphenatorTestHelpers.table(["c"], [[1, 0]]), LiangHyphenatorTestHelpers.table([], []), 1, 1);
        Test.equals(([2] : std.ReadOnlyArray<Int>), h.hyphenate("abc"));
        Test.equals(([] : std.ReadOnlyArray<Int>), h.hyphenate("cab"));
    }

    @:test public static function maxLevelWinsAndEvenForbidsTheBreak():Void {
        new TestTraceRecorder("LiangHyphenatorTest").section("maxLevelWinsAndEvenForbidsTheBreak");
        final h = new LiangHyphenator(LiangHyphenatorTestHelpers.table(["ab", "zab"], [[0, 1, 0], [0, 0, 2, 0]]), LiangHyphenatorTestHelpers.table([], []), 1,
            1);
        Test.equals(([1] : std.ReadOnlyArray<Int>), h.hyphenate("ab"));
        Test.equals(([] : std.ReadOnlyArray<Int>), h.hyphenate("zab"));
    }

    @:test public static function marginsAndShortWordsAreRespected():Void {
        new TestTraceRecorder("LiangHyphenatorTest").section("marginsAndShortWordsAreRespected");
        final h = new LiangHyphenator(LiangHyphenatorTestHelpers.table(["a"], [[1, 0]]), LiangHyphenatorTestHelpers.table([], []), 2, 3);
        Test.equals(([] : std.ReadOnlyArray<Int>), h.hyphenate("the"));
    }

    @:test public static function exceptionsOverridePatternsAndAreCaseInsensitive():Void {
        new TestTraceRecorder("LiangHyphenatorTest").section("exceptionsOverridePatternsAndAreCaseInsensitive");
        final h = new LiangHyphenator(LiangHyphenatorTestHelpers.table([], []), LiangHyphenatorTestHelpers.table(["table"], [[2]]), 1, 1);
        Test.equals(([2] : std.ReadOnlyArray<Int>), h.hyphenate("table"));
        Test.equals(([2] : std.ReadOnlyArray<Int>), h.hyphenate("Table"));
    }

    @:test public static function parsesPatternsAndExceptionBlocksStrippingComments():Void {
        new TestTraceRecorder("LiangHyphenatorTest").section("parsesPatternsAndExceptionBlocksStrippingComments");
        final p = ParseTexHyphenationPatterns.parse("\\patterns{ .ach4 a5bal }\\hyphenation{ ta-ble present }");
        Test.equals([0, 0, 0, 0, 4], p.patterns.get(".ach"));
        Test.equals([0, 5, 0, 0, 0], p.patterns.get("abal"));
        Test.equals(([2] : std.ReadOnlyArray<Int>), p.exceptions.get("table"));
        Test.equals(([] : std.ReadOnlyArray<Int>), p.exceptions.get("present"));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("LiangHyphenatorTest");
    }
}

class LiangHyphenatorTestHelpers {
    public static function table(keys:Array<String>, values:Array<Array<Int>>):runtime.SortedTable.SortedMapTable<String, Array<Int>> {
        final b = runtime.SortedTable.mapBuilder(runtime.SortedTable.compareStrings);
        var i = 0;
        while (i < keys.length) {
            b.put(keys[i], values[i]);
            i++;
        }
        return b.build();
    }
}
