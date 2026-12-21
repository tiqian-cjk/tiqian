package org.tiqian.core;

import std.Result;

@:dataClass
class InlineObjectBoundaryAdjustment {
    public final participatesInUniformStretch:Bool;
    public final preferredStretch:Null<InlineObjectPreferredStretch>;
    public final shrinkCapacity:Float;
    public final lineEndDiscardableAdvance:Float;
    public final preventsLineBreak:Bool;

    public static function create(?participatesInUniformStretch:Null<Bool>, ?preferredStretch:Null<InlineObjectPreferredStretch>,
            ?shrinkCapacity:Null<Float>, ?lineEndDiscardableAdvance:Null<Float>,
            ?preventsLineBreak:Null<Bool>):Result<InlineObjectBoundaryAdjustment, TiqianError> {
        final resolvedShrink:Float = shrinkCapacity == null ? 0.0 : shrinkCapacity;
        final resolvedDiscardable:Float = lineEndDiscardableAdvance == null ? 0.0 : lineEndDiscardableAdvance;
        if (!isFinite(resolvedShrink) || resolvedShrink < 0.0) {
            return Err(InvalidArgument("Inline-object boundary shrink capacity must be finite and non-negative"));
        }
        if (!isFinite(resolvedDiscardable) || resolvedDiscardable < 0.0) {
            return Err(InvalidArgument("Inline-object line-end discardable advance must be finite and non-negative"));
        }
        return Ok(new InlineObjectBoundaryAdjustment(participatesInUniformStretch, preferredStretch, resolvedShrink, resolvedDiscardable,
            preventsLineBreak));
    }

    private function new(?participatesInUniformStretch:Null<Bool>, ?preferredStretch:Null<InlineObjectPreferredStretch>, ?shrinkCapacity:Null<Float>,
            ?lineEndDiscardableAdvance:Null<Float>, ?preventsLineBreak:Null<Bool>) {
        this.participatesInUniformStretch = participatesInUniformStretch == null ? false : participatesInUniformStretch;
        this.preferredStretch = preferredStretch == null ? null : preferredStretch;
        this.shrinkCapacity = shrinkCapacity == null ? 0.0 : shrinkCapacity;
        this.lineEndDiscardableAdvance = lineEndDiscardableAdvance == null ? 0.0 : lineEndDiscardableAdvance;
        this.preventsLineBreak = preventsLineBreak == null ? false : preventsLineBreak;
    }

    public static function fixed():InlineObjectBoundaryAdjustment {
        return new InlineObjectBoundaryAdjustment();
    }

    private static function isFinite(value:Float):Bool {
        return value == value && value != Math.POSITIVE_INFINITY && value != Math.NEGATIVE_INFINITY;
    }
}
