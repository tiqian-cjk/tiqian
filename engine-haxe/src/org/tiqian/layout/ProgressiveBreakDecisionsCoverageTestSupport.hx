package org.tiqian.layout;
import org.tiqian.core.Cluster;
import org.tiqian.core.TextRange;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;
import std.SortedMap;
import std.SortedSet;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier;

import org.tiqian.core.TiqianError;
import std.Result;
class ProgressiveBreakDecisionsCoverageTestSupport {
    public static function span():Result<TextRange, TiqianError>
        return TextRange.create(0, 5);

    public static function c(i:Int, ?text:Null<String>, ?a:Null<Float>):Result<Cluster, TiqianError>
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(i, i + 1)), text == null ? "中" : text, "test", a == null ? 16 : a, text == null ? "中" : text));

    public static function op(t:ProgressiveBreakTier, s:TextRange, ?cap:Null<Float>):ProgressiveBreakOpportunity
        return new ProgressiveBreakOpportunity(t, s, cap);

    public static function m(a:Array<Int>):SortedSet<Int> {
        final b = SortedSet.builder();
        var j = 0;
        while (j < a.length) {
            b.put(a[j]);
            j++;
        }
        return b.build();
    }

    public static function run(n:String, f:Void->Result<Bool, TiqianError>):Result<Bool, TiqianError> {
        new TestTraceRecorder("ProgressiveBreakDecisionsCoverageTest").section(n);
        return f();
    }

    public static function hy(n:String, limit:Float, g:SortedSet<Int>, ?s:Null<SortedSet<Int>>, ?cap:Null<Float>):Result<Int, TiqianError> {
        var cs = [ResultTools.propagate(c(0)), ResultTools.propagate(c(1)), ResultTools.propagate(c(2)), ResultTools.propagate(c(3))];
        return Ok(ProgressiveBreakDecisions.decideHyphenBreak(0, 3, cs, limit, m([3]), g, 8, s, cap));
    }

    public static function flush():Void {
        new TestTraceRecorder("ProgressiveBreakDecisionsCoverageTest").flush();
    }
}
