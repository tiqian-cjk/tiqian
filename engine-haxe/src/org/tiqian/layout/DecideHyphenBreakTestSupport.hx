package org.tiqian.layout;
import org.tiqian.core.Cluster;
import org.tiqian.core.TextRange;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;
import std.SortedSet;

import org.tiqian.core.TiqianError;
import std.Result;
class DecideHyphenBreakTestSupport {
    public static function c(i:Int, a:Float):Result<Cluster, TiqianError>
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(i, i + 1)), "x", "k", a));

    public static function cs():Result<Array<Cluster>, TiqianError>
        return Ok([ResultTools.propagate(c(0, 16)), ResultTools.propagate(c(1, 16)), ResultTools.propagate(c(2, 32)), ResultTools.propagate(c(3, 32)), ResultTools.propagate(c(4, 32))]);

    public static function m(a:Array<Int>):SortedSet<Int> {
        final b = SortedSet.builder();
        var j = 0;
        while (j < a.length) {
            b.put(a[j]);
            j++;
        }
        return b.build();
    }

    public static function flush():Void
        new TestTraceRecorder("DecideHyphenBreakTest").flush();
}
