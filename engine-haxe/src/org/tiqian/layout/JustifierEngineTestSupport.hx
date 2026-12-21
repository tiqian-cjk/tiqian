package org.tiqian.layout;
import std.Result;
import org.tiqian.core.*;
import org.tiqian.clreq.*;
import org.tiqian.test.trace.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.shaping.TextShaper.ShapingInput;
import org.tiqian.shaping.TextShaper;
import org.tiqian.shaping.TextShaper.ShapingResult;
import org.tiqian.linebreak.Hyphenator.NoHyphenator;

import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TiqianError;
using std.RecordCopy;

class JustifierEngineTestSupport {
    public static function start(n:String):TestTraceRecorder {
        var t = new TestTraceRecorder("JustifierEngineTest");
        t.section(n);
        return t;
    }

    public static function engine():ExplainableStubParagraphLayoutEngine {
        var p = ClreqProfile.MainlandHorizontal;
        var r:ClreqProfileResolver = new Fixed(p.copy(adjustment = p.adjustment.copy(lineAdjustment = LineAdjustmentStrategy.PushOutOnly)));
        return new ExplainableStubParagraphLayoutEngine(null, null, r);
    }

    public static function positioned():ExplainableStubParagraphLayoutEngine
        return new ExplainableStubParagraphLayoutEngine(null, null,
            new Fixed(ClreqProfile.MainlandHorizontal.copy(adjustment = ClreqProfile.MainlandHorizontal.adjustment.copy(lineAdjustment = LineAdjustmentStrategy.PushOutOnly))),
            null, null, null, null, null, null, null, new PositionedPairShaper(), new NoHyphenator());

    public static function layout(text:String, width:Float):Result<LayoutResult, TiqianError>
        return Ok(ResultTools.propagate(engine().layout(new LayoutInput(new TiqianTextContent(text), null, new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(width))))));

    public static function allocationsText(list:std.ReadOnlyArray<JustificationAllocationInfo>):String {
        var out:Array<String> = [];
        for (i in 0...list.length)
            out.push(Std.string(list[i]));
        return "[" + out.join(", ") + "]";
    }
}

class Fixed implements ClreqProfileResolver {
    var p:ClreqProfile;

    public function new(p:ClreqProfile)
        this.p = p;

    public function resolve(id:LayoutProfileId):ClreqProfile
        return p;
}

class PositionedPairShaper implements TextShaper {
    public function new() {}

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError> {
        var text = input.text.substring(input.range.start, input.range.end);
        var advance = text == "AV" ? 10 : text.length * 16;
        var gs:Array<Glyph> = [];
        if (text == "AV") {
            var g1:Glyph = null;
            switch (Glyph.create(1, input.range, 5, 0, 0, null)) {
                case Ok(v): g1 = v;
                case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
            }
            var g2:Glyph = null;
            switch (Glyph.create(2, input.range, 5, 5, 0, null)) {
                case Ok(v): g2 = v;
                case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
            }
            gs.push(g1);
            gs.push(g2);
        } else {
            var g3:Glyph = null;
            switch (Glyph.create(3, input.range, advance, 0, 0, null)) {
                case Ok(v): g3 = v;
                case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
            }
            gs.push(g3);
        }
        return Ok(new ShapingResult([
            new Cluster(input.range, text, input.fontDecision.candidate.key, advance, input.displayText)
        ], [new GlyphRun(input.range, input.fontDecision.candidate.key, gs, advance)]));
    }
}
