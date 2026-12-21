package org.tiqian.layout;

import org.tiqian.core.TiqianError;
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

import org.tiqian.core.TextRange;
import std.Result;
class LineBreakPlanningStageCoverage2Test {
    @:test public static function testAdjustableInlineBoundaryRightClustersNoStretchBoundaries():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testAdjustableInlineBoundaryRightClustersNoStretchBoundaries");
        final p = ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.prep("中文字符排版"));
        final r = ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.plan(LineBreakPlanningStageCoverage2TestSupport.withPrep(p, null, null, null, null, null,
            LineBreakPlanningStageCoverage2TestSupport.setUniform(), ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.mapAtom()))));
        TracedAssertions.assertTrue(r.lineSolution.lines.length > 0);
    
        return Ok(true);
    }

    @:test public static function testAsciiPointMarkKinsokuLineStart():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testAsciiPointMarkKinsokuLineStart");
        TracedAssertions.assertTrue(ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.layout("hello, world", 50)).lines.length > 0);
    
        return Ok(true);
    }

    @:test public static function testClusterCrossesFontDecisionThrows():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testClusterCrossesFontDecisionThrows");
        final p = ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.prep("abcdef"));
        final c = new Cluster(ResultTools.propagate(TextRange.create(0, 5)), "abcde", "test", 50);
        final d = new FontDecision(ResultTools.propagate(TextRange.create(0, 3)), new FontCandidate("test", "test", FontRole.WesternText), FontRole.WesternText, "test");
        final e = TracedAssertions.assertFailsWith(null,
            () -> LineBreakPlanningStageCoverage2TestSupport.plan(LineBreakPlanningStageCoverage2TestSupport.withPrep(p, [c], [c], [d])));
        var eMsg = "null";
        if (e != null)
            eMsg = TiqianErrors.message(e);
        TracedAssertions.assertTrue(e != null && eMsg.indexOf("crosses font decision") >= 0, eMsg);
    
        return Ok(true);
    }

    @:test public static function testEmergencyTrackingBoundaryWhitespaceAndEmpty():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testEmergencyTrackingBoundaryWhitespaceAndEmpty");
        final p = ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.prep("ab"));
        final cs = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 0)), "", "test", 0),
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "test", 10),
            new Cluster(ResultTools.propagate(TextRange.create(1, 1)), "", "test", 0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", "test", 10)
        ];
        final e = new EmergencyTrackingEligibilityDecisionInfo(ResultTools.propagate(TextRange.create(0, 2)), "ab", "reason");
        TracedAssertions.assertTrue(ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.plan(LineBreakPlanningStageCoverage2TestSupport.withPrep(p, cs, cs, null, null,
            [e])))
            .lineSolution.lines.length > 0);
    
        return Ok(true);
    }

    @:test public static function testEmergencyTrackingEligibilityDecisionsBranches():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testEmergencyTrackingEligibilityDecisionsBranches");
        final p = ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.prep("中文字符"));
        final es = [
            new EmergencyTrackingEligibilityDecisionInfo(ResultTools.propagate(TextRange.create(100, 200)), "unmapped", "reason"),
            new EmergencyTrackingEligibilityDecisionInfo(ResultTools.propagate(TextRange.create(0, 4)), "中文字符", "validReason"),
            new EmergencyTrackingEligibilityDecisionInfo(ResultTools.propagate(TextRange.create(0, 4)), "中文字符", "duplicateReason")
        ];
        TracedAssertions.assertTrue(ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.plan(LineBreakPlanningStageCoverage2TestSupport.withPrep(p, null, null, null,
            null, es)))
            .lineSolution.lines.length > 0);
    
        return Ok(true);
    }

    @:test public static function testFontDecisionWithNoMatchingClustersUsesTextSubstring():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testFontDecisionWithNoMatchingClustersUsesTextSubstring");
        final p = ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.prep("abcdef"));
        final d = new FontDecision(ResultTools.propagate(TextRange.create(4, 6)), new FontCandidate("test", "test", FontRole.WesternText), FontRole.WesternText, "test");
        final c = new Cluster(ResultTools.propagate(TextRange.create(0, 2)), "ab", "test", 20);
        final r = ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.plan(LineBreakPlanningStageCoverage2TestSupport.withPrep(p, [c], [c], [d])));
        TracedAssertions.assertEquals(1, r.metricDecisions.length);
        TracedAssertions.assertEqualsString("ef", r.metricDecisions[0].request.faceSelectionText);
    
        return Ok(true);
    }

    @:test public static function testInlineObjectKinsokuLineStart():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testInlineObjectKinsokuLineStart");
        TracedAssertions.assertTrue(ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.layout("\uFFFChello", 50, [new InlineObjectSpan(ResultTools.propagate(TextRange.create(0, 1)), 16, 8, 8)]))
            .lines.length > 0);
    
        return Ok(true);
    }

    @:test public static function testProgressiveBreakOffsetsUnmappedClusterIndex():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineBreakPlanningStageCoverage2Test");
        t.section("testProgressiveBreakOffsetsUnmappedClusterIndex");
        final p = ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.prep("abc"));
        final r = ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.plan(LineBreakPlanningStageCoverage2TestSupport.withPrep(p, null, null, null,
            ResultTools.propagate(LineBreakPlanningStageCoverage2TestSupport.mapOpp()))));
        TracedAssertions.assertTrue(r.progressiveBreakOpportunities.size() == 0);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("LineBreakPlanningStageCoverage2Test");
    }
}
