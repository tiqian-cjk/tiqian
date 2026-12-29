package org.tiqian.shaping;

using std.Functional;

import std.ReadOnlyArray;
import std.Result;
import org.tiqian.core.Cluster;
import org.tiqian.core.Glyph;
import org.tiqian.core.GlyphRun;
import org.tiqian.core.ShapingDecisionInfo;
import org.tiqian.core.TextRange;
import org.tiqian.core.TextStyle;
import org.tiqian.core.TiqianError;
import org.tiqian.core.TiqianIllegalArgumentException;
import org.tiqian.core.IllegalStateException;
import org.tiqian.font.FontPolicy.FontDecision;

@:dataClass
@:mainOnly
class ShapingInput {
    public final text:String;
    public final range:TextRange;
    public final style:TextStyle;
    public final fontDecision:FontDecision;
    public final displayText:String;
    public final script:Null<String>;
    public final openTypeFeatures:ReadOnlyArray<String>;

    public function new(text:String, range:TextRange, style:TextStyle, fontDecision:FontDecision, ?displayText:Null<String>, ?openTypeFeatures:ReadOnlyArray<String>, ?script:Null<String>) {
        this.text = text;
        this.range = range;
        this.style = style;
        this.fontDecision = fontDecision;
        this.displayText = displayText == null ? text.substring(range.start, range.end) : displayText;
        this.script = script;
        this.openTypeFeatures = openTypeFeatures == null ? [] : openTypeFeatures;
    }
}

@:dataClass
@:mainOnly
class ShapingResult {
    public final clusters:ReadOnlyArray<Cluster>;
    public final glyphRuns:ReadOnlyArray<GlyphRun>;
    public final decisions:ReadOnlyArray<ShapingDecisionInfo>;

    public function new(clusters:ReadOnlyArray<Cluster>, glyphRuns:ReadOnlyArray<GlyphRun>, ?decisions:ReadOnlyArray<ShapingDecisionInfo>) {
        this.clusters = clusters;
        this.glyphRuns = glyphRuns;
        this.decisions = decisions == null ? [] : decisions;
    }
}

@:mainOnly
class ShapingIssue {
    public static final UNVERIFIED_DISPLAY_SUBSTITUTION_COVERAGE_ISSUE:String = "UnverifiedDisplaySubstitutionCoverage";
    public static final PLATFORM_MULTI_FACE_STRING_DRAW_ISSUE:String = "PlatformMultiFaceStringDraw";
}

@:mainOnly
enum ShapingError {
    Unimplemented(message:String);
    Failed(message:String);
}

@:mainOnly
class ShapingErrors {
    public static function message(error:ShapingError):String {
        return switch (error) {
            case Unimplemented(msg): msg;
            case Failed(msg): msg;
        };
    }
}

@:mainOnly
interface TextShaper {
    function shape(input:ShapingInput):Result<ShapingResult, ShapingError>;
}

@:mainOnly
enum ShapingSource {
    Stub;
    JvmAwt;
    AndroidPaint;
    Skia;
    HarfBuzz;
    CoreText;
}

@:mainOnly
class ExplainableStubTextShaper implements TextShaper {
    public function new() {}

    public function shape(input:ShapingInput):Result<ShapingResult, ShapingError> {
        var sourceText = input.text.substring(input.range.start, input.range.end);
        var glyphCount = codePointCount(input.displayText);
        if (glyphCount < 1)
            glyphCount = 1;
        var advance = input.style.fontSize * nominalAdvanceEm(sourceText, input.displayText);
        var cluster = new Cluster(input.range, sourceText, input.fontDecision.candidate.key, advance, input.displayText);
        var glyphAdvance = advance / glyphCount;
        var glyphs:Array<Glyph> = [];
        var glyphId = 0;
        while (glyphId < glyphCount) {
            var glyph:Null<Glyph> = null;
            var glyphErr:Null<TiqianError> = null;
            switch (Glyph.create(glyphId, input.range, glyphAdvance, glyphAdvance * glyphId)) {
                case Ok(g): glyph = g;
                case Err(e): glyphErr = e;
            }
            if (glyphErr != null || glyph == null)
                return Err(Failed(glyphErr == null ? "Invalid glyph." : TiqianErrors.message(glyphErr)));
            glyphs.push(glyph);
            glyphId++;
        }
        // The legacy stub shaper (`engine/src/commonMain/kotlin/org/tiqian/shaping/TextShaper.kt:74`)
        // constructs the run without the feature list, so the `GlyphRun`
        // default (`engine/src/commonMain/kotlin/org/tiqian/core/LayoutModel.kt:38`)
        // applies and every stub run carries empty features. Requested
        // features stay on `ShapingInput` for the shapers that replay them.
        var run = new GlyphRun(input.range, input.fontDecision.candidate.key, glyphs, advance);
        var decision = new ShapingDecisionInfo(input.range, sourceText, input.displayText, input.fontDecision.candidate.key, glyphCount, advance,
            Type.enumConstructor(ShapingSource.Stub), "ExplainableStubTextShaper:nominal-em-advance", glyphCount);
        return Ok(new ShapingResult([cluster], [run], [decision]));
    }

    private static function nominalAdvanceEm(source:String, displayText:String):Float {
        if (source == "\u2E3A" || displayText == "\u2E3A")
            return 2.0;
        if (source.length > 0) {
            var allSpaces = true;
            var i = 0;
            while (i < source.length) {
                if (source.charCodeAt(i) != 0x20)
                    allSpaces = false;
                i++;
            }
            if (allSpaces)
                return 0.5 * source.length;
        }
        var a = codePointCount(source);
        var b = codePointCount(displayText);
        return (a > b ? a : b);
    }

    private static function codePointCount(value:String):Int {
        var count = 0;
        var index = 0;
        while (index < value.length) {
            var code = value.charCodeAt(index);
            if (code >= 0xD800 && code <= 0xDBFF && index + 1 < value.length) {
                var next = value.charCodeAt(index + 1);
                if (next >= 0xDC00 && next <= 0xDFFF)
                    index += 2;
                else
                    index++;
            } else
                index++;
            count++;
        }
        return count;
    }
}

@:mainOnly
class UnimplementedTextShaper implements TextShaper {
    public function new() {}

    public function shape(input:ShapingInput):Result<ShapingResult, ShapingError> {
        return Err(Unimplemented("Text shaping is platform-specific and has not been wired for this target yet."));
    }
}
