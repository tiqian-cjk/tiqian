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
class ProgressiveBreakDecisionsTailTestSupport {
    public static function c(i:Int):Result<Cluster, TiqianError>
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(i, i + 1)), "中", "test", 16, "中"));

    public static function o():Result<SortedMap<Int, ProgressiveBreakOpportunity>, TiqianError> {
        final b = SortedMap.builder();
        var s = ResultTools.propagate(TextRange.create(0, 5));
        b.put(2, new ProgressiveBreakOpportunity(ProgressiveBreakTier.Whitespace, s));
        b.put(4, new ProgressiveBreakOpportunity(ProgressiveBreakTier.Emergency, s));
        return Ok(b.build());
    }

    public static function t(n:String, f:Void->Result<Bool, TiqianError>):Result<Bool, TiqianError> {
        new TestTraceRecorder("ProgressiveBreakDecisionsTailTest").section(n);
        return f();
    }

    public static function flush():Void
        new TestTraceRecorder("ProgressiveBreakDecisionsTailTest").flush();
}
