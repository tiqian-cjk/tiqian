package org.tiqian.layout;
import std.Result;
import org.tiqian.core.*;
import org.tiqian.shaping.TextShaper;
import org.tiqian.shaping.TextShaper.ShapingInput;
import org.tiqian.shaping.TextShaper.ShapingResult;
import org.tiqian.shaping.TextShaper.ExplainableStubTextShaper;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;

import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TiqianError;
class R3GeometryTailCoverageTestSupport {
    public static function layout(text:String, ?maxWidth:Float, ?maxLines:Int, ?spans:Array<TextSpan>, ?rubySpans:Array<RubySpan>,
            ?shaper:TextShaper):Result<LayoutResult, TiqianError> {
        final width = maxWidth == null ? 320.0 : maxWidth;
        final lines = maxLines == null ? 2147483647 : maxLines;
        final ss = spans == null ? [] : spans;
        final rr = rubySpans == null ? [] : rubySpans;
        final engine = new ExplainableStubParagraphLayoutEngine(null, null, null, null, null, null, null, null, null, null, shaper);
        return Ok(ResultTools.propagate(engine.layout(new LayoutInput(new TiqianTextContent(text, ss), null, null, ResultTools.propagate(LayoutConstraints.create(width, null, lines)), null, null, rr))));
    }

    public static function centeredInkShaper():TextShaper
        return new CenteredInkShaper();
}

class CenteredInkShaper implements TextShaper {
    public function new() {}

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError> {
        final res = ResultTools.propagate(new ExplainableStubTextShaper().shape(input));
        final runs:Array<GlyphRun> = [];
        for (i in 0...res.glyphRuns.length) {
            final run = res.glyphRuns[i];
            final glyphs:Array<Glyph> = [];
            for (j in 0...run.glyphs.length) {
                final g = run.glyphs[j];
                var ng:Glyph = null;
                switch (Glyph.create(g.id, g.clusterRange, g.advance, g.x, g.y, g.renderFontKey, new Rect(4.0, 2.0, 12.0, 10.0), g.haltAdvance, g.haltPlacementX)) {
                    case Ok(v): ng = v;
                    case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
                }
                glyphs.push(ng);
            }
            runs.push(new GlyphRun(run.range, run.fontKey, glyphs, run.advance, null));
        }
        return Ok(new ShapingResult(res.clusters, runs, res.decisions));
    }
}
