package org.tiqian.layout;

import org.tiqian.core.LayoutQueries;
import org.tiqian.core.LayoutResult;
import org.tiqian.core.SourceBoundaryBias;
import org.tiqian.core.TextRange;
import org.tiqian.test.TestHelpers;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

class GraphemeClusterLayoutTest {
    @:test public static function astralCombiningMarkStaysWithItsHanBaseWithoutAutospace():Void {
        final t = new TestTraceRecorder("GraphemeClusterLayoutTest");
        t.section("astralCombiningMarkStaysWithItsHanBaseWithoutAutospace");
        final r = GraphemeClusterLayoutTestHelpers.hanWithAstralCombiningMark();
        TracedAssertions.assertTrue(r.debug.autoSpaceDecisions.length == 0,
            AutoSpaceSingleGapTestSupport.renderAutoSpaceDecisions(r.debug.autoSpaceDecisions));
        TracedAssertions.assertEqualsRendered(new TextRange(0, 3).toString(), r.clusters[0].range.toString());
    }

    @:test public static function selectionAndHitTestingNeverSplitAnAstralCombiningMark():Void {
        final t = new TestTraceRecorder("GraphemeClusterLayoutTest");
        t.section("selectionAndHitTestingNeverSplitAnAstralCombiningMark");
        final r = GraphemeClusterLayoutTestHelpers.hanWithAstralCombiningMark();
        TracedAssertions.assertEqualsInt(0, LayoutQueries.coerceSelectionOffset(r, 1, SourceBoundaryBias.Backward));
        TracedAssertions.assertEqualsInt(3, LayoutQueries.coerceSelectionOffset(r, 1, SourceBoundaryBias.Forward));
        TracedAssertions.assertEqualsInt(0, LayoutQueries.coerceSelectionOffset(r, 2, SourceBoundaryBias.Backward));
        TracedAssertions.assertEqualsInt(3, LayoutQueries.coerceSelectionOffset(r, 2, SourceBoundaryBias.Forward));
        final splits:Array<String> = [];
        var x = 0.0;
        while (x <= 64.0) {
            final offset = LayoutQueries.getSelectionOffsetForPosition(r, x, 1.0);
            if (offset == 1 || offset == 2)
                splits.push("x=" + Std.int(x) + " offset=" + offset);
            x += 1.0;
        }
        TracedAssertions.assertEqualsRendered("", splits.join(", "));
    }

    @:test public static function conjoiningJamoSequenceFormsOneCluster():Void {
        final t = new TestTraceRecorder("GraphemeClusterLayoutTest");
        t.section("conjoiningJamoSequenceFormsOneCluster");
        final r = AutoSpaceSingleGapTestSupport.layout("\u1100\u1161\u11A8", []);
        TracedAssertions.assertEqualsInt(1, r.clusters.length);
        TracedAssertions.assertEqualsRendered(new TextRange(0, 3).toString(), r.clusters[0].range.toString());
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("GraphemeClusterLayoutTest");
    }
}

class GraphemeClusterLayoutTestHelpers {
    public static function hanWithAstralCombiningMark():LayoutResult {
        return AutoSpaceSingleGapTestSupport.layout(TestHelpers.surrogateText([0x4E2D, 0xD834, 0xDD67, 0x6587]), []);
    }
}
