package org.tiqian.core;

import std.Result;
import org.tiqian.core.RichTextLinePattern.Dashed;
import org.tiqian.core.RichTextLinePattern.Dotted;
import org.tiqian.core.RichTextBackgroundDrawStyle.Border;
import org.tiqian.test.trace.TracedAssertions;

class CoreTestSupport {
    public static function textRange(start:Int, end:Int):TextRange {
        var out:Null<TextRange> = null;
        switch (TextRange.create(start, end)) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, "TextRange.create failed: " + Std.string(e));
        }
        return cast(out, TextRange);
    }

    public static function richTextBackgroundPaint(?horizontalPadding:Null<Float>, ?verticalPadding:Null<Float>, ?cornerRadius:Null<Float>,
            ?continuationCornerRadius:Null<Float>, ?metricPolicy:Null<RichTextBackgroundMetricPolicy>,
            ?drawStyle:Null<RichTextBackgroundDrawStyle>):RichTextBackgroundPaint {
        var out:Null<RichTextBackgroundPaint> = null;
        switch (RichTextBackgroundPaint.create(horizontalPadding, verticalPadding, cornerRadius, continuationCornerRadius, metricPolicy, drawStyle)) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, "RichTextBackgroundPaint.create failed: " + Std.string(e));
        }
        return cast(out, RichTextBackgroundPaint);
    }

    public static function richTextPaint(?argb:Null<Int>, ?linePattern:Null<RichTextLinePattern>, ?background:Null<RichTextBackgroundPaint>,
            ?adjacentSameStyleClearance:Null<Float>):RichTextPaint {
        var out:Null<RichTextPaint> = null;
        switch (RichTextPaint.create(argb, linePattern, background, adjacentSameStyleClearance)) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, "RichTextPaint.create failed: " + Std.string(e));
        }
        return cast(out, RichTextPaint);
    }

    public static function glyph(id:Int, clusterRange:TextRange, advance:Float, ?x:Null<Float>, ?y:Null<Float>, ?renderFontKey:Null<String>,
            ?bounds:Null<Rect>, ?haltAdvance:Null<Float>, ?haltPlacementX:Null<Float>):Glyph {
        var out:Null<Glyph> = null;
        switch (Glyph.create(id, clusterRange, advance, x, y, renderFontKey, bounds, haltAdvance, haltPlacementX)) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, "Glyph.create failed: " + Std.string(e));
        }
        return cast(out, Glyph);
    }

    public static function inlineObjectPreferredStretch(kind:InlineObjectPreferredStretchKind, naturalWidth:Float,
            targetWidth:Float):InlineObjectPreferredStretch {
        var out:Null<InlineObjectPreferredStretch> = null;
        switch (InlineObjectPreferredStretch.create(kind, naturalWidth, targetWidth)) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, "InlineObjectPreferredStretch.create failed: " + Std.string(e));
        }
        return cast(out, InlineObjectPreferredStretch);
    }

    public static function inlineObjectBoundaryAdjustment(?participatesInUniformStretch:Null<Bool>,
            ?preferredStretch:Null<InlineObjectPreferredStretch>, ?shrinkCapacity:Null<Float>, ?lineEndDiscardableAdvance:Null<Float>,
            ?preventsLineBreak:Null<Bool>):InlineObjectBoundaryAdjustment {
        var out:Null<InlineObjectBoundaryAdjustment> = null;
        switch (InlineObjectBoundaryAdjustment.create(participatesInUniformStretch, preferredStretch, shrinkCapacity, lineEndDiscardableAdvance,
            preventsLineBreak)) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, "InlineObjectBoundaryAdjustment.create failed: " + Std.string(e));
        }
        return cast(out, InlineObjectBoundaryAdjustment);
    }

    public static function dashed(strokeWidth:Float, dashLength:Float, gapLength:Float):Dashed {
        var out:Null<Dashed> = null;
        switch (Dashed.create(strokeWidth, dashLength, gapLength)) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, "Dashed.create failed: " + Std.string(e));
        }
        return cast(out, Dashed);
    }

    public static function dotted(dotDiameter:Float, gapLength:Float):Dotted {
        var out:Null<Dotted> = null;
        switch (Dotted.create(dotDiameter, gapLength)) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, "Dotted.create failed: " + Std.string(e));
        }
        return cast(out, Dotted);
    }

    public static function layoutConstraints(maxWidth:Float, ?maxHeight:Null<Float>, ?maxLines:Null<Int>):LayoutConstraints {
        var out:Null<LayoutConstraints> = null;
        switch (LayoutConstraints.create(maxWidth, maxHeight, maxLines)) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, "LayoutConstraints.create failed: " + Std.string(e));
        }
        return cast(out, LayoutConstraints);
    }

    public static function border(strokeWidth:Float):Border {
        var out:Null<Border> = null;
        switch (Border.create(strokeWidth)) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, "Border.create failed: " + Std.string(e));
        }
        return cast(out, Border);
    }

    public static function expectOk<T>(result:Result<T, TiqianError>, label:String):T {
        var out:Null<T> = null;
        switch (result) {
            case Ok(v): out = v;
            case Err(e): TracedAssertions.assertTrue(false, label + " failed: " + Std.string(e));
        }
        return out;
    }
}
