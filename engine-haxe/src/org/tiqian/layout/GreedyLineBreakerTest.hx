package org.tiqian.layout;
import org.tiqian.core.Cluster;
import org.tiqian.core.IntRange;
import org.tiqian.core.TextRange;
import org.tiqian.layout.LineOptimization.RepairOption;
import org.tiqian.layout.LineOptimization.RepairCandidate;
import org.tiqian.layout.LineOptimization.PushInAllocation;
import org.tiqian.layout.LineBreaker.GreedyLineBreaker;
import org.tiqian.layout.KinsokuRule;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkChannel;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;
import std.SortedSet;

import org.tiqian.core.TiqianError;
import std.Result;
/**
 * Haxe port of Kotlin GreedyLineBreakerTest.kt. Every test opens its golden
 * trace section through GreedyLineBreakerTestSupport.start and asserts the
 * same values in the same order as the Kotlin original.
 */
class GreedyLineBreakerTest {
    @:test public static function emptyInputProducesNoLines():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("emptyInputProducesNoLines");
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines([], [], 100));
        Test.equals(0, solution.lines.length);
    
        return Ok(true);
    }

    @:test public static function singleClusterFitsOnOneLine():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("singleClusterFitsOnOneLine");
        final clusters = [ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "\u4E2D", 16))];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 64));
        Test.equals(1, solution.lines.length);
        final line = solution.lines[0];
        Test.equals((new IntRange(0, 0)).start, line.clusterRange.start);
        Test.equals((new IntRange(0, 0)).end, line.clusterRange.end);
        Test.equals("TextRange(start=0, end=1)", GreedyLineBreakerTestSupport.textRange(line.sourceRange));
        Test.equals(16.0, line.naturalWidth);
        Test.equals(16.0, line.adjustedWidth);
    
        return Ok(true);
    }

    @:test public static function fillsLineUntilOverflowThenStartsNewLine():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("fillsLineUntilOverflowThenStartsNewLine");
        final clusters = ResultTools.propagate(GreedyLineBreakerTestSupport.clustersX(5));
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 48));
        Test.equals(2.0, solution.lines.length);
        Test.equals((new IntRange(0, 2)).start, (solution.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 2)).end, (solution.lines[0].clusterRange).end);
        Test.equals(48.0, solution.lines[0].adjustedWidth);
        Test.equals((new IntRange(3, 4)).start, (solution.lines[1].clusterRange).start);
        Test.equals((new IntRange(3, 4)).end, (solution.lines[1].clusterRange).end);
        Test.equals(32.0, solution.lines[1].adjustedWidth);
    
        return Ok(true);
    }

    @:test public static function naturalAndAdjustedWidthsTrackIndependently():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("naturalAndAdjustedWidthsTrackIndependently");
        final natural = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "\uFF0C", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "\u3002", 16))
        ];
        final adjusted = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "\uFF0C", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "\u3002", 12))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(natural, adjusted, 64));
        final line = solution.lines[0];
        Test.equals(32.0, line.naturalWidth);
        Test.equals(28.0, line.adjustedWidth);
    
        return Ok(true);
    }

    @:test public static function clusterWiderThanMaxWidthGetsOwnLineRatherThanInfiniteLoop():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("clusterWiderThanMaxWidthGetsOwnLineRatherThanInfiniteLoop");
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "\u4E2D", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 8, "English", 112))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 80));
        Test.equals(2.0, solution.lines.length);
        Test.equals((new IntRange(0, 0)).start, (solution.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 0)).end, (solution.lines[0].clusterRange).end);
        Test.equals((new IntRange(1, 1)).start, (solution.lines[1].clusterRange).start);
        Test.equals((new IntRange(1, 1)).end, (solution.lines[1].clusterRange).end);
        Test.equals(112.0, solution.lines[1].adjustedWidth);
    
        return Ok(true);
    }

    @:test public static function kinsokuCarryPreviousMovesPrevClusterToNextLine():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("kinsokuCarryPreviousMovesPrevClusterToNextLine");
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "a", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "b", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(2, 3, "c", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(3, 4, "\u3002", 16))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 48));
        Test.equals(2.0, solution.lines.length);
        Test.equals((new IntRange(0, 1)).start, (solution.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 1)).end, (solution.lines[0].clusterRange).end);
        Test.equals((new IntRange(2, 3)).start, (solution.lines[1].clusterRange).start);
        Test.equals((new IntRange(2, 3)).end, (solution.lines[1].clusterRange).end);
        Test.equals(32.0, solution.lines[0].adjustedWidth);
        Test.equals(32.0, solution.lines[1].adjustedWidth);
        final repair = solution.lines[1].repair;
        Test.equals("true", GreedyLineBreakerTestSupport.repairIs(repair, "CarryPrevious"));
        Test.equals(10.0, solution.totalBadness);
    
        return Ok(true);
    }

    @:test public static function kinsokuPushesForbiddenPunctuationIntoPreviousLineWhenGlueCapacityCoversOverflow():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("kinsokuPushesForbiddenPunctuationIntoPreviousLineWhenGlueCapacityCoversOverflow");
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "a", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "b", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(2, 3, "c", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(3, 4, "\u3002", 16))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 60, [new ShrinkOpportunity(3, 6, 4, ShrinkChannel.TrailingGlue)]));
        Test.equals(1, solution.lines.length);
        final line = solution.lines[0];
        Test.equals((new IntRange(0, 3)).start, line.clusterRange.start);
        Test.equals((new IntRange(0, 3)).end, line.clusterRange.end);
        Test.equals(64.0, line.naturalWidth);
        Test.equals(60.0, line.adjustedWidth);
        final repair = line.repair;
        Test.equals("true", GreedyLineBreakerTestSupport.repairIs(repair, "PushIn"));
        Test.equals(3, GreedyLineBreakerTestSupport.pushInOffenderClusterIndex(repair));
        Test.equals(4.0, GreedyLineBreakerTestSupport.pushInTotalShrink(repair));
        Test.equals(4.0, GreedyLineBreakerTestSupport.pushInTotalAvailableCapacity(repair));
        Test.equals([3], GreedyLineBreakerTestSupport.allocationClusterIndices(GreedyLineBreakerTestSupport.pushInAllocations(repair)));
        Test.equals(4.0, GreedyLineBreakerTestSupport.pushInAllocations(repair)[0].shrink);
        Test.equals(4.0, GreedyLineBreakerTestSupport.pushInAllocations(repair)[0].availableCapacity);
        Test.equals(1, line.repairCandidates.length);
        Test.equals("PushIn", line.repairCandidates[0].kind);
        Test.equals("true", line.repairCandidates[0].accepted ? "true" : "false");
        Test.equals(2.0, solution.totalBadness);
    
        return Ok(true);
    }

    @:test public static function kinsokuCarriesPreviousWhenPushInCapacityCannotCoverOverflow():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("kinsokuCarriesPreviousWhenPushInCapacityCannotCoverOverflow");
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "a", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "b", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(2, 3, "c", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(3, 4, "\u3002", 16))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 59, [new ShrinkOpportunity(3, 6, 4, ShrinkChannel.TrailingGlue)]));
        Test.equals(2.0, solution.lines.length);
        Test.equals((new IntRange(0, 1)).start, (solution.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 1)).end, (solution.lines[0].clusterRange).end);
        Test.equals((new IntRange(2, 3)).start, (solution.lines[1].clusterRange).start);
        Test.equals((new IntRange(2, 3)).end, (solution.lines[1].clusterRange).end);
        Test.equals("true", GreedyLineBreakerTestSupport.repairIs(solution.lines[1].repair, "CarryPrevious"));
        Test.equals(2, solution.lines[1].repairCandidates.length);
        Test.equals("PushIn", solution.lines[1].repairCandidates[0].kind);
        Test.equals("false", solution.lines[1].repairCandidates[0].accepted ? "true" : "false");
        Test.equals("insufficient-capacity", solution.lines[1].repairCandidates[0].rejectionReason);
        Test.equals("CarryPrevious", solution.lines[1].repairCandidates[1].kind);
        Test.equals("true", solution.lines[1].repairCandidates[1].accepted ? "true" : "false");
    
        return Ok(true);
    }

    @:test public static function kinsokuRejectsCarryPreviousWhenCarriedLineWouldOverflow():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("kinsokuRejectsCarryPreviousWhenCarriedLineWouldOverflow");
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "a", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "b", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(2, 3, "c", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(3, 4, "d", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(4, 5, "\u3002", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(5, 6, "e", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(6, 7, "f", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(7, 8, "g", 16))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 64));
        Test.equals(2.0, solution.lines.length);
        Test.equals((new IntRange(0, 3)).start, (solution.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 3)).end, (solution.lines[0].clusterRange).end);
        Test.equals((new IntRange(4, 7)).start, (solution.lines[1].clusterRange).start);
        Test.equals((new IntRange(4, 7)).end, (solution.lines[1].clusterRange).end);
        Test.equals(64.0, solution.lines[1].adjustedWidth);
        Test.equals("true", GreedyLineBreakerTestSupport.repairIs(solution.lines[1].repair, "LeaveRagged"));
        Test.equals(3, solution.lines[1].repairCandidates.length);
        Test.equals("PushIn", solution.lines[1].repairCandidates[0].kind);
        Test.equals("false", solution.lines[1].repairCandidates[0].accepted ? "true" : "false");
        Test.equals("insufficient-capacity", solution.lines[1].repairCandidates[0].rejectionReason);
        Test.equals("CarryPrevious", solution.lines[1].repairCandidates[1].kind);
        Test.equals("false", solution.lines[1].repairCandidates[1].accepted ? "true" : "false");
        Test.equals("carry-overflows", solution.lines[1].repairCandidates[1].rejectionReason);
        Test.equals(3, solution.lines[1].repairCandidates[1].carriedClusterIndex);
        Test.equals("LeaveRagged", solution.lines[1].repairCandidates[2].kind);
        Test.equals("true", solution.lines[1].repairCandidates[2].accepted ? "true" : "false");
        Test.equals(20.0, solution.totalBadness);
    
        return Ok(true);
    }

    @:test public static function kinsokuLeaveRaggedWhenPrevLineIsSingleCluster():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("kinsokuLeaveRaggedWhenPrevLineIsSingleCluster");
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 7, "English", 112)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(7, 8, "\u3002", 16))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 64));
        Test.equals(2, solution.lines.length);
        final repair = solution.lines[1].repair;
        Test.equals("true", GreedyLineBreakerTestSupport.repairIs(repair, "LeaveRagged"));
        Test.equals(20.0, solution.totalBadness);
    
        return Ok(true);
    }

    @:test public static function customKinsokuRuleOverridesDefault():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("customKinsokuRuleOverridesDefault");
        final breaker = new GreedyLineBreaker(new NeverForbiddingKinsokuRule());
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "a", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "b", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(2, 3, "c", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(3, 4, "\u3002", 16))
        ];
        final solution = ResultTools.propagate(breaker.breakLines(clusters, clusters, 48));
        Test.equals(2, solution.lines.length);
        Test.equals("-", GreedyLineBreakerTestSupport.repairKind(solution.lines[1].repair));
        Test.equals(0.0, solution.totalBadness);
    
        return Ok(true);
    }

    @:test public static function misalignedClusterListsThrow():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("misalignedClusterListsThrow");
        final a = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "\u4E2D", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "\u6587", 16))
        ];
        final b = [ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "\u4E2D", 16))];
        Test.expectErr({
            new GreedyLineBreaker().breakLines(a, b, 100);
        });
    
        return Ok(true);
    }

    @:test public static function hangsPauseStopPastMeasureWhenEnabledAndPushInCannotFit():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("hangsPauseStopPastMeasureWhenEnabledAndPushInCannotFit");
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "a", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "b", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(2, 3, "c", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(3, 4, "d", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(4, 5, "\u3002", 16))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 64, null, null, 0.0, GreedyLineBreakerTestSupport.setInts([4])));
        Test.equals(1, solution.lines.length);
        final line = solution.lines[0];
        Test.equals((new IntRange(0, 4)).start, line.clusterRange.start);
        Test.equals((new IntRange(0, 4)).end, line.clusterRange.end);
        Test.equals(4, line.hangingClusterIndex);
        Test.equals(64.0, line.adjustedWidth);
        final repair = line.repair;
        Test.equals("true", GreedyLineBreakerTestSupport.repairIs(repair, "Hang"));
        Test.equals(4, GreedyLineBreakerTestSupport.hangOffenderClusterIndex(repair));
        var candidate:RepairCandidate = null;
        var ci = 0;
        while (ci < line.repairCandidates.length) {
            if (line.repairCandidates[ci].kind == "Hang") {
                candidate = line.repairCandidates[ci];
                break;
            }
            ci++;
        }
        Test.equals("true", candidate != null && candidate.accepted ? "true" : "false");
    
        return Ok(true);
    }

    @:test public static function doesNotHangWhenDisabled():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("doesNotHangWhenDisabled");
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "a", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "b", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(2, 3, "c", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(3, 4, "d", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(4, 5, "\u3002", 16))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 64));
        Test.equals(2, solution.lines.length);
        Test.equals(null, solution.lines[0].hangingClusterIndex);
        Test.equals("true", GreedyLineBreakerTestSupport.repairIs(solution.lines[1].repair, "CarryPrevious"));
    
        return Ok(true);
    }

    @:test public static function pushInStillPreferredOverHangWhenGlueCovers():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("pushInStillPreferredOverHangWhenGlueCovers");
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "a", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "b", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(2, 3, "c", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(3, 4, "\u3002", 16))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 60, [new ShrinkOpportunity(3, 6, 8, ShrinkChannel.TrailingGlue)], null, 0.0,
            GreedyLineBreakerTestSupport.setInts([3])));
        Test.equals(1, solution.lines.length);
        Test.equals(null, solution.lines[0].hangingClusterIndex);
        Test.equals("true", GreedyLineBreakerTestSupport.repairIs(solution.lines[0].repair, "PushIn"));
    
        return Ok(true);
    }

    @:test public static function retreatsBreakSoLineDoesNotEndOnOpeningMark():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("retreatsBreakSoLineDoesNotEndOnOpeningMark");
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "\u4E2D", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "\u4E2D", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(2, 3, "\uFF08", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(3, 4, "\u4E2D", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(4, 5, "\u4E2D", 16))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 48, null, null, 0.0, null, null, null,
            GreedyLineBreakerTestSupport.setInts([2])));
        Test.equals(2, solution.lines.length);
        Test.equals((new IntRange(0, 1)).start, (solution.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 1)).end, (solution.lines[0].clusterRange).end);
        Test.equals((new IntRange(2, 4)).start, (solution.lines[1].clusterRange).start);
        Test.equals((new IntRange(2, 4)).end, (solution.lines[1].clusterRange).end);
        final repair = solution.lines[0].repair;
        Test.equals("true", GreedyLineBreakerTestSupport.repairIs(repair, "CarryNext"));
        Test.equals(2, GreedyLineBreakerTestSupport.carryNextMovedClusterIndex(repair));
    
        return Ok(true);
    }

    @:test public static function keepsOpenerAtLineEndWhenItIsTheLineSoleCluster():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("keepsOpenerAtLineEndWhenItIsTheLineSoleCluster");
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "\uFF08", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "\u4E2D", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(2, 3, "\u4E2D", 16))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 16, null, null, 0.0, null, null, null,
            GreedyLineBreakerTestSupport.setInts([0])));
        Test.equals((new IntRange(0, 0)).start, (solution.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 0)).end, (solution.lines[0].clusterRange).end);
        Test.equals("-", GreedyLineBreakerTestSupport.repairKind(solution.lines[0].repair));
    
        return Ok(true);
    }

    @:test public static function mandatoryBreakClosesLineAndPreservesTrailingEmptyLine():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("mandatoryBreakClosesLineAndPreservesTrailingEmptyLine");
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "\u4E2D", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "\n", 0, ""))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 160, null, null, 0.0, null, null, null, null, null, null, null, null, 0.0,
            false, 1.0, GreedyLineBreakerTestSupport.setInts([1])));
        Test.equals(2, solution.lines.length);
        Test.equals((new IntRange(0, 1)).start, (solution.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 1)).end, (solution.lines[0].clusterRange).end);
        Test.equals("MandatoryBreak", Std.string(solution.lines[0].endReason));
        Test.equals("TextRange(start=2, end=2)", GreedyLineBreakerTestSupport.textRange(solution.lines[1].sourceRange));
        Test.equals("ParagraphEnd", Std.string(solution.lines[1].endReason));
    
        return Ok(true);
    }

    @:test public static function mandatoryBreakBlocksKinsokuRepairAcrossBoundary():Result<Bool, TiqianError> {
        GreedyLineBreakerTestSupport.start("mandatoryBreakBlocksKinsokuRepairAcrossBoundary");
        final clusters = [
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(0, 1, "\u4E2D", 16)),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(1, 2, "\n", 0, "")),
            ResultTools.propagate(GreedyLineBreakerTestSupport.cluster(2, 3, "\u3002", 16))
        ];
        final solution = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 160, null, null, 0.0, null, null, null, null, null, null, null, null, 0.0,
            false, 1.0, GreedyLineBreakerTestSupport.setInts([1])));
        Test.equals(2, solution.lines.length);
        Test.equals((new IntRange(0, 1)).start, (solution.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 1)).end, (solution.lines[0].clusterRange).end);
        Test.equals((new IntRange(2, 2)).start, (solution.lines[1].clusterRange).start);
        Test.equals((new IntRange(2, 2)).end, (solution.lines[1].clusterRange).end);
        Test.equals("-", GreedyLineBreakerTestSupport.repairKind(solution.lines[1].repair));
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("GreedyLineBreakerTest");
    }
}

class GreedyLineBreakerTestSupport {
    public static function cluster(start:Int, end:Int, text:String, advance:Float, ?displayText:Null<String>):Result<Cluster, TiqianError>
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(start, end)), text, "test", advance, displayText));

    public static function clustersX(count:Int):Result<Array<Cluster>, TiqianError> {
        final out:Array<Cluster> = [];
        var i = 0;
        while (i < count) {
            out.push(ResultTools.propagate(cluster(i, i + 1, "x", 16)));
            i++;
        }
        return Ok(out);
    }

    public static function setInts(values:Array<Int>):SortedSet<Int> {
        final b = SortedSet.builder();
        var i = 0;
        while (i < values.length) {
            b.put(values[i]);
            i++;
        }
        return b.build();
    }

    public static function repairIs(o:Null<RepairOption>, name:String):String
        return repairKind(o) == name ? "true" : "false";

    public static function repairKind(o:Null<RepairOption>):String {
        if (o == null)
            return "-";
        final v:RepairOption = o;
        return switch (v) {
            case PushIn(_, _, _, _, _, _): "PushIn";
            case Hang(_, _, _): "Hang";
            case CarryPrevious(_, _, _, _): "CarryPrevious";
            case CarryNext(_, _, _): "CarryNext";
            case LeaveRagged(_, _, _): "LeaveRagged";
        };
    }

    public static function pushInOffenderClusterIndex(o:Null<RepairOption>):Int {
        if (o == null)
            return -1;
        final v:RepairOption = o;
        return switch (v) {
            case PushIn(_, _, offenderClusterIndex, _, _, _): offenderClusterIndex;
            case Hang(_, _, _): -1;
            case CarryPrevious(_, _, _, _): -1;
            case CarryNext(_, _, _): -1;
            case LeaveRagged(_, _, _): -1;
        };
    }

    public static function pushInTotalShrink(o:Null<RepairOption>):Float {
        if (o == null)
            return -1;
        final v:RepairOption = o;
        return switch (v) {
            case PushIn(_, _, _, _, totalShrink, _): totalShrink;
            case Hang(_, _, _): -1;
            case CarryPrevious(_, _, _, _): -1;
            case CarryNext(_, _, _): -1;
            case LeaveRagged(_, _, _): -1;
        };
    }

    public static function pushInTotalAvailableCapacity(o:Null<RepairOption>):Float {
        if (o == null)
            return -1;
        final v:RepairOption = o;
        return switch (v) {
            case PushIn(_, _, _, _, _, totalAvailableCapacity): totalAvailableCapacity;
            case Hang(_, _, _): -1;
            case CarryPrevious(_, _, _, _): -1;
            case CarryNext(_, _, _): -1;
            case LeaveRagged(_, _, _): -1;
        };
    }

    public static function pushInAllocations(o:Null<RepairOption>):Array<PushInAllocation> {
        if (o == null)
            return [];
        final v:RepairOption = o;
        return switch (v) {
            case PushIn(_, _, _, allocations, _, _): allocations;
            case Hang(_, _, _): [];
            case CarryPrevious(_, _, _, _): [];
            case CarryNext(_, _, _): [];
            case LeaveRagged(_, _, _): [];
        };
    }

    public static function hangOffenderClusterIndex(o:Null<RepairOption>):Int {
        if (o == null)
            return -1;
        final v:RepairOption = o;
        return switch (v) {
            case Hang(_, _, offenderClusterIndex): offenderClusterIndex;
            case PushIn(_, _, _, _, _, _): -1;
            case CarryPrevious(_, _, _, _): -1;
            case CarryNext(_, _, _): -1;
            case LeaveRagged(_, _, _): -1;
        };
    }

    public static function carryNextMovedClusterIndex(o:Null<RepairOption>):Int {
        if (o == null)
            return -1;
        final v:RepairOption = o;
        return switch (v) {
            case CarryNext(_, _, movedClusterIndex): movedClusterIndex;
            case PushIn(_, _, _, _, _, _): -1;
            case Hang(_, _, _): -1;
            case CarryPrevious(_, _, _, _): -1;
            case LeaveRagged(_, _, _): -1;
        };
    }

    public static function allocationClusterIndices(allocations:Array<PushInAllocation>):Array<Int> {
        final out:Array<Int> = [];
        var i = 0;
        while (i < allocations.length) {
            out.push(allocations[i].clusterIndex);
            i++;
        }
        return out;
    }

    public static function textRange(r:TextRange):String
        return "TextRange(start=" + r.start + ", end=" + r.end + ")";

    public static function start(n:String):Void
        new TestTraceRecorder("GreedyLineBreakerTest").section(n);
}

class NeverForbiddingKinsokuRule implements KinsokuRule {
    public function new() {}

    public function forbiddenAtLineStart(cluster:Cluster):Bool
        return false;

    public function forbiddenAtLineEnd(cluster:Cluster):Bool
        return false;
}
