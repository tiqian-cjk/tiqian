package org.tiqian.layout;
import org.tiqian.core.Cluster;
import org.tiqian.core.IntRange;
import org.tiqian.core.TextRange;
import org.tiqian.layout.LineOptimization.LineCandidate;
import org.tiqian.layout.LineOptimization.RepairOption;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkChannel;
import org.tiqian.layout.ProgressiveBreakDecisions.UnbreakableRanges;
import org.tiqian.layout.LineBreaker.LineBreakerLines;
import org.tiqian.layout.LineBreaker.GreedyLineBreaker;
import org.tiqian.layout.LineBreaker.LookaheadLineBreaker;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;
import std.SortedSet;

import org.tiqian.core.TiqianError;
import std.Result;
class LookaheadLineBreakerTest {
    @:test public static function hangingTailIsExcludedFromFillDensityGeometry():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LookaheadLineBreakerTest");
        testTrace.section("hangingTailIsExcludedFromFillDensityGeometry");
        final line = ResultTools.propagate(LineCandidate.create(new IntRange(0, 2), ResultTools.propagate(TextRange.create(0, 3)), 48.0, 16.0, null, null, null, LookaheadLineBreakerTestSupport.ints([1, 2])));

        Test.equals((new IntRange(0, 0)).start, line.inMeasureClusterRange.start);
        Test.equals((new IntRange(0, 0)).end, line.inMeasureClusterRange.end);
        Test.equals(0.0, LineBreakerLines.lineGapCount(line.inMeasureClusterRange, LookaheadLineBreakerTestSupport.ints([1, 2])));
        Test.equals(0.0, LineBreakerLines.lineAdjustmentDensity(line, 48.0, false, LookaheadLineBreakerTestSupport.ints([1, 2])), "hung point-mark boundaries are not justification gaps");
    
        return Ok(true);
    }

    @:test public static function hangingClustersMustBeAContiguousTrailingSuffix():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LookaheadLineBreakerTest");
        testTrace.section("hangingClustersMustBeAContiguousTrailingSuffix");
        Test.expectErr(LineCandidate.create(new IntRange(0, 2), ResultTools.propagate(TextRange.create(0, 3)), 48.0, 32.0, null, null, null, LookaheadLineBreakerTestSupport.ints([1])));
        return Ok(true);
    }

    @:test public static function compatibilityHangingIndexSkipsATrailingMandatoryBreakControl():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LookaheadLineBreakerTest");
        testTrace.section("compatibilityHangingIndexSkipsATrailingMandatoryBreakControl");
        final line = ResultTools.propagate(LineCandidate.create(new IntRange(0, 2), ResultTools.propagate(TextRange.create(0, 3)), 32.0, 16.0, null, RepairOption.Hang(5, "test", 1), null,
            LookaheadLineBreakerTestSupport.ints([1, 2])));

        Test.equals(1, line.hangingClusterIndex);
    
        return Ok(true);
    }

    @:test public static function emptyInputProducesNoLines():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LookaheadLineBreakerTest");
        testTrace.section("emptyInputProducesNoLines");
        final emptyClusters:Array<Cluster> = [];
        final solution = ResultTools.propagate(new LookaheadLineBreaker().breakLines(emptyClusters, emptyClusters, 100.0));
        Test.equals(0, solution.lines.length);
    
        return Ok(true);
    }

    @:test public static function lookaheadMatchesGreedyWhenShiftingEarlierGivesNoBenefit():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LookaheadLineBreakerTest");
        testTrace.section("lookaheadMatchesGreedyWhenShiftingEarlierGivesNoBenefit");
        final clusters:Array<Cluster> = [];
        for (i in 0...6) {
            clusters.push(ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(i, i + 1, "x", 16.0)));
        }
        final solution = ResultTools.propagate(new LookaheadLineBreaker().breakLines(clusters, clusters, 64.0));

        Test.equals(2.0, solution.lines.length);
        Test.equals((new IntRange(0, 3)).start, (solution.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 3)).end, (solution.lines[0].clusterRange).end);
        Test.equals((new IntRange(4, 5)).start, (solution.lines[1].clusterRange).start);
        Test.equals((new IntRange(4, 5)).end, (solution.lines[1].clusterRange).end);
        Test.equals(0.0, solution.totalBadness);
    
        return Ok(true);
    }

    @:test public static function lookaheadShiftsBreakEarlierToAvoidKinsokuRepair():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LookaheadLineBreakerTest");
        testTrace.section("lookaheadShiftsBreakEarlierToAvoidKinsokuRepair");
        final clusters = [
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(0, 1, "中", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(1, 2, "文", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(2, 3, "中", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(3, 4, "文", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(4, 5, "中", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(5, 6, "文", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(6, 7, "。", 16.0))
        ];

        final greedy = ResultTools.propagate(new GreedyLineBreaker().breakLines(clusters, clusters, 48.0));
        final lookahead = ResultTools.propagate(new LookaheadLineBreaker().breakLines(clusters, clusters, 48.0));

        // Greedy ends up with a CarryPrevious repair.
        Test.equals(3.0, greedy.lines.length);
        Test.equals(true, LookaheadLineBreakerTestSupport.isCarryPrevious(greedy.lines[2].repair));
        Test.equals(10.0, greedy.totalBadness);

        // Lookahead avoids the conflict entirely.
        Test.equals(3.0, lookahead.lines.length);
        Test.ok(lookahead.lines[0].repair == null);
        Test.ok(lookahead.lines[1].repair == null);
        Test.ok(lookahead.lines[2].repair == null);
        Test.equals(0.0, lookahead.totalBadness);

        // Concrete shape: 32 / 48 / 32 instead of greedy's 48 / 32 / 32.
        Test.equals(32.0, lookahead.lines[0].adjustedWidth);
        Test.equals(48.0, lookahead.lines[1].adjustedWidth);
        Test.equals(32.0, lookahead.lines[2].adjustedWidth);
        Test.equals((new IntRange(0, 1)).start, (lookahead.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 1)).end, (lookahead.lines[0].clusterRange).end);
        Test.equals((new IntRange(2, 4)).start, (lookahead.lines[1].clusterRange).start);
        Test.equals((new IntRange(2, 4)).end, (lookahead.lines[1].clusterRange).end);
        Test.equals((new IntRange(5, 6)).start, (lookahead.lines[2].clusterRange).start);
        Test.equals((new IntRange(5, 6)).end, (lookahead.lines[2].clusterRange).end);
    
        return Ok(true);
    }

    @:test public static function lookaheadKeepsGreedyBreakWhenPushInGlueCoversRepair():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LookaheadLineBreakerTest");
        testTrace.section("lookaheadKeepsGreedyBreakWhenPushInGlueCoversRepair");
        final clusters = [
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(0, 1, "中", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(1, 2, "文", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(2, 3, "中", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(3, 4, "。", 16.0))
        ];
        final solution = ResultTools.propagate(new LookaheadLineBreaker().breakLines(clusters, clusters, 60.0, [new ShrinkOpportunity(3, 6, 4.0, ShrinkChannel.TrailingGlue)]));

        Test.equals(1, solution.lines.length);
        final line = solution.lines[0];
        Test.equals((new IntRange(0, 3)).start, line.clusterRange.start);
        Test.equals((new IntRange(0, 3)).end, line.clusterRange.end);
        Test.equals(60.0, line.adjustedWidth);
        Test.equals(true, LookaheadLineBreakerTestSupport.isPushIn(line.repair));
        Test.equals(2.0, solution.totalBadness);
    
        return Ok(true);
    }

    @:test public static function lookaheadScoresFuturePushInBeforeChoosingEarlierBreak():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LookaheadLineBreakerTest");
        testTrace.section("lookaheadScoresFuturePushInBeforeChoosingEarlierBreak");
        final clusters = [
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(0, 1, "中", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(1, 2, "文", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(2, 3, "中", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(3, 4, "文", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(4, 5, "中", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(5, 6, "文", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(6, 7, "。", 16.0))
        ];
        final solution = ResultTools.propagate(new LookaheadLineBreaker().breakLines(clusters, clusters, 60.0, [new ShrinkOpportunity(6, 6, 4.0, ShrinkChannel.TrailingGlue)]));

        Test.equals(2.0, solution.lines.length);
        Test.equals((new IntRange(0, 2)).start, (solution.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 2)).end, (solution.lines[0].clusterRange).end);
        Test.equals((new IntRange(3, 6)).start, (solution.lines[1].clusterRange).start);
        Test.equals((new IntRange(3, 6)).end, (solution.lines[1].clusterRange).end);
        Test.equals(60.0, solution.lines[1].adjustedWidth);
        Test.equals(true, LookaheadLineBreakerTestSupport.isPushIn(solution.lines[1].repair));
        Test.equals(2.0, solution.totalBadness);
    
        return Ok(true);
    }

    @:test public static function lookaheadFallsBackToGreedyWhenAlternativesAreWorse():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LookaheadLineBreakerTest");
        testTrace.section("lookaheadFallsBackToGreedyWhenAlternativesAreWorse");
        final clusters:Array<Cluster> = [];
        for (i in 0...9) {
            clusters.push(ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(i, i + 1, "x", 16.0)));
        }
        final solution = ResultTools.propagate(new LookaheadLineBreaker().breakLines(clusters, clusters, 64.0));

        Test.equals(3.0, solution.lines.length);
        Test.equals((new IntRange(0, 3)).start, (solution.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 3)).end, (solution.lines[0].clusterRange).end);
        Test.equals((new IntRange(4, 7)).start, (solution.lines[1].clusterRange).start);
        Test.equals((new IntRange(4, 7)).end, (solution.lines[1].clusterRange).end);
        Test.equals((new IntRange(8, 8)).start, (solution.lines[2].clusterRange).start);
        Test.equals((new IntRange(8, 8)).end, (solution.lines[2].clusterRange).end);
    
        return Ok(true);
    }

    @:test public static function lookaheadAvoidsConsecutiveSyntheticHyphenBreaks():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LookaheadLineBreakerTest");
        testTrace.section("lookaheadAvoidsConsecutiveSyntheticHyphenBreaks");
        final clusters:Array<Cluster> = [];
        for (i in 0...8) {
            clusters.push(ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(i, i + 1, "x", 10.0)));
        }

        final noPenalty = ResultTools.propagate(new LookaheadLineBreaker(null, null, null, null, null, null, null,
            0.0).breakLines(clusters, clusters, 30.0, null, null, 0.0, null, null, null, null, LookaheadLineBreakerTestSupport.ints([3, 6])));
        final withPenalty = ResultTools.propagate(new LookaheadLineBreaker().breakLines(clusters, clusters, 30.0, null, null, 0.0, null, null, null, null,
            LookaheadLineBreakerTestSupport.ints([3, 6])));

        // With no demerit, two perfectly full synthetic-hyphen lines win:
        // 0..2- / 3..5- / 6..7.
        Test.equals((new IntRange(0, 2)).start, (noPenalty.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 2)).end, (noPenalty.lines[0].clusterRange).end);
        Test.equals((new IntRange(3, 5)).start, (noPenalty.lines[1].clusterRange).start);
        Test.equals((new IntRange(3, 5)).end, (noPenalty.lines[1].clusterRange).end);
        Test.equals((new IntRange(6, 7)).start, (noPenalty.lines[2].clusterRange).start);
        Test.equals((new IntRange(6, 7)).end, (noPenalty.lines[2].clusterRange).end);

        // AvoidConsecutiveSyntheticHyphenBreaks pays a soft penalty on the
        // second generated hyphen, so one ragged line is cheaper here:
        // 0..1 / 2..4 / 5..7.
        Test.equals((new IntRange(0, 1)).start, (withPenalty.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 1)).end, (withPenalty.lines[0].clusterRange).end);
        Test.equals((new IntRange(2, 4)).start, (withPenalty.lines[1].clusterRange).start);
        Test.equals((new IntRange(2, 4)).end, (withPenalty.lines[1].clusterRange).end);
        Test.equals((new IntRange(5, 7)).start, (withPenalty.lines[2].clusterRange).start);
        Test.equals((new IntRange(5, 7)).end, (withPenalty.lines[2].clusterRange).end);
    
        return Ok(true);
    }

    @:test public static function lookaheadScoresKinsokuRepairsWithUnbreakableRanges():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LookaheadLineBreakerTest");
        testTrace.section("lookaheadScoresKinsokuRepairsWithUnbreakableRanges");
        final clusters = [
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(0, 1, "甲", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(1, 2, "乙", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(2, 3, "丙", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(3, 4, "丁", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(4, 5, "戊", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(5, 6, "己", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(6, 7, "庚", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(7, 8, "辛", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(8, 9, "。", 16.0))
        ];

        final solution = ResultTools.propagate(new LookaheadLineBreaker(2).breakLines(clusters, clusters, 64.0, null, new UnbreakableRanges([new IntRange(6, 7)]), 0.0, null, null,
            LookaheadLineBreakerTestSupport.ints([8]), null, null, null, null, null, 0.0, false));

        Test.equals(3, solution.lines.length);
        Test.equals((new IntRange(0, 1)).start, (solution.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 1)).end, (solution.lines[0].clusterRange).end);
        Test.equals((new IntRange(2, 5)).start, (solution.lines[1].clusterRange).start);
        Test.equals((new IntRange(2, 5)).end, (solution.lines[1].clusterRange).end);
        Test.equals((new IntRange(6, 8)).start, (solution.lines[2].clusterRange).start);
        Test.equals((new IntRange(6, 8)).end, (solution.lines[2].clusterRange).end);
        Test.ok(solution.lines[0].repair == null);
        Test.ok(solution.lines[1].repair == null);
        Test.ok(solution.lines[2].repair == null);
        Test.equals(0.0, solution.totalBadness);
    
        return Ok(true);
    }

    @:test public static function windowZeroReducesLookaheadToGreedy():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LookaheadLineBreakerTest");
        testTrace.section("windowZeroReducesLookaheadToGreedy");
        final clusters = [
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(0, 1, "中", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(1, 2, "文", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(2, 3, "中", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(3, 4, "文", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(4, 5, "中", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(5, 6, "文", 16.0)),
            ResultTools.propagate(LookaheadLineBreakerTestSupport.cluster(6, 7, "。", 16.0))
        ];
        final solution = ResultTools.propagate(new LookaheadLineBreaker(0).breakLines(clusters, clusters, 48.0));

        // Same as greedy: CarryPrevious on last line.
        Test.equals(3, solution.lines.length);
        Test.equals(true, LookaheadLineBreakerTestSupport.isCarryPrevious(solution.lines[2].repair));
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("LookaheadLineBreakerTest");
    }
}

class LookaheadLineBreakerTestSupport {
    public static function isCarryPrevious(repair:Null<RepairOption>):Bool {
        if (repair == null)
            return false;
        final r:RepairOption = repair;
        return switch (r) {
            case CarryPrevious(_, _, _, _): true;
            case PushIn(_, _, _, _, _, _): false;
            case Hang(_, _, _): false;
            case CarryNext(_, _, _): false;
            case LeaveRagged(_, _, _): false;
        };
    }

    public static function isPushIn(repair:Null<RepairOption>):Bool {
        if (repair == null)
            return false;
        final r:RepairOption = repair;
        return switch (r) {
            case PushIn(_, _, _, _, _, _): true;
            case CarryPrevious(_, _, _, _): false;
            case Hang(_, _, _): false;
            case CarryNext(_, _, _): false;
            case LeaveRagged(_, _, _): false;
        };
    }

    public static function cluster(start:Int, end:Int, text:String, advance:Float):Result<Cluster, TiqianError> {
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(start, end)), text, "test", advance));
    }

    public static function ints(values:Array<Int>):SortedSet<Int> {
        final b = SortedSet.builder();
        for (v in values) {
            b.put(v);
        }
        return b.build();
    }
}
