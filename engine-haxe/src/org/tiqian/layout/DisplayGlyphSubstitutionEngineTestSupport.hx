package org.tiqian.layout;

import org.tiqian.core.TiqianError;
import org.tiqian.test.trace.TracedAssertions;
import std.Result;
import org.tiqian.clreq.*;
import org.tiqian.core.*;
import org.tiqian.layout.LineBreaker.LookaheadLineBreaker;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.shaping.TextShaper;
import org.tiqian.shaping.TextShaper.ShapingInput;
import org.tiqian.shaping.TextShaper.ShapingResult;
import org.tiqian.shaping.TextShaper.ExplainableStubTextShaper;
import org.tiqian.test.trace.TestTraceRender;
import std.ReadOnlyArray;

import org.tiqian.core.LayoutConstraints;
typedef JustifiedDashHit = {dash:Cluster, decision:JustificationDecisionInfo};

class DisplayGlyphSubstitutionEngineTestSupport {
    public static function defaultEngine():ExplainableStubParagraphLayoutEngine {
        return new ExplainableStubParagraphLayoutEngine();
    }

    public static function profileEngine(policy:CjkPunctuationGlyphPolicy, ?coalesce:Array<Int>):ExplainableStubParagraphLayoutEngine {
        return new ExplainableStubParagraphLayoutEngine(null, null, new GlyphPolicyResolver(policy, coalesce));
    }

    public static function shaperEngine(shaper:TextShaper):ExplainableStubParagraphLayoutEngine {
        return new ExplainableStubParagraphLayoutEngine(null, null, null, null, null, null, null, null, null, null, shaper);
    }

    public static function lookaheadShaperEngine(shaper:TextShaper):ExplainableStubParagraphLayoutEngine {
        return new ExplainableStubParagraphLayoutEngine(null, null, null, null, null, null, null, null, new LookaheadLineBreaker(), null, shaper);
    }

    public static function layout320(engine:ExplainableStubParagraphLayoutEngine, text:String):Result<LayoutResult, TiqianError> {
        return Ok(ResultTools.propagate(engine.layout(new LayoutInput(new TiqianTextContent(text), null, new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(320))))));
    }

    public static function layout320WithSpans(engine:ExplainableStubParagraphLayoutEngine, text:String, spans:Array<TextSpan>):Result<LayoutResult, TiqianError> {
        return Ok(ResultTools.propagate(engine.layout(new LayoutInput(new TiqianTextContent(text, spans), null, new ParagraphStyle(null, null, null, Ic.Zero),
            ResultTools.propagate(LayoutConstraints.create(320))))));
    }

    public static function layoutWithoutGrid(engine:ExplainableStubParagraphLayoutEngine, text:String, maxWidth:Float):Result<LayoutResult, TiqianError> {
        return Ok(ResultTools.propagate(engine.layout(new LayoutInput(new TiqianTextContent(text), null,
            new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), ResultTools.propagate(LayoutConstraints.create(maxWidth))))));
    }

    public static function findJustifiedDashHit(engine:ExplainableStubParagraphLayoutEngine, text:String):Result<JustifiedDashHit, TiqianError> {
        var cells = 13;
        while (cells <= 30) {
            final result = ResultTools.propagate(layoutWithoutGrid(engine, text, cells * 16 + 7));
            final dash = singleClusterWithText(result, "\u2014\u2014");
            final found = firstJustificationDecisionCovering(result, dash.range);
            if (found != null && found.allocations.length > 0) {
                final decision:JustificationDecisionInfo = found;
                return Ok({dash: dash, decision: decision});
            }
            cells++;
        }
        var out:Null<JustifiedDashHit> = null;
        TracedAssertions.assertTrue(false, "findJustifiedDashHit failed: " + Std.string(TiqianError.InvalidState("no width produced a justified line containing the dash")));
        return Ok(out);
    }

    public static function firstClusterWithText(r:LayoutResult, s:String):Cluster {
        for (i in 0...r.clusters.length) {
            if (r.clusters[i].text == s) {
                return r.clusters[i];
            }
        }
        var out:Null<Cluster> = null;
        TracedAssertions.assertTrue(false, "firstClusterWithText failed: " + Std.string(TiqianError.InvalidState("No cluster with text " + s)));
        return cast(out, Cluster);
    }

    public static function singleCluster(r:LayoutResult):Cluster {
        if (r.clusters.length != 1) {
            var out:Null<Cluster> = null;
            TracedAssertions.assertTrue(false, "singleCluster failed: " + Std.string(TiqianError.InvalidState("Expected a single cluster, found " + r.clusters.length)));
            return cast(out, Cluster);
        }
        return r.clusters[0];
    }

    public static function singleClusterWithText(r:LayoutResult, s:String):Cluster {
        var found:Cluster = null;
        var count = 0;
        for (i in 0...r.clusters.length) {
            if (r.clusters[i].text == s) {
                found = r.clusters[i];
                count++;
            }
        }
        if (count != 1) {
            var out:Null<Cluster> = null;
            TracedAssertions.assertTrue(false, "singleClusterWithText failed: " + Std.string(TiqianError.InvalidState("Expected a single cluster with text " + s + ", found " + count)));
            return cast(out, Cluster);
        }
        return found;
    }

    public static function singleFontDecisionWithSourceText(r:LayoutResult, s:String):FontDecisionInfo {
        var found:FontDecisionInfo = null;
        var count = 0;
        for (i in 0...r.debug.fontDecisions.length) {
            if (r.debug.fontDecisions[i].sourceText == s) {
                found = r.debug.fontDecisions[i];
                count++;
            }
        }
        if (count != 1) {
            var out:Null<FontDecisionInfo> = null;
            TracedAssertions.assertTrue(false, "singleFontDecisionWithSourceText failed: " + Std.string(TiqianError.InvalidState("Expected a single font decision with source text " + s + ", found " + count)));
            return cast(out, FontDecisionInfo);
        }
        return found;
    }

    public static function singlePunctuationDecision(r:LayoutResult):PunctuationDecisionInfo {
        if (r.debug.punctuationDecisions.length != 1) {
            var out:Null<PunctuationDecisionInfo> = null;
            TracedAssertions.assertTrue(false, "singlePunctuationDecision failed: " + Std.string(TiqianError.InvalidState("Expected a single punctuation decision, found " + r.debug.punctuationDecisions.length)));
            return cast(out, PunctuationDecisionInfo);
        }
        return r.debug.punctuationDecisions[0];
    }

    public static function singleGlyphWithClusterRange(r:LayoutResult, range:TextRange):Glyph {
        var found:Glyph = null;
        var count = 0;
        for (ri in 0...r.glyphRuns.length) {
            final glyphs = r.glyphRuns[ri].glyphs;
            for (gi in 0...glyphs.length) {
                if (glyphs[gi].clusterRange.start == range.start && glyphs[gi].clusterRange.end == range.end) {
                    found = glyphs[gi];
                    count++;
                }
            }
        }
        if (count != 1) {
            var out:Null<Glyph> = null;
            TracedAssertions.assertTrue(false, "singleGlyphWithClusterRange failed: " + Std.string(TiqianError.InvalidState("Expected a single glyph for range " + range.toString() + ", found " + count)));
            return cast(out, Glyph);
        }
        return found;
    }

    public static function firstJustificationDecisionCovering(r:LayoutResult, range:TextRange):Null<JustificationDecisionInfo> {
        for (i in 0...r.debug.justificationDecisions.length) {
            final d = r.debug.justificationDecisions[i];
            if (range.start >= d.lineRange.start && range.end <= d.lineRange.end) {
                return d;
            }
        }
        return null;
    }

    public static function renderNullableFloats(a:Array<Null<Float>>):String {
        final parts:Array<String> = [];
        for (i in 0...a.length) {
            parts.push(a[i] == null ? "-" : TestTraceRender.renderFloat(a[i]));
        }
        return "[" + parts.join(", ") + "]";
    }

    public static function renderStringListArray(a:Array<ReadOnlyArray<String>>):String {
        final parts:Array<String> = [];
        for (i in 0...a.length) {
            parts.push(TestTraceRender.renderStringArray(a[i]));
        }
        return "[" + parts.join(", ") + "]";
    }
}

class GlyphPolicyResolver implements ClreqProfileResolver {
    final policy:CjkPunctuationGlyphPolicy;
    final coalesce:Null<Array<Int>>;

    public function new(policy:CjkPunctuationGlyphPolicy, ?coalesce:Array<Int>) {
        this.policy = policy;
        this.coalesce = coalesce;
    }

    public function resolve(profileId:LayoutProfileId):ClreqProfile {
        final base = ClreqProfile.MainlandHorizontal;
        return new ClreqProfile(base.id, base.strictness, base.region, policy, coalesce, null, base.gluePlacement, base.adjustment, base.kinsokuMode,
            base.punctuationWidth);
    }
}

class PerGlyphQuoteRunShaper implements TextShaper {
    final delegate:ExplainableStubTextShaper;

    public function new() {
        delegate = new ExplainableStubTextShaper();
    }

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError> {
        if (input.displayText != "A\u2019B") {
            return delegate.shape(input);
        }
        final clusters:Array<Cluster> = [];
        var index = input.range.start;
        while (index < input.range.end) {
            var clusterRange:org.tiqian.core.TextRange = null;
            switch (org.tiqian.core.TextRange.create(index, index + 1)) {
                case Ok(r): clusterRange = r;
                case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
            }
            clusters.push(new Cluster(clusterRange, input.text.substring(index, index + 1), input.fontDecision.candidate.key, 16,
                input.displayText.substring(index - input.range.start, index + 1 - input.range.start)));
            index++;
        }
        final runs:Array<GlyphRun> = [];
        for (glyphId in 0...clusters.length) {
            final cluster = clusters[glyphId];
            final features:Array<String> = cluster.text == "\u2019" ? ["pwid", "palt"] : [];
            var g:Glyph = null;
            switch (Glyph.create(glyphId, cluster.range, cluster.advance)) {
                case Ok(v): g = v;
                case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
            }
            runs.push(new GlyphRun(cluster.range, cluster.fontKey, [g], cluster.advance, features));
        }
        return Ok(new ShapingResult(clusters, runs));
    }
}

class SingleClusterNoBoundsShaper implements TextShaper {
    public function new() {}

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError> {
        var g:Glyph = null;
        switch (Glyph.create(0, input.range, 16)) {
            case Ok(v): g = v;
            case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
        }
        return Ok(new ShapingResult([
            new Cluster(input.range, input.text.substring(input.range.start, input.range.end), input.fontDecision.candidate.key, 16, input.displayText)
        ], [
            new GlyphRun(input.range, input.fontDecision.candidate.key, [g], 16)
        ]));
    }
}

class SingleClusterAmbiguousShaper implements TextShaper {
    public function new() {}

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError> {
        var g:Glyph = null;
        switch (Glyph.create(0, input.range, 32, null, null, null, new Rect(2, -10, 30, -6))) {
            case Ok(v): g = v;
            case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
        }
        return Ok(new ShapingResult([
            new Cluster(input.range, input.text.substring(input.range.start, input.range.end), input.fontDecision.candidate.key, 32, input.displayText)
        ], [
            new GlyphRun(input.range, input.fontDecision.candidate.key, [g], 32)
        ]));
    }
}

class MissingGlyphReportingShaper implements TextShaper {
    final delegate:ExplainableStubTextShaper;

    public function new() {
        delegate = new ExplainableStubTextShaper();
    }

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError> {
        final res = ResultTools.propagate(delegate.shape(input));
        if (input.displayText.indexOf("\u2E3A") < 0) {
            return Ok(res);
        }
        final decisions:Array<ShapingDecisionInfo> = [];
        for (i in 0...res.decisions.length) {
            final d = res.decisions[i];
            decisions.push(new ShapingDecisionInfo(d.range, d.sourceText, d.displayText, d.fontKey, d.glyphCount, d.advance, d.source, d.reason,
                d.glyphsWithoutInkBounds, 1, d.resolvedFace, d.script, d.language, d.strategy, d.featureEvidence, d.capabilityIssue));
        }
        return Ok(new ShapingResult(res.clusters, res.glyphRuns, decisions));
    }
}

class UnverifiedCoverageReportingShaper implements TextShaper {
    final delegate:ExplainableStubTextShaper;

    public function new() {
        delegate = new ExplainableStubTextShaper();
    }

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError> {
        final res = ResultTools.propagate(delegate.shape(input));
        if (input.displayText.indexOf("\u22EF") < 0) {
            return Ok(res);
        }
        final decisions:Array<ShapingDecisionInfo> = [];
        for (i in 0...res.decisions.length) {
            final d = res.decisions[i];
            decisions.push(new ShapingDecisionInfo(d.range, d.sourceText, d.displayText, d.fontKey, d.glyphCount, d.advance, d.source, d.reason,
                d.glyphsWithoutInkBounds, d.missingGlyphs, d.resolvedFace, d.script, d.language, d.strategy, d.featureEvidence,
                "UnverifiedDisplaySubstitutionCoverage"));
        }
        return Ok(new ShapingResult(res.clusters, res.glyphRuns, decisions));
    }
}

class DashInkOverrideShaper implements TextShaper {
    final delegate:ExplainableStubTextShaper;
    final overrideAdvance:Float;
    final ink:Rect;
    final fullOverride:Bool;

    public function new(overrideAdvance:Float, ink:Rect, fullOverride:Bool) {
        delegate = new ExplainableStubTextShaper();
        this.overrideAdvance = overrideAdvance;
        this.ink = ink;
        this.fullOverride = fullOverride;
    }

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError> {
        final res = ResultTools.propagate(delegate.shape(input));
        if (input.displayText.indexOf("\u2E3A") < 0) {
            return Ok(res);
        }
        if (!fullOverride) {
            return Ok(new ShapingResult(res.clusters, ResultTools.propagate(overrideRuns(res)), res.decisions));
        }
        final clusters:Array<Cluster> = [];
        for (i in 0...res.clusters.length) {
            final c = res.clusters[i];
            clusters.push(new Cluster(c.range, c.text, c.fontKey, overrideAdvance, c.displayText, c.baselineShift, c.leadingLayoutAdvance, c.glyphInlineShift));
        }
        final decisions:Array<ShapingDecisionInfo> = [];
        for (i in 0...res.decisions.length) {
            final d = res.decisions[i];
            decisions.push(new ShapingDecisionInfo(d.range, d.sourceText, d.displayText, d.fontKey, d.glyphCount, overrideAdvance, d.source, d.reason,
                d.glyphsWithoutInkBounds, d.missingGlyphs, d.resolvedFace, d.script, d.language, d.strategy, d.featureEvidence, d.capabilityIssue));
        }
        return Ok(new ShapingResult(clusters, ResultTools.propagate(overrideRuns(res)), decisions));
    }

    function overrideRuns(res:ShapingResult):Result<std.ReadOnlyArray<GlyphRun>, org.tiqian.shaping.TextShaper.ShapingError> {
        final runs:Array<GlyphRun> = [];
        for (ri in 0...res.glyphRuns.length) {
            final run = res.glyphRuns[ri];
            final glyphs:Array<Glyph> = [];
            for (gi in 0...run.glyphs.length) {
                final g = run.glyphs[gi];
                var ng:Glyph = null;
                switch (Glyph.create(g.id, g.clusterRange, overrideAdvance, g.x, g.y, g.renderFontKey, ink, g.haltAdvance, g.haltPlacementX)) {
                    case Ok(v): ng = v;
                    case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
                }
                glyphs.push(ng);
            }
            runs.push(new GlyphRun(run.range, run.fontKey, glyphs, fullOverride ? overrideAdvance : run.advance, null));
        }
        return Ok(runs);
    }
}

class TwoGlyphEllipsisShaper implements TextShaper {
    final delegate:ExplainableStubTextShaper;

    public function new() {
        delegate = new ExplainableStubTextShaper();
    }

    public function shape(input:ShapingInput):Result<ShapingResult, org.tiqian.shaping.TextShaper.ShapingError> {
        if (input.displayText != "\u22EF\u22EF") {
            return delegate.shape(input);
        }
        var g1:Glyph = null;
        switch (Glyph.create(1, input.range, 16, 0, null, null, new Rect(1.5, -7, 14.5, -5))) {
            case Ok(v): g1 = v;
            case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
        }
        var g2:Glyph = null;
        switch (Glyph.create(2, input.range, 16, 16, null, null, new Rect(1.5, -7, 14.5, -5))) {
            case Ok(v): g2 = v;
            case Err(e): return Err(org.tiqian.shaping.TextShaper.ShapingError.Failed(org.tiqian.core.TiqianError.TiqianErrors.message(e)));
        }
        return Ok(new ShapingResult([
            new Cluster(input.range, input.text.substring(input.range.start, input.range.end), input.fontDecision.candidate.key, 32, input.displayText)
        ], [
            new GlyphRun(input.range, input.fontDecision.candidate.key, [g1, g2], 32)
        ]));
    }
}
