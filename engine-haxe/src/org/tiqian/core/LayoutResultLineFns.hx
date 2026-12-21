package org.tiqian.core;

import std.Result;

/** Line overload of the positioned-cluster extension; see LayoutResultFns. */
@:keep
class LayoutResultLineFns {
    @:extension
    public static function positionedClusters(result:LayoutResult, line:LineBox):Result<Array<PositionedCluster>, TiqianError>
        return LayoutQueries.positionedClustersForLine(result, line);
}
