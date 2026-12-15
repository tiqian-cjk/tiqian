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

    @:test public static function unicodeWordsKeepTheirFontAndGraphemes():Void {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("unicodeWordsKeepTheirFontAndGraphemes");
        final words = ["Việt", "мир", "κόσμος", "नमस्ते"];
        for (i in 0...words.length) {
            final r = AutoSpaceSingleGapTestSupport.layout(words[i], []);
            TracedAssertions.assertEqualsInt(1, r.clusters.length);
            TracedAssertions.assertEqualsRendered("latin-primary", r.debug.fontDecisions[0].fontKey);
            TracedAssertions.assertEqualsRendered(words[i], r.clusters[0].text);
        }
        final russian = LineBreakRepairEngineTestSupport.layout("中文мир дома中文", 112);
        TracedAssertions.assertEqualsInt(2, russian.lines.length);
        TracedAssertions.assertTrue(LineBreakRepairEngineTestSupport.lineText(russian, 0).indexOf("мир") >= 0);
        TracedAssertions.assertTrue(LineBreakRepairEngineTestSupport.lineText(russian, 1).indexOf("дома") >= 0);
        final east = AutoSpaceSingleGapTestSupport.layout("𗀀𛅰𘬀𬺰𱍐丽あＡ", []);
        TracedAssertions.assertEqualsInt(8, east.clusters.length);
        for (i in 0...east.debug.fontDecisions.length)
            TracedAssertions.assertEqualsRendered("cjk-primary", east.debug.fontDecisions[i].fontKey);
        TracedAssertions.assertEqualsRendered(new TextRange(0, 2).toString(), LayoutQueries.getSelectionWordBoundary(east, 0).toString());
        final rtl = AutoSpaceSingleGapTestSupport.layout("عبאב", []);
        TracedAssertions.assertEqualsInt(4, rtl.clusters.length);
        for (i in 0...rtl.debug.fontDecisions.length) {
            final d = rtl.debug.fontDecisions[i];
            TracedAssertions.assertEqualsRendered("symbol-fallback", d.fontKey);
            TracedAssertions.assertTrue(d.reason.indexOf("RightToLeftScriptPendingBidi") >= 0);
        }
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
