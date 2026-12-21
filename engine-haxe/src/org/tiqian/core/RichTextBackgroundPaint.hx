package org.tiqian.core;

import std.Result;
import org.tiqian.core.RichTextBackgroundDrawStyle.Fill;
import org.tiqian.core.RichTextBackgroundDrawStyle.Border;

@:dataClass
class RichTextBackgroundPaint {
    public final horizontalPadding:Float;
    public final verticalPadding:Float;
    public final cornerRadius:Float;
    public final continuationCornerRadius:Float;
    public final metricPolicy:RichTextBackgroundMetricPolicy;
    public final drawStyle:RichTextBackgroundDrawStyle;

    /** The published no-argument default, used by RichTextPaint and RichTextSpan. */
    public static function defaultValue():RichTextBackgroundPaint {
        return new RichTextBackgroundPaint(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance);
    }

    public static function create(?horizontalPadding:Null<Float>, ?verticalPadding:Null<Float>, ?cornerRadius:Null<Float>,
            ?continuationCornerRadius:Null<Float>, ?metricPolicy:Null<RichTextBackgroundMetricPolicy>,
            ?drawStyle:Null<RichTextBackgroundDrawStyle>):Result<RichTextBackgroundPaint, TiqianError> {
        final resolvedHorizontal:Float = horizontalPadding == null ? 0.0 : horizontalPadding;
        final resolvedVertical:Float = verticalPadding == null ? 0.0 : verticalPadding;
        final resolvedCorner:Float = cornerRadius == null ? 0.0 : cornerRadius;
        final resolvedContinuation:Float = continuationCornerRadius == null ? resolvedCorner : continuationCornerRadius;
        if (!isFinite(resolvedHorizontal)
            || resolvedHorizontal < 0.0
            || !isFinite(resolvedVertical)
            || resolvedVertical < 0.0
            || !isFinite(resolvedCorner)
            || resolvedCorner < 0.0
            || !isFinite(resolvedContinuation)
            || resolvedContinuation < 0.0) {
            return Err(InvalidArgument("Failed requirement."));
        }
        final resolvedMetricPolicy:RichTextBackgroundMetricPolicy = metricPolicy == null ? RichTextBackgroundMetricPolicy.MarkedFaces : metricPolicy;
        final resolvedDrawStyle:RichTextBackgroundDrawStyle = drawStyle == null ? Fill.instance : drawStyle;
        return Ok(new RichTextBackgroundPaint(resolvedHorizontal, resolvedVertical, resolvedCorner, resolvedContinuation, resolvedMetricPolicy, resolvedDrawStyle));
    }

    private function new(horizontalPadding:Float, verticalPadding:Float, cornerRadius:Float, continuationCornerRadius:Float,
            metricPolicy:RichTextBackgroundMetricPolicy, drawStyle:RichTextBackgroundDrawStyle) {
        this.horizontalPadding = horizontalPadding;
        this.verticalPadding = verticalPadding;
        this.cornerRadius = cornerRadius;
        this.continuationCornerRadius = continuationCornerRadius;
        this.metricPolicy = metricPolicy;
        this.drawStyle = drawStyle;
    }

    public static function withHorizontalPadding(value:Float):RichTextBackgroundPaint {
        return new RichTextBackgroundPaint(value, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance);
    }

    public static function withMetricPolicy(value:RichTextBackgroundMetricPolicy):RichTextBackgroundPaint {
        return new RichTextBackgroundPaint(0.0, 0.0, 0.0, 0.0, value, Fill.instance);
    }

    public static function withCornerRadius(corner:Float, continuation:Null<Float>):RichTextBackgroundPaint {
        return new RichTextBackgroundPaint(0.0, 0.0, corner, continuation == null ? corner : continuation, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance);
    }

    @:allow(org.tiqian.core.RichTextPaint)
    private static function sameValues(a:RichTextBackgroundPaint, b:RichTextBackgroundPaint):Bool {
        return a.horizontalPadding == b.horizontalPadding
            && a.verticalPadding == b.verticalPadding
            && a.cornerRadius == b.cornerRadius
            && a.continuationCornerRadius == b.continuationCornerRadius
            && a.metricPolicy == b.metricPolicy
            && sameDrawStyle(a.drawStyle, b.drawStyle);
    }

    private static function sameDrawStyle(a:RichTextBackgroundDrawStyle, b:RichTextBackgroundDrawStyle):Bool {
        if (Std.isOfType(a, Fill) || Std.isOfType(b, Fill)) {
            return Std.isOfType(a, Fill) && Std.isOfType(b, Fill) && Fill.instance == a && Fill.instance == b;
        }
        if (Std.isOfType(a, Border) && Std.isOfType(b, Border)) {
            return (cast(a, Border)).strokeWidth == (cast(b, Border)).strokeWidth;
        }
        return false;
    }

    private static function isFinite(value:Float):Bool {
        return value == value && value != Math.POSITIVE_INFINITY && value != Math.NEGATIVE_INFINITY;
    }
}

