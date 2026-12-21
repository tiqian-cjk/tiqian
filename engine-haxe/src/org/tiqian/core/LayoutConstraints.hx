package org.tiqian.core;

import std.Result;

@:dataClass
class LayoutConstraints {
    public final maxWidth:Float;
    public final maxHeight:Float;
    public final maxLines:Int;

    public static function create(maxWidth:Float, ?maxHeight:Null<Float>, ?maxLines:Null<Int>):Result<LayoutConstraints, TiqianError> {
        final resolvedHeight:Float = maxHeight == null ? Math.POSITIVE_INFINITY : maxHeight;
        final resolvedLines:Int = maxLines == null ? 2147483647 : maxLines;
        if (!(maxWidth > 0.0)) {
            return Err(InvalidArgument("maxWidth must be positive."));
        }
        if (!(resolvedHeight > 0.0)) {
            return Err(InvalidArgument("maxHeight must be positive."));
        }
        if (resolvedLines <= 0) {
            return Err(InvalidArgument("maxLines must be positive."));
        }
        return Ok(new LayoutConstraints(maxWidth, resolvedHeight, resolvedLines));
    }

    private function new(maxWidth:Float, maxHeight:Float, maxLines:Int) {
        this.maxWidth = maxWidth;
        this.maxHeight = maxHeight;
        this.maxLines = maxLines;
    }
}
