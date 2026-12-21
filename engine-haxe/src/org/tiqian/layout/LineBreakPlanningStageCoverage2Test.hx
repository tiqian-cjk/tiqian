package org.tiqian.layout;

import org.tiqian.core.TiqianError;
import org.tiqian.core.CoreTestSupport;
import org.tiqian.core.*;
import org.tiqian.font.FontRole;
import org.tiqian.font.FontPolicy.FontDecision;
import org.tiqian.font.FontPolicy.FontCandidate;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier;
import org.tiqian.layout.LineBreakPlanningStage.ParagraphLayoutPrep;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

class LineBreakPlanningStageCoverage2Test {
    @:test public static function testAdjustableInlineBoundaryRightClustersNoStretchBoundaries():Void {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testAdjustableInlineBoundaryRightClustersNoStretchBoundaries");
        final p = LineBreakPlanningStageCoverage2TestSupport.prep("中文字符排版");
        final r = CoreTestSupport.expectOk(LineBreakPlanningStageCoverage2TestSupport.plan(LineBreakPlanningStageCoverage2TestSupport.withPrep(p, null, null, null, null, null,
            LineBreakPlanningStageCoverage2TestSupport.setUniform(), LineBreakPlanningStageCoverage2TestSupport.mapAtom())), "plan");
        TracedAssertions.assertTrue(r.lineSolution.lines.length > 0);
    }

    @:test public static function testAsciiPointMarkKinsokuLineStart():Void {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testAsciiPointMarkKinsokuLineStart");
        TracedAssertions.assertTrue(LineBreakPlanningStageCoverage2TestSupport.layout("hello, world", 50).lines.length > 0);
    }

    @:test public static function testClusterCrossesFontDecisionThrows():Void {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testClusterCrossesFontDecisionThrows");
        final p = LineBreakPlanningStageCoverage2TestSupport.prep("abcdef");
        final c = new Cluster(CoreTestSupport.textRange(0, 5), "abcde", "test", 50);
        final d = new FontDecision(CoreTestSupport.textRange(0, 3), new FontCandidate("test", "test", FontRole.WesternText), FontRole.WesternText, "test");
        final e = TracedAssertions.assertFailsWith(null,
            () -> LineBreakPlanningStageCoverage2TestSupport.plan(LineBreakPlanningStageCoverage2TestSupport.withPrep(p, [c], [c], [d])));
        var eMsg = "null";
        if (e != null)
            eMsg = TiqianErrors.message(e);
        TracedAssertions.assertTrue(e != null && eMsg.indexOf("crosses font decision") >= 0, eMsg);
    }

    @:test public static function testEmergencyTrackingBoundaryWhitespaceAndEmpty():Void {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testEmergencyTrackingBoundaryWhitespaceAndEmpty");
        final p = LineBreakPlanningStageCoverage2TestSupport.prep("ab");
        final cs = [
            new Cluster(CoreTestSupport.textRange(0, 0), "", "test", 0),
            new Cluster(CoreTestSupport.textRange(0, 1), "a", "test", 10),
            new Cluster(CoreTestSupport.textRange(1, 1), "", "test", 0),
            new Cluster(CoreTestSupport.textRange(1, 2), "b", "test", 10)
        ];
        final e = new EmergencyTrackingEligibilityDecisionInfo(CoreTestSupport.textRange(0, 2), "ab", "reason");
        TracedAssertions.assertTrue(CoreTestSupport.expectOk(LineBreakPlanningStageCoverage2TestSupport.plan(LineBreakPlanningStageCoverage2TestSupport.withPrep(p, cs, cs, null, null,
            [e])), "plan")
            .lineSolution.lines.length > 0);
    }

    @:test public static function testEmergencyTrackingEligibilityDecisionsBranches():Void {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testEmergencyTrackingEligibilityDecisionsBranches");
        final p = LineBreakPlanningStageCoverage2TestSupport.prep("中文字符");
        final es = [
            new EmergencyTrackingEligibilityDecisionInfo(CoreTestSupport.textRange(100, 200), "unmapped", "reason"),
            new EmergencyTrackingEligibilityDecisionInfo(CoreTestSupport.textRange(0, 4), "中文字符", "validReason"),
            new EmergencyTrackingEligibilityDecisionInfo(CoreTestSupport.textRange(0, 4), "中文字符", "duplicateReason")
        ];
        TracedAssertions.assertTrue(CoreTestSupport.expectOk(LineBreakPlanningStageCoverage2TestSupport.plan(LineBreakPlanningStageCoverage2TestSupport.withPrep(p, null, null, null,
            null, es)), "plan")
            .lineSolution.lines.length > 0);
    }

    @:test public static function testFontDecisionWithNoMatchingClustersUsesTextSubstring():Void {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testFontDecisionWithNoMatchingClustersUsesTextSubstring");
        final p = LineBreakPlanningStageCoverage2TestSupport.prep("abcdef");
        final d = new FontDecision(CoreTestSupport.textRange(4, 6), new FontCandidate("test", "test", FontRole.WesternText), FontRole.WesternText, "test");
        final c = new Cluster(CoreTestSupport.textRange(0, 2), "ab", "test", 20);
        final r = CoreTestSupport.expectOk(LineBreakPlanningStageCoverage2TestSupport.plan(LineBreakPlanningStageCoverage2TestSupport.withPrep(p, [c], [c], [d])), "plan");
        TracedAssertions.assertEquals(1, r.metricDecisions.length);
        TracedAssertions.assertEqualsString("ef", r.metricDecisions[0].request.faceSelectionText);
    }

    @:test public static function testInlineObjectKinsokuLineStart():Void {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testInlineObjectKinsokuLineStart");
        TracedAssertions.assertTrue(LineBreakPlanningStageCoverage2TestSupport.layout("\uFFFChello", 50, [new InlineObjectSpan(CoreTestSupport.textRange(0, 1), 16, 8, 8)])
            .lines.length > 0);
    }

    @:test public static function testProgressiveBreakOffsetsUnmappedClusterIndex():Void {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testProgressiveBreakOffsetsUnmappedClusterIndex");
        final p = LineBreakPlanningStageCoverage2TestSupport.prep("abc");
        final r = CoreTestSupport.expectOk(LineBreakPlanningStageCoverage2TestSupport.plan(LineBreakPlanningStageCoverage2TestSupport.withPrep(p, null, null, null,
            LineBreakPlanningStageCoverage2TestSupport.mapOpp())), "plan");
        TracedAssertions.assertTrue(r.progressiveBreakOpportunities.size() == 0);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("LineBreakPlanningStageCoverage2Test");
    }
}
