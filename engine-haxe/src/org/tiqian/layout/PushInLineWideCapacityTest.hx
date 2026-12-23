package org.tiqian.layout;
import org.tiqian.core.IntRange;
import org.tiqian.core.Cluster;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianIllegalArgumentException;
import org.tiqian.layout.LineOptimization.RepairOptions;
import org.tiqian.layout.LineOptimization.RepairCandidate;
import org.tiqian.layout.LineBreaker.GreedyLineBreaker;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkChannel;
import org.tiqian.layout.ProgressiveBreakDecisions.UnbreakableRanges;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TestTraceRender;
import std.Test;

import org.tiqian.core.TiqianError;
import std.Result;
class PushInLineWideCapacityTest {
    @:test public static function pushInAggregatesShrinkFromMultiplePrecedingClusters():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PushInLineWideCapacityTest");
        t.section("pushInAggregatesShrinkFromMultiplePrecedingClusters");
        final c:Array<Cluster> = [];
        for (i in 0...5)
            c.push(ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(i, i + 1, "中", 16)));
        c.push(ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(5, 6, "、", 16)));
        for (i in 0...4)
            c.push(ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(6 + i, 7 + i, "文", 16)));
        c.push(ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(10, 11, "。", 16)));
        final s = ResultTools.propagate(new GreedyLineBreaker().breakLines(c, c, 160, [
            new ShrinkOpportunity(5, 6, 8, ShrinkChannel.TrailingGlue),
            new ShrinkOpportunity(10, 6, 8, ShrinkChannel.TrailingGlue)
        ]));
        final l = s.lines[0];
        Test.equals(1.0, s.lines.length);
        Test.equals((new IntRange(0, 10)).start, l.clusterRange.start);
        Test.equals((new IntRange(0, 10)).end, l.clusterRange.end);
        Test.equals(160.0, l.adjustedWidth);
        Test.ok(l.repair != null);
        Test.ok(PushInLineWideCapacityTestSupport.isPushIn(l.repair));
        Test.equals(10, PushInLineWideCapacityTestSupport.pushInOffenderClusterIndex(l.repair));
        Test.equals(16.0, PushInLineWideCapacityTestSupport.pushInTotalShrink(l.repair));
        Test.equals(16.0, PushInLineWideCapacityTestSupport.pushInTotalAvailableCapacity(l.repair));
        final indexesM1:Array<Int> = [];
        for (a in PushInLineWideCapacityTestSupport.pushInAllocations(l.repair))
            indexesM1.push(a.clusterIndex);
        Test.equals([10, 5], indexesM1);
        Test.equals(8.0, PushInLineWideCapacityTestSupport.pushInAllocations(l.repair)[0].shrink);
        Test.equals(8.0, PushInLineWideCapacityTestSupport.pushInAllocations(l.repair)[1].shrink);
    
        return Ok(true);
    }

    @:test public static function pushInRejectsWhenLineWideCapacityStillInsufficient():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PushInLineWideCapacityTest");
        t.section("pushInRejectsWhenLineWideCapacityStillInsufficient");
        final c = [
            for (i in 0...11)
                ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(i, i + 1, i == 5 ? "、" : i == 10 ? "。" : "文", 16))
        ];
        final s = ResultTools.propagate(new GreedyLineBreaker().breakLines(c, c, 160, [new ShrinkOpportunity(5, 6, 4, ShrinkChannel.TrailingGlue)]));
        Test.equals(2, s.lines.length);
        Test.equals((new IntRange(0, 8)).start, (s.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 8)).end, (s.lines[0].clusterRange).end);
        Test.equals((new IntRange(9, 10)).start, (s.lines[1].clusterRange).start);
        Test.equals((new IntRange(9, 10)).end, (s.lines[1].clusterRange).end);
        Test.ok(PushInLineWideCapacityTestSupport.isCarryPrevious(s.lines[1].repair));
        var p:Null<RepairCandidate> = null;
        for (cand in s.lines[1].repairCandidates)
            if (cand.kind == "PushIn") {
                p = cand;
                break;
            }
        Test.ok(p != null);
        Test.equals(false, p.accepted);
        Test.equals("insufficient-capacity", p.rejectionReason);
        Test.equals(4.0, p.availableCapacity);
        Test.equals(16.0, p.requiredShrink);
    
        return Ok(true);
    }

    @:test public static function pushInOffenderOnlyCapacityStillWorksBackCompat():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PushInLineWideCapacityTest");
        t.section("pushInOffenderOnlyCapacityStillWorksBackCompat");
        final c = [
            ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(0, 1, "中", 16)),
            ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(1, 2, "文", 16)),
            ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(2, 3, "中", 16)),
            ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(3, 4, "。", 16))
        ];
        final s = ResultTools.propagate(new GreedyLineBreaker().breakLines(c, c, 60, [new ShrinkOpportunity(3, 6, 4, ShrinkChannel.TrailingGlue)]));
        Test.equals(1, s.lines.length);
        Test.ok(PushInLineWideCapacityTestSupport.isPushIn(s.lines[0].repair));
        final indexesM3:Array<Int> = [];
        for (a in PushInLineWideCapacityTestSupport.pushInAllocations(s.lines[0].repair))
            indexesM3.push(a.clusterIndex);
        Test.equals([3], indexesM3);
        Test.equals(4.0, PushInLineWideCapacityTestSupport.pushInTotalShrink(s.lines[0].repair));
    
        return Ok(true);
    }

    @:test public static function pushInMergesOffenderThatFitsAfterChainedRepairs():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PushInLineWideCapacityTest");
        t.section("pushInMergesOffenderThatFitsAfterChainedRepairs");
        final c = [
            for (i in 0...10)
                ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(i, i + 1, i == 3 ? "」" : i == 4 ? "。" : i == 8 ? "、" : "中", 16))
        ];
        final s = ResultTools.propagate(new GreedyLineBreaker().breakLines(c, c, 64, [
            new ShrinkOpportunity(3, 6, 8, ShrinkChannel.TrailingGlue),
            new ShrinkOpportunity(4, 6, 8, ShrinkChannel.TrailingGlue),
            new ShrinkOpportunity(8, 6, 8, ShrinkChannel.TrailingGlue)
        ]));
        Test.equals(3, s.lines.length);
        Test.equals((new IntRange(0, 4)).start, (s.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 4)).end, (s.lines[0].clusterRange).end);
        Test.equals((new IntRange(5, 8)).start, (s.lines[1].clusterRange).start);
        Test.equals((new IntRange(5, 8)).end, (s.lines[1].clusterRange).end);
        Test.equals((new IntRange(9, 9)).start, (s.lines[2].clusterRange).start);
        Test.equals((new IntRange(9, 9)).end, (s.lines[2].clusterRange).end);
        for (line in s.lines) {
            final first = c[line.clusterRange.start].text;
            Test.ok(first == "中", "line starts with forbidden '" + first + "'");
        }
        Test.ok(PushInLineWideCapacityTestSupport.isPushIn(s.lines[1].repair));
        Test.equals(0.0, PushInLineWideCapacityTestSupport.pushInTotalShrink(s.lines[1].repair));
        Test.ok(RepairOptions.reason(s.lines[1].repair).indexOf("fits-no-shrink") >= 0);
        Test.equals(64.0, s.lines[1].adjustedWidth);
    
        return Ok(true);
    }

    @:test public static function carryPreviousRefusesToSplitUnbreakableSpan():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PushInLineWideCapacityTest");
        t.section("carryPreviousRefusesToSplitUnbreakableSpan");
        final c = [
            ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(0, 1, "中", 16)),
            ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(1, 2, "中", 16)),
            ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(2, 3, "王", 16)),
            ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(3, 4, "小", 16)),
            ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(4, 5, "明", 16)),
            ResultTools.propagate(PushInLineWideCapacityTestSupport.cluster(5, 6, "。", 16))
        ];
        final s = ResultTools.propagate(new GreedyLineBreaker().breakLines(c, c, 80, [new ShrinkOpportunity(5, 6, 8, ShrinkChannel.TrailingGlue)],
            new UnbreakableRanges([new IntRange(2, 4)])));
        Test.equals(2, s.lines.length);
        Test.ok(PushInLineWideCapacityTestSupport.isLeaveRagged(s.lines[1].repair));
        final reason = RepairOptions.reason(s.lines[1].repair);
        Test.ok(reason.substr(reason.length - "carry-would-split-mourning-span".length) == "carry-would-split-mourning-span");
        var carry:Null<RepairCandidate> = null;
        for (cand in s.lines[1].repairCandidates)
            if (cand.kind == "CarryPrevious") {
                carry = cand;
                break;
            }
        if (carry == null) {
            Test.fail("CarryPrevious candidate not found");
            return Ok(true);
        }
        Test.equals("carry-would-split-mourning-span", carry.rejectionReason);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("PushInLineWideCapacityTest");
    }
}
