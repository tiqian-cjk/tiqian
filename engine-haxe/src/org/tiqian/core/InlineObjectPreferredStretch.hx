package org.tiqian.core;

import std.Result;

@:dataClass
class InlineObjectPreferredStretch {
    public final kind:InlineObjectPreferredStretchKind;
    public final naturalWidth:Float;
    public final targetWidth:Float;

    public static function create(kind:InlineObjectPreferredStretchKind, naturalWidth:Float,
            targetWidth:Float):Result<InlineObjectPreferredStretch, TiqianError> {
        if (!isFinite(naturalWidth) || naturalWidth < 0.0) {
            return Err(InvalidArgument("Inline-object preferred stretch natural width must be finite and non-negative"));
        }
        if (!isFinite(targetWidth) || targetWidth <= naturalWidth) {
            return Err(InvalidArgument("Inline-object preferred stretch target must be finite and exceed its natural width"));
        }
        return Ok(new InlineObjectPreferredStretch(kind, naturalWidth, targetWidth));
    }

    private function new(kind:InlineObjectPreferredStretchKind, naturalWidth:Float, targetWidth:Float) {
        this.kind = kind;
        this.naturalWidth = naturalWidth;
        this.targetWidth = targetWidth;
    }

    public var capacity(get, never):Float;

    public function get_capacity():Float {
        return targetWidth - naturalWidth;
    }

    private static function isFinite(value:Float):Bool {
        return value == value && value != Math.POSITIVE_INFINITY && value != Math.NEGATIVE_INFINITY;
    }
}
