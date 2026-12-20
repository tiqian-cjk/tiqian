package org.tiqian.layout;

import std.Result;
import org.tiqian.core.IntRange;
import org.tiqian.core.TextRange;
import org.tiqian.core.LineEndReason;
import org.tiqian.test.trace.TracedAssertions;
import std.SortedSet;
import org.tiqian.layout.LineOptimization.LineCandidate;
import org.tiqian.layout.LineOptimization.RepairOption;
import org.tiqian.layout.LineOptimization.RepairCandidate;
import org.tiqian.layout.PunctuationModel.Glue;
import org.tiqian.layout.PunctuationModel.GlueKind;

class LayoutTestSupport {
    public static function glue(kind:GlueKind, min:Float, natural:Float, max:Float, priority:Int, penalty:Int):Glue {
        var out:Null<Glue> = null;
        switch (Glue.create(kind, min, natural, max, priority, penalty)) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, "Glue.create failed: " + Std.string(e));
        }
        return cast(out, Glue);
    }
    public static function lineCandidate(clusterRange:IntRange, sourceRange:TextRange, naturalWidth:Float, adjustedWidth:Float,
            ?endReason:Null<LineEndReason>, ?repair:Null<RepairOption>, ?repairCandidates:Null<Array<RepairCandidate>>,
            ?hangingClusterIndices:Null<SortedSet<Int>>):LineCandidate {
        var out:Null<LineCandidate> = null;
        switch (LineCandidate.create(clusterRange, sourceRange, naturalWidth, adjustedWidth, endReason, repair, repairCandidates, hangingClusterIndices)) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, "LineCandidate.create failed: " + Std.string(e));
        }
        return cast(out, LineCandidate);
    }

    public static function paragraphDpLineBreaker(?candidateWindow:Int, ?raggednessWeight:Float, ?kinsoku:KinsokuRule, ?pushInPenalty:Int,
            ?carryPreviousPenalty:Int, ?leaveRaggedPenalty:Int, ?syntheticHyphenBreakPenalty:Float, ?consecutiveSyntheticHyphenPenalty:Float,
            ?consecutiveStretchPenalty:Float, ?compressionVisibility:Float):ParagraphDpLineBreaker {
        var out:Null<ParagraphDpLineBreaker> = null;
        switch (ParagraphDpLineBreaker.create(candidateWindow, raggednessWeight, kinsoku, pushInPenalty, carryPreviousPenalty, leaveRaggedPenalty,
            syntheticHyphenBreakPenalty, consecutiveSyntheticHyphenPenalty, consecutiveStretchPenalty, compressionVisibility)) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, "ParagraphDpLineBreaker.create failed: " + Std.string(e));
        }
        return cast(out, ParagraphDpLineBreaker);
    }
}
