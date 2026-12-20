package org.tiqian.layout;

import org.tiqian.core.CoreTestSupport;

import std.Result;
import org.tiqian.core.Cluster;
import org.tiqian.core.Glyph;
import org.tiqian.core.GlyphRun;
import org.tiqian.core.Rect;
import org.tiqian.shaping.TextShaper.ExplainableStubTextShaper;
import org.tiqian.shaping.TextShaper;
import org.tiqian.shaping.TextShaper.ShapingInput;
import org.tiqian.shaping.TextShaper.ShapingResult;

class InkBoundsTextShaper implements TextShaper {
    final delegate:ExplainableStubTextShaper;

    public function new(?delegate:ExplainableStubTextShaper) {
        this.delegate = delegate == null ? new ExplainableStubTextShaper() : delegate;
    }

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError> {
        final res = ResultTools.try_(delegate.shape(input));
        final runs:Array<GlyphRun> = [];
        for (i in 0...res.glyphRuns.length) {
            final run = res.glyphRuns[i];
            final gs:Array<Glyph> = [];
            for (j in 0...run.glyphs.length) {
                final g = run.glyphs[j];
                var ng:Glyph = null;
                switch (Glyph.create(g.id, g.clusterRange, g.advance, g.x, g.y, g.renderFontKey, new Rect(1.0, 2.0, 9.0, 10.0), g.haltAdvance, g.haltPlacementX)) {
                    case Ok(v): ng = v;
                    case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
                }
                gs.push(ng);
            }
            final features:Array<String> = [];
            for (k in 0...run.openTypeFeatures.length)
                features.push(run.openTypeFeatures[k]);
            runs.push(new GlyphRun(run.range, run.fontKey, gs, run.advance, features));
        }
        return Ok(new ShapingResult(res.clusters, runs, res.decisions));
    }
}

class MultiGlyphMinMaxShaper implements TextShaper {
    final delegate:ExplainableStubTextShaper;

    public function new() {
        delegate = new ExplainableStubTextShaper();
    }

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError> {
        final res = ResultTools.try_(delegate.shape(input));
        final runs:Array<GlyphRun> = [];
        for (i in 0...res.glyphRuns.length) {
            final run = res.glyphRuns[i];
            var g1:Glyph = null;
            switch (Glyph.create(1, input.range, 4.0, 0.0, null, null, new Rect(5.0, 5.0, 5.0, 5.0))) {
                case Ok(v): g1 = v;
                case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
            }
            var g2:Glyph = null;
            switch (Glyph.create(2, input.range, 4.0, 4.0, null, null, new Rect(0.0, 0.0, 10.0, 10.0))) {
                case Ok(v): g2 = v;
                case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
            }
            var g3:Glyph = null;
            switch (Glyph.create(3, input.range, 4.0, 8.0, null, null, new Rect(10.0, 10.0, 0.0, 0.0))) {
                case Ok(v): g3 = v;
                case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
            }
            runs.push(new GlyphRun(run.range, run.fontKey, [g1, g2, g3], run.advance, null));
        }
        return Ok(new ShapingResult(res.clusters, runs, res.decisions));
    }
}

class MultiGlyphBoundsShaper implements TextShaper {
    public var callCount:Int;

    public function new() {
        callCount = 0;
    }

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError> {
        callCount += 1;
        final cluster = new Cluster(input.range, input.text.substring(input.range.start, input.range.end), "test", 16.0, input.displayText);
        final glyphs:Array<Glyph> = [];
        if (callCount % 2 == 0) {
            var g1:Glyph = null;
            switch (Glyph.create(1, input.range, 5.0, 0.0, null, null, new Rect(10.0, 10.0, 20.0, 20.0))) {
                case Ok(v): g1 = v;
                case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
            }
            var g2:Glyph = null;
            switch (Glyph.create(2, input.range, 5.0, 5.0, null, null, new Rect(5.0, 5.0, 25.0, 25.0))) {
                case Ok(v): g2 = v;
                case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
            }
            var g3:Glyph = null;
            switch (Glyph.create(3, input.range, 6.0, 10.0, null, null, new Rect(15.0, 15.0, 15.0, 15.0))) {
                case Ok(v): g3 = v;
                case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
            }
            glyphs.push(g1);
            glyphs.push(g2);
            glyphs.push(g3);
        }
        return Ok(new ShapingResult([cluster], [new GlyphRun(input.range, "test", glyphs, 16.0)], null));
    }
}
