package org.tiqian.layout;
import org.tiqian.core.Cluster;
import org.tiqian.core.TextRange;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkChannel;
import org.tiqian.layout.ProgressiveBreakDecisions.UnbreakableRanges;
import org.tiqian.layout.LineOptimization.RepairOption;
import org.tiqian.layout.LineOptimization.RepairOptions;
import std.SortedMap;

import org.tiqian.core.TiqianError;
import std.Result;
class ParagraphDpTierPromotionPoolTestSupport {
    public static function cluster(index:Int, text:String, advance:Float):Result<Cluster, TiqianError>
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(index, index + 1)), text, "test", advance, text));

    public static function hanClusters(n:Int):Result<Array<Cluster>, TiqianError> {
        final out:Array<Cluster> = [];
        for (i in 0...n)
            out.push(ResultTools.propagate(cluster(i, "中", 16)));
        return Ok(out);
    }

    public static function latinClusters():Result<Array<Cluster>, TiqianError>
        return Ok([
            ResultTools.propagate(cluster(0, "a", 30)),
            ResultTools.propagate(cluster(1, "/", 30)),
            ResultTools.propagate(cluster(2, "b", 25)),
            ResultTools.propagate(cluster(3, "c", 30)),
            ResultTools.propagate(cluster(4, "d", 30))
        ]);

    public static function opp(keys:Array<Int>, values:Array<ProgressiveBreakOpportunity>):SortedMap<Int, ProgressiveBreakOpportunity> {
        final b = SortedMap.builder();
        for (i in 0...keys.length)
            b.put(keys[i], values[i]);
        return b.build();
    }

    public static function repairReason(r:Null<RepairOption>):String
        return r == null ? "" : RepairOptions.reason(r);
}
