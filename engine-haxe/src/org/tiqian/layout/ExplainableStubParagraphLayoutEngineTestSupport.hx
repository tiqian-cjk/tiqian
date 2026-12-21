package org.tiqian.layout;
import std.Result;
import org.tiqian.core.*;
import org.tiqian.linebreak.Hyphenator.NoHyphenator;
import org.tiqian.shaping.TextShaper;
import org.tiqian.shaping.TextShaper;
import org.tiqian.shaping.TextShaper.ShapingInput;
import org.tiqian.shaping.TextShaper.ShapingResult;
import org.tiqian.font.FontRole;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TestTraceRender;
import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
class ExplainableStubParagraphLayoutEngineTestSupport {
    public static function renderNullableBounds(v:Null<Rect>):String
        return v == null ? "null" : renderBounds(v);

    public static function renderBounds(v:Rect):String
        return Std.string(v);

    public static function start(name:String):TestTraceRecorder {
        var t = new TestTraceRecorder("ExplainableStubParagraphLayoutEngineTest");
        t.section(name);
        return t;
    }

    public static function textLength(s:String):Int
        return s.length;

    public static function graphemeBoundaries(s:String):Result<std.ReadOnlyArray<Int>, TiqianError> {
        final boundaries:std.ReadOnlyArray<Int> = SourceInteractionBoundaries.sourceGraphemeBoundaries(s, ResultTools.propagate(TextRange.create(0, s.length)));
        return Ok(boundaries);
    }

    public static function renderRanges(a:Array<TextRange>):String {
        var s = "[";
        for (i in 0...a.length) {
            if (i > 0)
                s += ", ";
            s += Std.string(a[i]);
        }
        return s + "]";
    }

    public static function renderPairs(a:Array<String>, b:Array<String>):String {
        var s = "[";
        for (i in 0...a.length) {
            if (i > 0)
                s += ", ";
            s += "(" + a[i] + ", " + b[i] + ")";
        }
        return s + "]";
    }

    public static function input(text:String, width:Float, ?style:ParagraphStyle, ?shaper:TextShaper, ?textStyle:TextStyle):Result<LayoutInput, TiqianError> {
        return Ok(new LayoutInput(new TiqianTextContent(text), textStyle, style == null ? new ParagraphStyle(null, null, null, Ic.Zero) : style,
            ResultTools.propagate(LayoutConstraints.create(width))));
    }

    public static function engine(?shaper:TextShaper, ?breaker:LineBreaker):ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine {
        return new ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine(null, null, null, null, null, null, null, null, breaker, null, shaper,
            new NoHyphenator());
    }

    public static function renderStrings(a:Array<String>):String {
        var s = "[";
        for (i in 0...a.length) {
            if (i > 0)
                s += ", ";
            s += "'" + a[i] + "'";
        }
        return s + "]";
    }
}

class EmptyTextShaper implements TextShaper {
    public function new() {}

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError>
        return Ok(new ShapingResult([], []));
}

class FixedBoundsTextShaper implements TextShaper {
    public function new() {}

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError> {
        var text = input.text.substring(input.range.start, input.range.end);
        var c = new Cluster(input.range, text, input.fontDecision.candidate.key, input.range.end - input.range.start == 0 ? 0 : 20, input.displayText);
        var g:Glyph = null;
        switch (Glyph.create(42, input.range, 20, null, null, null, new Rect(1, -10, 12, 2))) {
            case Ok(v): g = v;
            case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
        }
        return Ok(new ShapingResult([c], [new GlyphRun(input.range, input.fontDecision.candidate.key, [g], 20)]));
    }
}
