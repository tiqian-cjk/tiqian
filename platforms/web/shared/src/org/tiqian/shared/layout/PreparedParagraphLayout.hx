package org.tiqian.shared.layout;

import org.tiqian.core.DecorationKind;
import org.tiqian.core.DecorationSpan;
import org.tiqian.core.InlineBoxOuterSpacing;
import org.tiqian.core.InlineBoxSpan;
import org.tiqian.core.InlineObjectSpan;
import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.LayoutInput;
import org.tiqian.core.LayoutResult;
import org.tiqian.core.LineBreakPolicy;
import org.tiqian.core.LineBreakSpan;
import org.tiqian.core.LineLengthGrid;
import org.tiqian.core.ParagraphStyle;
import org.tiqian.core.TextRange;
import org.tiqian.core.TextSpan;
import org.tiqian.core.TextStyle;
import org.tiqian.core.TiqianError;
import org.tiqian.core.TiqianTextContent;
import org.tiqian.core.TiqianIllegalArgumentException;
import org.tiqian.core.TextRangeError;
import org.tiqian.font.FontMetrics.FontMetricsRequest;
import org.tiqian.font.FontMetrics.FontMetricsResolver;
import org.tiqian.font.RawFontMetrics;
import org.tiqian.layout.LineBreaker.LookaheadLineBreaker;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.layout.PlanLowering;
import org.tiqian.layout.PreparedParagraph.PlanWithDiagnostics;
import org.tiqian.layout.PreparedParagraph.PreparedParagraphFns;
import org.tiqian.layout.WidthIndependentAnnotationCache.LruWidthIndependentAnnotationCache;
import org.tiqian.protocol.NamedErrorNames;
import org.tiqian.protocol.ParagraphRequest;
import org.tiqian.protocol.Plan;
import std.Result;
import org.tiqian.shaping.TextShaper;
import org.tiqian.shaping.TextShaper.ShapingError;
import org.tiqian.shaping.TextShaper.ShapingInput;
import org.tiqian.shaping.TextShaper.ShapingResult;

typedef PreparedParagraphCallbacks = {
    shape:ShapingInput->ShapingResult,
    resolve:FontMetricsRequest->RawFontMetrics
}

class CallbackTextShaper implements TextShaper {
    final shapeFn:ShapingInput->ShapingResult;

    public function new(shapeFn:ShapingInput->ShapingResult) {
        this.shapeFn = shapeFn;
    }

    public function shape(input:ShapingInput):Result<ShapingResult, ShapingError> {
        final result:Null<ShapingResult> = shapeFn(input);
        return result == null ? Err(ShapingError.Failed("Host shaping failed")) : Ok(result);
    }
}

class CallbackFontMetricsResolver implements FontMetricsResolver {
    final resolveFn:FontMetricsRequest->RawFontMetrics;

    public function new(resolveFn:FontMetricsRequest->RawFontMetrics) {
        this.resolveFn = resolveFn;
    }

    public function resolve(request:FontMetricsRequest):RawFontMetrics {
        return resolveFn(request);
    }
}

/**
    The prepared-paragraph entries shared by the web client and its workers:
    request normalization, LayoutInput assembly, the layout call and the two
    plan serializations. Host shaping and font metrics arrive as callbacks.
**/
class PreparedParagraphLayout {
    public static function toPlanWithDiagnostics(request:ParagraphRequest, zeroAdvanceEpsilonPx:Float,
            callbacks:PreparedParagraphCallbacks, cache:LruWidthIndependentAnnotationCache,
            renderEvidenceOverride:Null<Bool>):Result<PlanWithDiagnostics, String> {
        final model = PreparedParagraphRequest.normalize(request);
        var valErr1:Null<String> = null;
        switch (PreparedParagraphRequest.validate(model)) {
            case Ok(_): valErr1 = null;
            case Err(issue): valErr1 = NamedErrorNames.describe(issue);
        }
        if (valErr1 != null)
            return Err(valErr1);
        var result:Null<LayoutResult> = null;
        var layoutErr1:Null<String> = null;
        switch (layout(model, callbacks, cache)) {
            case Ok(r): result = r;
            case Err(err): layoutErr1 = err;
        }
        if (layoutErr1 != null || result == null)
            return Err(layoutErr1 != null ? layoutErr1 : "layout failed");
        final renderEvidence = renderEvidenceOverride == null ? shouldRenderEvidence(model, result) : renderEvidenceOverride;
        return Ok(PreparedParagraphFns.toPlanWithDiagnostics(result, renderEvidence, zeroAdvanceEpsilonPx));
    }

    public static function toPlan(request:ParagraphRequest, callbacks:PreparedParagraphCallbacks,
            cache:LruWidthIndependentAnnotationCache, renderEvidenceOverride:Null<Bool>):Result<Plan, String> {
        final model = PreparedParagraphRequest.normalize(request);
        var valErr2:Null<String> = null;
        switch (PreparedParagraphRequest.validate(model)) {
            case Ok(_): valErr2 = null;
            case Err(issue): valErr2 = NamedErrorNames.describe(issue);
        }
        if (valErr2 != null)
            return Err(valErr2);
        var result:Null<LayoutResult> = null;
        var layoutErr2:Null<String> = null;
        switch (layout(model, callbacks, cache)) {
            case Ok(r): result = r;
            case Err(err): layoutErr2 = err;
        }
        if (layoutErr2 != null || result == null)
            return Err(layoutErr2 != null ? layoutErr2 : "layout failed");
        final renderEvidence = renderEvidenceOverride == null ? shouldRenderEvidence(model, result) : renderEvidenceOverride;
        return Ok(PlanLowering.toPlan(result, renderEvidence));
    }

    static function layout(model:ParagraphRequest, callbacks:PreparedParagraphCallbacks,
            cache:LruWidthIndependentAnnotationCache):Result<LayoutResult, String> {
        final textSpans = [];
        for (span in model.textSpans) {
            var range:Null<TextRange> = null;
            var rErr:Null<String> = null;
            switch (TextRange.create(span.start, span.end)) {
                case Ok(r): range = r;
                case Err(e): rErr = TiqianErrors.message(e);
            }
            if (rErr != null || range == null)
                return Err(rErr != null ? rErr : "invalid text span range");
            textSpans.push(new TextSpan(range, new TextStyle(nonBlank(span.families),
                span.fontSizePx, model.locale, span.fontWeight, span.italic, span.baselineShift)));
        }
        final lineBreakSpans = [];
        for (span in model.lineBreakSpans) {
            var policy:Null<LineBreakPolicy> = null;
            var pErr:Null<String> = null;
            switch (lineBreakPolicy(span.policy)) {
                case Ok(p): policy = p;
                case Err(err): pErr = err;
            }
            if (pErr != null || policy == null)
                return Err(pErr != null ? pErr : "invalid line break policy");
            var range:Null<TextRange> = null;
            var rErr:Null<String> = null;
            switch (TextRange.create(span.start, span.end)) {
                case Ok(r): range = r;
                case Err(e): rErr = TiqianErrors.message(e);
            }
            if (rErr != null || range == null)
                return Err(rErr != null ? rErr : "invalid line break span range");
            lineBreakSpans.push(new LineBreakSpan(range, policy));
        }
        final content = new TiqianTextContent(model.text, textSpans, model.sourceBoundaries, lineBreakSpans);
        final decorations = [];
        for (decoration in model.decorations) {
            var kind:Null<DecorationKind> = null;
            var kErr:Null<String> = null;
            switch (decorationKind(decoration.kind)) {
                case Ok(k): kind = k;
                case Err(err): kErr = err;
            }
            if (kErr != null || kind == null)
                return Err(kErr != null ? kErr : "invalid decoration kind");
            var range:Null<TextRange> = null;
            var rErr:Null<String> = null;
            switch (TextRange.create(decoration.start, decoration.end)) {
                case Ok(r): range = r;
                case Err(e): rErr = TiqianErrors.message(e);
            }
            if (rErr != null || range == null)
                return Err(rErr != null ? rErr : "invalid decoration range");
            decorations.push(new DecorationSpan(range, kind));
        }
        final inlineBoxes = [];
        for (box in model.inlineBoxes) {
            var spacing:Null<InlineBoxOuterSpacing> = null;
            var sErr:Null<String> = null;
            switch (inlineBoxOuterSpacing(box.outerSpacing)) {
                case Ok(s): spacing = s;
                case Err(err): sErr = err;
            }
            if (sErr != null || spacing == null)
                return Err(sErr != null ? sErr : "invalid inline box spacing");
            var range:Null<TextRange> = null;
            var rErr:Null<String> = null;
            switch (TextRange.create(box.start, box.end)) {
                case Ok(r): range = r;
                case Err(e): rErr = TiqianErrors.message(e);
            }
            if (rErr != null || range == null)
                return Err(rErr != null ? rErr : "invalid inline box range");
            inlineBoxes.push(new InlineBoxSpan(range, box.inlineStart, box.inlineEnd, spacing));
        }
        final inlineObjects = [];
        for (object in model.inlineObjects) {
            var range:Null<TextRange> = null;
            var rErr:Null<String> = null;
            switch (TextRange.create(object.start, object.end)) {
                case Ok(r): range = r;
                case Err(e): rErr = TiqianErrors.message(e);
            }
            if (rErr != null || range == null)
                return Err(rErr != null ? rErr : "invalid inline object range");
            inlineObjects.push(new InlineObjectSpan(range, object.advance, object.ascent, object.descent));
        }
        final gapEm = model.emphasisDotGapEm == null ? 0.1 : model.emphasisDotGapEm;
        var constraints:Null<LayoutConstraints> = null;
        var cErr:Null<String> = null;
        switch (LayoutConstraints.create(model.maxWidthPx)) {
            case Ok(c): constraints = c;
            case Err(e): cErr = TiqianErrors.message(e);
        }
        if (cErr != null || constraints == null)
            return Err(cErr != null ? cErr : "invalid layout constraints");
        final input = new LayoutInput(
            content,
            new TextStyle(nonBlank(model.fontFamilies), model.fontSizePx, model.locale, model.fontWeight, model.italic),
            new ParagraphStyle(null, null, model.lineHeightPx, model.firstLineIndentIc, null, null,
                new LineLengthGrid(model.lineLengthGridEnabled), null, null, gapEm),
            constraints,
            null,
            decorations,
            null,
            inlineBoxes,
            inlineObjects
        );
        final engine = new ExplainableStubParagraphLayoutEngine(null, null, null,
            new CallbackFontMetricsResolver(callbacks.resolve), null, null, null, null, new LookaheadLineBreaker(), null,
            new CallbackTextShaper(callbacks.shape), null, cache, true);
        return switch (engine.layout(input)) {
            case Ok(r): Ok(r);
            case Err(e): Err(TiqianErrors.message(e));
        };
    }

    static function shouldRenderEvidence(model:ParagraphRequest, result:LayoutResult):Bool {
        return model.textSpans.length > 0 || model.inlineBoxes.length > 0 || model.decorations.length > 0
            || result.input.inlineObjects.length > 0;
    }

    static function nonBlank(families:Array<String>):Array<String> {
        final out:Array<String> = [];
        for (family in families) {
            if (StringTools.trim(family).length > 0) out.push(family);
        }
        return out;
    }

    static function lineBreakPolicy(name:String):Result<LineBreakPolicy, String> {
        if (name == "ProgressiveTechnical") return Ok(ProgressiveTechnical);
        return Err(invalidEnumMessage("org.tiqian.core.LineBreakPolicy.", name));
    }

    static function decorationKind(name:String):Result<DecorationKind, String> {
        if (name == "Emphasis") return Ok(Emphasis);
        if (name == "Mourning") return Ok(Mourning);
        if (name == "ProperNoun") return Ok(ProperNoun);
        if (name == "BookTitle") return Ok(BookTitle);
        return Err(invalidEnumMessage("org.tiqian.core.DecorationKind.", name));
    }

    static function inlineBoxOuterSpacing(name:String):Result<InlineBoxOuterSpacing, String> {
        if (name == "Narrow") return Ok(Narrow);
        if (name == "Source") return Ok(Source);
        return Err(invalidEnumMessage("org.tiqian.core.InlineBoxOuterSpacing.", name));
    }

    static function invalidEnumMessage(qualified:String, name:String):String {
        return "No enum constant " + qualified + name;
    }
}
