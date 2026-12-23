package org.tiqian.layout;
import org.tiqian.clreq.*;
import org.tiqian.core.*;
import org.tiqian.test.trace.*;
import org.tiqian.layout.LineOptimization.LineCandidate;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkChannel;
import org.tiqian.layout.ProgressiveBreakDecisions.UnbreakableRanges;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier;
import std.SortedSet;
import std.SortedMap;

import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
import std.Test;
class LineAdjustmentPushInTest {
    @:test public static function fillPushInCompressesSourceSpaceToPromoteEmergencyBreakToSyllable():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentPushInTest");
        t.section("fillPushInCompressesSourceSpaceToPromoteEmergencyBreakToSyllable");
        final c = ResultTools.propagate(LineAdjustmentPushInTestSupport.technicalClusters());
        final techRange = ResultTools.propagate(TextRange.create(0, 5));
        final prog = SortedMap.builder();
        prog.put(1, new ProgressiveBreakOpportunity(ProgressiveBreakTier.Structural, techRange));
        prog.put(3, new ProgressiveBreakOpportunity(ProgressiveBreakTier.Emergency, techRange));
        prog.put(4, new ProgressiveBreakOpportunity(ProgressiveBreakTier.Syllable, techRange));
        final s = ResultTools.propagate(LineAdjustmentPushInTestSupport.fill(c, 80, [new ShrinkOpportunity(1, 2, 10, ShrinkChannel.RawAdvance)], null, null, prog.build(), 2));
        Test.equals((new IntRange(0, 3)).start, (s[0].clusterRange).start);
        Test.equals((new IntRange(0, 3)).end, (s[0].clusterRange).end);
        Test.equals(80.0, s[0].adjustedWidth);
        Test.equals((new IntRange(4, 4)).start, (s[1].clusterRange).start);
        Test.equals((new IntRange(4, 4)).end, (s[1].clusterRange).end);
        Test.equals(5.0, LineAdjustmentPushInTestSupport.repairTotalShrink(s[0].repair));
        final allocs = LineAdjustmentPushInTestSupport.repairAllocations(s[0].repair);
        Test.equals(1, allocs[0].clusterIndex);
        Test.equals(5.0, allocs[0].shrink);
        Test.ok(StringTools.startsWith(LineAdjustmentPushInTestSupport.repairReason(s[0].repair), "ProgressiveTechnicalTierPromotion"));
    
        return Ok(true);
    }

    @:test public static function fillPushInCrossesIntermediateCleanerBoundaryToRefillAtSelectedTier():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentPushInTest");
        t.section("fillPushInCrossesIntermediateCleanerBoundaryToRefillAtSelectedTier");
        final c = ResultTools.propagate(LineAdjustmentPushInTestSupport.technicalClusters());
        final techRange = ResultTools.propagate(TextRange.create(0, 5));
        final prog = SortedMap.builder();
        prog.put(3, new ProgressiveBreakOpportunity(ProgressiveBreakTier.Emergency, techRange));
        prog.put(4, new ProgressiveBreakOpportunity(ProgressiveBreakTier.Syllable, techRange));
        prog.put(5, new ProgressiveBreakOpportunity(ProgressiveBreakTier.Emergency, techRange));
        final s = ResultTools.propagate(LineAdjustmentPushInTestSupport.fill(c, 100, null, null, null, prog.build(), 2));
        Test.equals(1, s.length);
        Test.equals((new IntRange(0, 4)).start, (s[0].clusterRange).start);
        Test.equals((new IntRange(0, 4)).end, (s[0].clusterRange).end);
        Test.equals(100.0, s[0].adjustedWidth);
        Test.ok(StringTools.startsWith(LineAdjustmentPushInTestSupport.repairReason(s[0].repair), "LineAdjustmentPushIn"));
    
        return Ok(true);
    }

    @:test public static function fillPushInDoesNotPromoteEmergencyBreakWhenCleanerBoundaryStillLeavesDeficit():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentPushInTest");
        t.section("fillPushInDoesNotPromoteEmergencyBreakWhenCleanerBoundaryStillLeavesDeficit");
        final c = ResultTools.propagate(LineAdjustmentPushInTestSupport.technicalClusters());
        final techRange = ResultTools.propagate(TextRange.create(0, 5));
        final prog = SortedMap.builder();
        prog.put(3, new ProgressiveBreakOpportunity(ProgressiveBreakTier.Emergency, techRange));
        prog.put(4, new ProgressiveBreakOpportunity(ProgressiveBreakTier.Syllable, techRange));
        final s = ResultTools.propagate(LineAdjustmentPushInTestSupport.fill(c, 100, null, null, null, prog.build(), 2));
        Test.equals((new IntRange(0, 2)).start, (s[0].clusterRange).start);
        Test.equals((new IntRange(0, 2)).end, (s[0].clusterRange).end);
        Test.equals((new IntRange(3, 4)).start, (s[1].clusterRange).start);
        Test.equals((new IntRange(3, 4)).end, (s[1].clusterRange).end);
        Test.ok(s[0].repair == null);
    
        return Ok(true);
    }

    @:test public static function fillPushInExtendsPastForbiddenLineEndHead():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentPushInTest");
        t.section("fillPushInExtendsPastForbiddenLineEndHead");
        final c = ResultTools.propagate(LineAdjustmentPushInTestSupport.forbiddenHeadEndClusters());
        final s = ResultTools.propagate(LineAdjustmentPushInTestSupport.fill(c, 100, null, null, [2]));
        Test.equals((new IntRange(0, 3)).start, (s[0].clusterRange).start);
        Test.equals((new IntRange(0, 3)).end, (s[0].clusterRange).end);
        Test.equals(90.0, s[0].adjustedWidth);
        Test.equals((new IntRange(4, 4)).start, (s[1].clusterRange).start);
        Test.equals((new IntRange(4, 4)).end, (s[1].clusterRange).end);
        Test.equals(3, LineAdjustmentPushInTestSupport.repairOffenderIndex(s[0].repair));
        Test.equals(0.0, LineAdjustmentPushInTestSupport.repairTotalShrink(s[0].repair));
    
        return Ok(true);
    }

    @:test public static function fillPushInPullsMinimalGroupToAvoidForbiddenNextHead():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentPushInTest");
        t.section("fillPushInPullsMinimalGroupToAvoidForbiddenNextHead");
        final c = ResultTools.propagate(LineAdjustmentPushInTestSupport.forbiddenHeadStartClusters());
        final s = ResultTools.propagate(LineAdjustmentPushInTestSupport.fill(c, 100, null, [3]));
        Test.equals((new IntRange(0, 3)).start, (s[0].clusterRange).start);
        Test.equals((new IntRange(0, 3)).end, (s[0].clusterRange).end);
        Test.equals(90.0, s[0].adjustedWidth);
        Test.equals((new IntRange(4, 4)).start, (s[1].clusterRange).start);
        Test.equals((new IntRange(4, 4)).end, (s[1].clusterRange).end);
        Test.equals(3, LineAdjustmentPushInTestSupport.repairOffenderIndex(s[0].repair));
        Test.equals(0.0, LineAdjustmentPushInTestSupport.repairTotalShrink(s[0].repair));
    
        return Ok(true);
    }

    @:test public static function noShrinkFillPushInCanContinueUntilTheLineIsNoLongerLoose():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentPushInTest");
        t.section("noShrinkFillPushInCanContinueUntilTheLineIsNoLongerLoose");
        final c = ResultTools.propagate(LineAdjustmentPushInTestSupport.baseClusters());
        final s = ResultTools.propagate(LineAdjustmentPushInTestSupport.fill(c, 100));
        Test.equals((new IntRange(0, 3)).start, (s[0].clusterRange).start);
        Test.equals((new IntRange(0, 3)).end, (s[0].clusterRange).end);
        Test.equals(100.0, s[0].adjustedWidth);
        Test.equals((new IntRange(4, 5)).start, (s[1].clusterRange).start);
        Test.equals((new IntRange(4, 5)).end, (s[1].clusterRange).end);
        Test.equals(0.0, LineAdjustmentPushInTestSupport.repairTotalShrink(s[0].repair));
    
        return Ok(true);
    }

    @:test public static function pushInFirstCompressesSomeBoundariesPushOutOnlyNone():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentPushInTest");
        t.section("pushInFirstCompressesSomeBoundariesPushOutOnlyNone");
        final auto = ResultTools.propagate(LineAdjustmentPushInTestSupport.layout(LineAdjustmentStrategy.PushInFirst));
        final pushOut = ResultTools.propagate(LineAdjustmentPushInTestSupport.layout(LineAdjustmentStrategy.PushOutOnly));
        Test.equals(0, LineAdjustmentPushInTestSupport.fillPushInCount(pushOut), "PushOutOnly must never fill-push-in");
        Test.ok(LineAdjustmentPushInTestSupport.fillPushInCount(auto) > 0, "PushInFirst should compress at least one boundary");
        Test.ok(auto.lines.length <= pushOut.lines.length, "PushInFirst ("
            + auto.lines.length
            + ") should not need more lines than PushOutOnly ("
            + pushOut.lines.length
            + ")");
    
        return Ok(true);
    }

    @:test public static function pushInFirstDoesNotCompressEveryLine():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentPushInTest");
        t.section("pushInFirstDoesNotCompressEveryLine");
        final auto = ResultTools.propagate(LineAdjustmentPushInTestSupport.layout(LineAdjustmentStrategy.PushInFirst));
        Test.ok(LineAdjustmentPushInTestSupport.fillPushInCount(auto) < auto.lines.length, "not every line should be a fill-push-in ("
            + LineAdjustmentPushInTestSupport.fillPushInCount(auto)
            + "/"
            + auto.lines.length
            + ")");
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("LineAdjustmentPushInTest");
    }
}
