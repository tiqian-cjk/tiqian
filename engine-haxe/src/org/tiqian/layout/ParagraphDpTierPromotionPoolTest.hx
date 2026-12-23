package org.tiqian.layout;
import org.tiqian.core.IntRange;
import org.tiqian.core.TextRange;
import org.tiqian.layout.LineOptimization.RepairOption;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkChannel;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

import org.tiqian.core.TiqianError;
import std.Result;
class ParagraphDpTierPromotionPoolTest {
    @:test public static function foreignSpanCandidateSurvivesThePromotionPoolPurge():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphDpTierPromotionPoolTest");
        t.section("foreignSpanCandidateSurvivesThePromotionPoolPurge");
        final c = ResultTools.propagate(ParagraphDpTierPromotionPoolTestSupport.latinClusters());
        final span = ResultTools.propagate(TextRange.create(0, c.length));
        final s = ResultTools.propagate(ResultTools.propagate(ParagraphDpLineBreaker.create()).breakLines(c, c, 80, [new ShrinkOpportunity(2, 2, 5, ShrinkChannel.RawAdvance)], null, 0.0, null, null, null,
            null, null, null, null, null, 0.0, true, 1.0, null, null, ParagraphDpTierPromotionPoolTestSupport.opp([1, 2, 3], [
                new ProgressiveBreakOpportunity(ProgressiveBreakTier.Emergency, ResultTools.propagate(TextRange.create(0, 1))),
                new ProgressiveBreakOpportunity(ProgressiveBreakTier.Emergency, span),
                new ProgressiveBreakOpportunity(ProgressiveBreakTier.Whitespace, span)
            ])));
        Test.ok(ParagraphDpTierPromotionPoolTestSupport.repairReason(s.lines[0].repair).indexOf("ProgressiveTechnicalTierPromotion") == 0, ParagraphDpLineBreakerTestSupport.repairsString(s));
    
        return Ok(true);
    }

    @:test public static function committedCompressedLineWithForeignSpanOpportunitiesKeepsPlainPushInReason():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphDpTierPromotionPoolTest");
        t.section("committedCompressedLineWithForeignSpanOpportunitiesKeepsPlainPushInReason");
        final c = ResultTools.propagate(ParagraphDpTierPromotionPoolTestSupport.hanClusters(4));
        final s = ResultTools.propagate(ParagraphDpLineBreakerTestSupport.solve(c, 44, [new ShrinkOpportunity(2, 1, 4, ShrinkChannel.TrailingGlue, true)], null, true, null,
            ParagraphDpTierPromotionPoolTestSupport.opp([2, 3], [
                new ProgressiveBreakOpportunity(ProgressiveBreakTier.Emergency, ResultTools.propagate(TextRange.create(0, 2))),
                new ProgressiveBreakOpportunity(ProgressiveBreakTier.Whitespace, ResultTools.propagate(TextRange.create(2, 4)))
            ]), null, [1], 8));
        final repairs:Array<Null<RepairOption>> = [for (l in s.lines) l.repair];
        Test.equals((new IntRange(0, 2)).start, (s.lines[0].clusterRange).start, ParagraphDpLineBreakerTestSupport.linesString(s));
        Test.equals((new IntRange(0, 2)).end, (s.lines[0].clusterRange).end, ParagraphDpLineBreakerTestSupport.linesString(s));
        Test.ok(ParagraphDpTierPromotionPoolTestSupport.repairReason(s.lines[0].repair).indexOf("LineAdjustmentPushIn") == 0, ParagraphDpLineBreakerTestSupport.repairsString(s));
    
        return Ok(true);
    }

    @:test public static function committedCompressedEndWithoutOpportunityKeepsPlainPushInReason():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphDpTierPromotionPoolTest");
        t.section("committedCompressedEndWithoutOpportunityKeepsPlainPushInReason");
        final c = ResultTools.propagate(ParagraphDpTierPromotionPoolTestSupport.hanClusters(4));
        final s = ResultTools.propagate(ParagraphDpLineBreakerTestSupport.solve(c, 44, [new ShrinkOpportunity(2, 1, 4, ShrinkChannel.TrailingGlue, true)], null, true, null,
            ParagraphDpTierPromotionPoolTestSupport.opp([2], [
                new ProgressiveBreakOpportunity(ProgressiveBreakTier.Emergency, ResultTools.propagate(TextRange.create(0, 2)))
            ]), null, [1], 8));
        final repairs:Array<Null<RepairOption>> = [for (l in s.lines) l.repair];
        Test.equals((new IntRange(0, 2)).start, (s.lines[0].clusterRange).start, ParagraphDpLineBreakerTestSupport.linesString(s));
        Test.equals((new IntRange(0, 2)).end, (s.lines[0].clusterRange).end, ParagraphDpLineBreakerTestSupport.linesString(s));
        Test.ok(ParagraphDpTierPromotionPoolTestSupport.repairReason(s.lines[0].repair).indexOf("LineAdjustmentPushIn") == 0, ParagraphDpLineBreakerTestSupport.repairsString(s));
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ParagraphDpTierPromotionPoolTest");
    }
}
