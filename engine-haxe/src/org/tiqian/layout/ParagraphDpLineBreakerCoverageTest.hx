package org.tiqian.layout;

import std.Result;
import org.tiqian.core.TiqianError;
import org.tiqian.core.*;
import org.tiqian.test.trace.*;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkChannel;
import org.tiqian.layout.ProgressiveBreakDecisions.UnbreakableRanges;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier;
import org.tiqian.layout.LineOptimization.LineSolution;
import org.tiqian.layout.LineOptimization.RepairOption;
import org.tiqian.layout.LineOptimization.RepairOptions;
import std.SortedMap;
import org.tiqian.test.trace.TestTraceRecorder;

import org.tiqian.core.TextRange;
class ParagraphDpLineBreakerCoverageTest {
    @:test public static function emptyClustersReturnAnEmptySolution():Result<Bool, TiqianError> {
        ParagraphDpLineBreakerCoverageTestSupport.rec("emptyClustersReturnAnEmptySolution");
        var s = ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.solve([], 100));
        TracedAssertions.assertTrue(s.lines.length == 0, ParagraphDpLineBreakerTestSupport.linesString(s));
    
        return Ok(true);
    }

    @:test public static function mismatchedNaturalAndAdjustedSizesAreRejected():Result<Bool, TiqianError> {
        ParagraphDpLineBreakerCoverageTestSupport.rec("mismatchedNaturalAndAdjustedSizesAreRejected");
        var e = TracedAssertions.assertFailsWith(null, () -> ResultTools.propagate(ParagraphDpLineBreaker.create()).breakLines(ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.han(2)), ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.han(1)), 100));
        var eMsg = "null";
        if (e != null)
            eMsg = TiqianErrors.message(e);
        TracedAssertions.assertTrue(e != null && eMsg.indexOf("cluster-for-cluster") >= 0, eMsg);
    
        return Ok(true);
    }

    @:test public static function negativeCandidateWindowIsRejected():Void {
        ParagraphDpLineBreakerCoverageTestSupport.rec("negativeCandidateWindowIsRejected");
        var e = TracedAssertions.assertFailsWith(null, () -> ParagraphDpLineBreaker.create(-1));
        var eMsg = "null";
        if (e != null)
            eMsg = TiqianErrors.message(e);
        TracedAssertions.assertTrue(e != null && eMsg.indexOf("non-negative") >= 0, eMsg);
    }

    @:test public static function shrinkPrefixSkipsNonPositiveAndOutOfRangeOpportunities():Result<Bool, TiqianError> {
        ParagraphDpLineBreakerCoverageTestSupport.rec("shrinkPrefixSkipsNonPositiveAndOutOfRangeOpportunities");
        var c = ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.han(4));
        var s = ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.solve(c, 100, [
            new ShrinkOpportunity(1, 2, 0, ShrinkChannel.RawAdvance),
            new ShrinkOpportunity(4, 2, 8, ShrinkChannel.RawAdvance),
            new ShrinkOpportunity(1, 2, 8, ShrinkChannel.RawAdvance)
        ]));
        TracedAssertions.assertEqualsInt(1, s.lines.length, ParagraphDpLineBreakerTestSupport.linesString(s));
        TracedAssertions.assertEqualsIntRange(new IntRange(0, 3), s.lines[0].clusterRange);
    
        return Ok(true);
    }

    @:test public static function lineEndOnlyCapacityFeedsTheCompressedEdgeAtTheLineEnd():Result<Bool, TiqianError> {
        ParagraphDpLineBreakerCoverageTestSupport.rec("lineEndOnlyCapacityFeedsTheCompressedEdgeAtTheLineEnd");
        var c = ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.han(4));
        var s = ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.solve(c, 44, [new ShrinkOpportunity(2, 1, 4, ShrinkChannel.TrailingGlue, true)], null, true, null, null, null, [1]));
        TracedAssertions.assertEqualsIntRange(new IntRange(0, 2), s.lines[0].clusterRange, ParagraphDpLineBreakerTestSupport.linesString(s));
        TracedAssertions.assertTrue(ParagraphDpLineBreakerCoverageTestSupport.pushInReasonStartsWith(s.lines[0].repair, "LineAdjustmentPushIn"), ParagraphDpLineBreakerTestSupport.repairsString(s));
    
        return Ok(true);
    }

    @:test public static function compressedEndsMayReachTheSegmentEnd():Result<Bool, TiqianError> {
        ParagraphDpLineBreakerCoverageTestSupport.rec("compressedEndsMayReachTheSegmentEnd");
        var s = ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.solve(ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.han(3)), 44, [new ShrinkOpportunity(1, 2, 12, ShrinkChannel.RawAdvance)], null, true, null, null, null, [1]));
        TracedAssertions.assertEqualsIntRange(new IntRange(0, 2), s.lines[0].clusterRange, ParagraphDpLineBreakerTestSupport.linesString(s));
        TracedAssertions.assertTrue(ParagraphDpLineBreakerCoverageTestSupport.pushInReasonStartsWith(s.lines[0].repair, "LineAdjustmentPushIn"), ParagraphDpLineBreakerTestSupport.repairsString(s));
        TracedAssertions.assertEqualsRendered("ParagraphEnd", Std.string(s.lines[s.lines.length - 1].endReason));
    
        return Ok(true);
    }

    @:test public static function compressedFinalMandatoryLineUsesTheCompressedCommitBranch():Result<Bool, TiqianError> {
        ParagraphDpLineBreakerCoverageTestSupport.rec("compressedFinalMandatoryLineUsesTheCompressedCommitBranch");
        var s = ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.solve(ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.han(4)), 44, [new ShrinkOpportunity(2, 1, 4, ShrinkChannel.TrailingGlue, true)], [2], true));
        TracedAssertions.assertEqualsIntRange(new IntRange(0, 2), s.lines[0].clusterRange, ParagraphDpLineBreakerTestSupport.linesString(s));
        TracedAssertions.assertEqualsRendered("MandatoryBreak", Std.string(s.lines[0].endReason));
        TracedAssertions.assertTrue(ParagraphDpLineBreakerCoverageTestSupport.pushInReasonStartsWith(s.lines[0].repair, "LineAdjustmentPushIn"), ParagraphDpLineBreakerTestSupport.repairsString(s));
    
        return Ok(true);
    }

    @:test public static function tierPromotionRoutesTheRepairReasonThroughThePromotionCode():Result<Bool, TiqianError> {
        ParagraphDpLineBreakerCoverageTestSupport.rec("tierPromotionRoutesTheRepairReasonThroughThePromotionCode");
        var c = ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.latin());
        var span = ResultTools.propagate(TextRange.create(0, 5));
        var s = ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.solve(c, 80, [new ShrinkOpportunity(2, 2, 5, ShrinkChannel.RawAdvance)], null, true, null,
            ParagraphDpLineBreakerCoverageTestSupport.opp([2, 3], [span, span], [ProgressiveBreakTier.Emergency, ProgressiveBreakTier.Whitespace])));
        TracedAssertions.assertEqualsIntRange(new IntRange(0, 2), s.lines[0].clusterRange, ParagraphDpLineBreakerTestSupport.linesString(s));
        TracedAssertions.assertTrue(ParagraphDpLineBreakerCoverageTestSupport.pushInReasonStartsWith(s.lines[0].repair, "ProgressiveTechnicalTierPromotion"),
            ParagraphDpLineBreakerTestSupport.repairsString(s));
    
        return Ok(true);
    }

    @:test public static function promotionCheckReturnsFalseWhenTheCandidateEndHasNoOpportunity():Result<Bool, TiqianError> {
        ParagraphDpLineBreakerCoverageTestSupport.rec("promotionCheckReturnsFalseWhenTheCandidateEndHasNoOpportunity");
        var c = ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.latin());
        var s = ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.solve(c, 80, [new ShrinkOpportunity(2, 2, 5, ShrinkChannel.RawAdvance)], null, true, null,
            ParagraphDpLineBreakerCoverageTestSupport.opp([2], [ResultTools.propagate(TextRange.create(0, 5))], [ProgressiveBreakTier.Emergency])));
        TracedAssertions.assertEqualsIntRange(new IntRange(0, 1), s.lines[0].clusterRange, ParagraphDpLineBreakerTestSupport.linesString(s));
        TracedAssertions.assertTrue(s.lines[0].repair == null, ParagraphDpLineBreakerTestSupport.repairsString(s));
    
        return Ok(true);
    }

    @:test public static function mandatorySegmentFiltersTheControlBoundaryFromCandidates():Result<Bool, TiqianError> {
        ParagraphDpLineBreakerCoverageTestSupport.rec("mandatorySegmentFiltersTheControlBoundaryFromCandidates");
        var s = ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.solve(ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.han(6)), 32, null, [2]));
        TracedAssertions.assertEqualsIntRange(new IntRange(0, 2), s.lines[0].clusterRange, ParagraphDpLineBreakerTestSupport.linesString(s));
        TracedAssertions.assertEqualsRendered("MandatoryBreak", Std.string(s.lines[0].endReason));
        TracedAssertions.assertEqualsInt(5, s.lines[s.lines.length - 1].clusterRange.end, ParagraphDpLineBreakerTestSupport.linesString(s));
    
        return Ok(true);
    }

    @:test public static function narrowWindowsDropEndsAtOrBelowTheLineStart():Result<Bool, TiqianError> {
        ParagraphDpLineBreakerCoverageTestSupport.rec("narrowWindowsDropEndsAtOrBelowTheLineStart");
        var s = ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.solve(ResultTools.propagate(ParagraphDpLineBreakerCoverageTestSupport.han(4)), 20));
        TracedAssertions.assertEqualsInt(4, s.lines.length, ParagraphDpLineBreakerTestSupport.linesString(s));
        var all = true;
        for (l in s.lines)
            if (l.clusterRange.start != l.clusterRange.end)
                all = false;
        TracedAssertions.assertTrue(all, ParagraphDpLineBreakerTestSupport.rangesString(s));
    
        return Ok(true);
    }

    @:test public static function interfaceDefaultStrategyNameIsCustom():Void {
        ParagraphDpLineBreakerCoverageTestSupport.rec("interfaceDefaultStrategyNameIsCustom");
        var b:LineBreaker = new CustomBreaker();
        TracedAssertions.assertEqualsString("custom", b.strategyName);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ParagraphDpLineBreakerCoverageTest");
    }

}

class CustomBreaker implements LineBreaker {
    public var strategyName(get, never):String;

    function get_strategyName():String
        return "custom";

    public function new() {}

    public function breakLines(n:Array<Cluster>, a:Array<Cluster>, w:Float, ?s:Array<ShrinkOpportunity>, ?u:UnbreakableRanges, i:Float = 0.0,
            ?h:std.SortedSet<Int>, ?e:Array<IntRange>, ?fs:Null<std.SortedSet<Int>>, ?fe:std.SortedSet<Int>, ?hy:std.SortedSet<Int>, ?cj:std.SortedSet<Int>,
            ?mc:Float, ?sw:std.SortedSet<Int>, sc:Float = 0.0, p:Bool = false, bias:Float = 1.0, ?hb:std.SortedSet<Int>, ?nc:std.SortedSet<Int>,
            ?pr:SortedMap<Int, ProgressiveBreakOpportunity>, ?gb:std.SortedSet<Int>, ?na:std.ReadOnlyArray<Float>, ?aa:std.ReadOnlyArray<Float>):Result<LineSolution, TiqianError>
        return Ok(new LineSolution([]));
}
