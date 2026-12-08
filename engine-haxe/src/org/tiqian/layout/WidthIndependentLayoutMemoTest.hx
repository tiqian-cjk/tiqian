package org.tiqian.layout;

import org.tiqian.clreq.KinsokuLevel;
import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.LayoutInput;
import org.tiqian.core.LineBreakPolicy;
import org.tiqian.core.LineBreakSpan;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianTextContent;
import org.tiqian.layout.WidthIndependentAnnotationCache.WidthIndependentAnnotationCacheFns;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

class WidthIndependentLayoutMemoTest {
    @:test public static function memoKeepsOneSlotPerKinsokuLevel():Void {
        new TestTraceRecorder("WidthIndependentLayoutMemoTest").section("memoKeepsOneSlotPerKinsokuLevel");
        final memo = new WidthIndependentLayoutMemo();
        final count = WidthIndependentAnnotationCacheFns.KINSOKU_LEVEL_MEMO_KEY_COUNT;
        TracedAssertions.assertEquals(count, memo.kinsokuDependent.length);
        TracedAssertions.assertEquals(count, memo.planningKinsokuPart.length);
        TracedAssertions.assertEquals(count, memo.finishClusterLookups.length);
        final keys = [
            WidthIndependentAnnotationCacheFns.kinsokuLevelMemoKey(KinsokuLevel.None),
            WidthIndependentAnnotationCacheFns.kinsokuLevelMemoKey(KinsokuLevel.Basic),
            WidthIndependentAnnotationCacheFns.kinsokuLevelMemoKey(KinsokuLevel.GbStyle),
            WidthIndependentAnnotationCacheFns.kinsokuLevelMemoKey(KinsokuLevel.Strict)
        ];
        for (i in 0...keys.length) {
            TracedAssertions.assertTrue(keys[i] >= 0 && keys[i] < count);
            for (j in 0...i)
                TracedAssertions.assertTrue(keys[i] != keys[j]);
        }
    }

    /**
     * `MeasureComparisonCeiling`: a paragraph with a progressive span reuses the base shaping pass,
     * and with it the annotation's memo, at a measure that every advance the base pass compared
     * fits; a narrower measure shapes the paragraph again with a memo of its own.
     */
    @:test public static function progressiveSpanReusesTheBasePassUpToTheCeiling():Void {
        new TestTraceRecorder("WidthIndependentLayoutMemoTest").section("progressiveSpanReusesTheBasePassUpToTheCeiling");
        final engine = WidthIndependentAnnotationCacheCoverageTestSupport.engine();
        final tiers = WidthIndependentAnnotationCacheCoverageTestSupport.emptyTiers();
        // 「中文parseLayoutInput段落」 with the identifier as one progressive technical span.
        final content = new TiqianTextContent("\u4E2D\u6587parseLayoutInput\u6BB5\u843D", null, null,
            [new LineBreakSpan(new TextRange(2, 18), LineBreakPolicy.ProgressiveTechnical)]);
        final wideInput = new LayoutInput(content, null, null, new LayoutConstraints(1000));
        final narrowInput = new LayoutInput(content, null, null, new LayoutConstraints(48));
        final annotation = WidthIndependentAnnotationCacheFns.prepareWidthIndependentAnnotation(engine, wideInput, tiers);
        final ceiling = annotation.baseShapingStage.measureComparisonCeiling;
        final narrow = WidthIndependentAnnotationCacheFns.buildParagraphLayoutPrep(engine, narrowInput, annotation, tiers);
        TracedAssertions.assertTrue(narrow.measure < ceiling);
        TracedAssertions.assertTrue(annotation.layoutMemo.shapedBase.value == null);
        final wide = WidthIndependentAnnotationCacheFns.buildParagraphLayoutPrep(engine, wideInput, annotation, tiers);
        TracedAssertions.assertTrue(wide.measure >= ceiling);
        TracedAssertions.assertTrue(annotation.layoutMemo.shapedBase.value != null);
    }
}
