package org.tiqian.layout;

import org.tiqian.clreq.KinsokuLevel;
import org.tiqian.layout.WidthIndependentAnnotationCache.WidthIndependentAnnotationCacheFns;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

class WidthIndependentLayoutMemoTest {
    @:test public static function memoKeepsOneSlotPerKinsokuLevel():Void {
        new TestTraceRecorder("WidthIndependentLayoutMemoTest").section("memoKeepsOneSlotPerKinsokuLevel");
        final memo = new WidthIndependentLayoutMemo();
        final count = WidthIndependentAnnotationCacheFns.KINSOKU_LEVEL_MEMO_KEY_COUNT;
        Test.equals(count, memo.kinsokuDependent.length);
        Test.equals(count, memo.planningKinsokuPart.length);
        Test.equals(count, memo.finishClusterLookups.length);
        final keys = [
            WidthIndependentAnnotationCacheFns.kinsokuLevelMemoKey(KinsokuLevel.None),
            WidthIndependentAnnotationCacheFns.kinsokuLevelMemoKey(KinsokuLevel.Basic),
            WidthIndependentAnnotationCacheFns.kinsokuLevelMemoKey(KinsokuLevel.GbStyle),
            WidthIndependentAnnotationCacheFns.kinsokuLevelMemoKey(KinsokuLevel.Strict)
        ];
        for (i in 0...keys.length) {
            Test.ok(keys[i] >= 0 && keys[i] < count);
            for (j in 0...i)
                Test.ok(keys[i] != keys[j]);
        }
    }
}
