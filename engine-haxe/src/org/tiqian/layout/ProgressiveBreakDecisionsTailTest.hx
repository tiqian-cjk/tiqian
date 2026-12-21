package org.tiqian.layout;

import org.tiqian.core.Cluster;
import org.tiqian.core.TextRange;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;
import std.SortedMap;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier;

import org.tiqian.core.TiqianError;
import std.Result;
class ProgressiveBreakDecisionsTailTest {
    @:test public static function infiniteLineLimitWithClustersAdmitsTheCleanestTier():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsTailTestSupport.t("infiniteLineLimitWithClustersAdmitsTheCleanestTier", function() {
            final cs = [ResultTools.propagate(ProgressiveBreakDecisionsTailTestSupport.c(0)), ResultTools.propagate(ProgressiveBreakDecisionsTailTestSupport.c(1)), ResultTools.propagate(ProgressiveBreakDecisionsTailTestSupport.c(2)), ResultTools.propagate(ProgressiveBreakDecisionsTailTestSupport.c(3)), ResultTools.propagate(ProgressiveBreakDecisionsTailTestSupport.c(4))];
            TracedAssertions.assertEqualsInt(2, ProgressiveBreakDecisions.decideProgressiveBreak(0, 4, ResultTools.propagate(ProgressiveBreakDecisionsTailTestSupport.o()), cs));
            return Ok(true);
        });

    @:test public static function infiniteStretchCeilingWithFiniteLineLimitAdmitsTheCleanestTier():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsTailTestSupport.t("infiniteStretchCeilingWithFiniteLineLimitAdmitsTheCleanestTier", function() {
            final cs = [ResultTools.propagate(ProgressiveBreakDecisionsTailTestSupport.c(0)), ResultTools.propagate(ProgressiveBreakDecisionsTailTestSupport.c(1)), ResultTools.propagate(ProgressiveBreakDecisionsTailTestSupport.c(2)), ResultTools.propagate(ProgressiveBreakDecisionsTailTestSupport.c(3)), ResultTools.propagate(ProgressiveBreakDecisionsTailTestSupport.c(4))];
            TracedAssertions.assertEqualsInt(2, ProgressiveBreakDecisions.decideProgressiveBreak(0, 4, ResultTools.propagate(ProgressiveBreakDecisionsTailTestSupport.o()), cs, 200));
            return Ok(true);
        });

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ProgressiveBreakDecisionsTailTest");
    }

}
