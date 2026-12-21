package org.tiqian.shaping;
import org.tiqian.shaping.TextShaper.ShapingIssue;

import org.tiqian.font.FontRole;
import org.tiqian.shaping.TextShaper.ShapingSource;
import org.tiqian.shaping.TextShaper.ExplainableStubTextShaper;
import org.tiqian.shaping.TextShaper.UnimplementedTextShaper;
import org.tiqian.shaping.TextShaper.ShapingSource;
import org.tiqian.shaping.TextShaper.ExplainableStubTextShaper;
import org.tiqian.shaping.TextShaper.UnimplementedTextShaper;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import org.tiqian.core.TiqianError;
import std.Result;
class TextShaperCoverageTest {
    @:test public static function coversAllShapingSourceEnumEntries():Void {
        new TestTraceRecorder("TextShaperCoverageTest").section("coversAllShapingSourceEnumEntries");
        var sources:Array<ShapingSource> = Type.allEnums(ShapingSource);
        var hasStub = false;
        var hasJvmAwt = false;
        var hasAndroidPaint = false;
        var hasSkia = false;
        var hasHarfBuzz = false;
        var hasCoreText = false;
        var e = 0;
        while (e < sources.length) {
            var entry = sources[e];
            if (entry == ShapingSource.Stub)
                hasStub = true;
            if (entry == ShapingSource.JvmAwt)
                hasJvmAwt = true;
            if (entry == ShapingSource.AndroidPaint)
                hasAndroidPaint = true;
            if (entry == ShapingSource.Skia)
                hasSkia = true;
            if (entry == ShapingSource.HarfBuzz)
                hasHarfBuzz = true;
            if (entry == ShapingSource.CoreText)
                hasCoreText = true;
            e += 1;
        }
        TracedAssertions.assertTrue(hasStub);
        TracedAssertions.assertTrue(hasJvmAwt);
        TracedAssertions.assertTrue(hasAndroidPaint);
        TracedAssertions.assertTrue(hasSkia);
        TracedAssertions.assertTrue(hasHarfBuzz);
        TracedAssertions.assertTrue(hasCoreText);
        TracedAssertions.assertEqualsInt(6, sources.length);
        var i = 0;
        while (i < sources.length) {
            var source = sources[i];
            var name = Type.enumConstructor(source);
            TracedAssertions.assertEqualsRendered(name, Type.enumConstructor(Type.createEnum(ShapingSource, name)));
            i++;
        }
    }

    @:test public static function unimplementedTextShaperThrowsOnShape():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextShaperCoverageTest").section("unimplementedTextShaperThrowsOnShape");
        var errorMessage = "";
        switch (new UnimplementedTextShaper().shape(ResultTools.propagate(TextShaperCoverageTestSupport.input("test")))) {
            case Ok(_):
                errorMessage = "";
            case Err(error):
                errorMessage = org.tiqian.shaping.TextShaper.ShapingErrors.message(error);
        }
        TracedAssertions.assertTrue(errorMessage.indexOf("platform-specific") >= 0);
    
        return Ok(true);
    }

    @:test public static function explainableStubNominalAdvanceBranches():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextShaperCoverageTest").section("explainableStubNominalAdvanceBranches");
        var shaper = new ExplainableStubTextShaper();
        TracedAssertions.assertEqualsFloat(32.0, TextShaperCoverageTestSupport.requireOk(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input("\u2E3A", FontRole.CjkPunctuation)))).clusters[0].advance);
        TracedAssertions.assertEqualsFloat(32.0,
            TextShaperCoverageTestSupport.requireOk(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input("——", FontRole.CjkPunctuation, "\u2E3A")))).clusters[0].advance);
        TracedAssertions.assertEqualsFloat(8.0, TextShaperCoverageTestSupport.requireOk(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input(" ")))).clusters[0].advance);
        TracedAssertions.assertEqualsFloat(24.0, TextShaperCoverageTestSupport.requireOk(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input("   ")))).clusters[0].advance);
        var empty = TextShaperCoverageTestSupport.requireOk(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input(""))));
        TracedAssertions.assertEqualsFloat(0.0, empty.clusters[0].advance);
        TracedAssertions.assertEqualsInt(1, empty.glyphRuns[0].glyphs.length);
        TracedAssertions.assertEqualsFloat(32.0, TextShaperCoverageTestSupport.requireOk(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input(" a")))).clusters[0].advance);
        TracedAssertions.assertEqualsFloat(32.0, TextShaperCoverageTestSupport.requireOk(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input("a ")))).clusters[0].advance);
    
        return Ok(true);
    }

    @:test(except = ["swift"]) public static function surrogatePairHandlingInCodePointCount():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextShaperCoverageTest").section("surrogatePairHandlingInCodePointCount");
        var shaper = new ExplainableStubTextShaper();
        var one = TextShaperCoverageTestSupport.requireOk(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input(TextShaperCoverageTestSupport.surrogateText([0xD83D, 0xDE00])))));
        TracedAssertions.assertEqualsInt(1, one.decisions[0].glyphCount);
        TracedAssertions.assertEqualsFloat(16.0, one.clusters[0].advance);
        var two = TextShaperCoverageTestSupport.requireOk(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input(TextShaperCoverageTestSupport.surrogateText([0xD83D, 0xDE00, 0xD840, 0xDC0B])))));
        TracedAssertions.assertEqualsInt(2, two.decisions[0].glyphCount);
        TracedAssertions.assertEqualsFloat(32.0, two.clusters[0].advance);
        var high = TextShaperCoverageTestSupport.requireOk(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input(TextShaperCoverageTestSupport.surrogateText([0xD83D])))));
        TracedAssertions.assertEqualsInt(1, high.decisions[0].glyphCount);
        TracedAssertions.assertEqualsFloat(16.0, high.clusters[0].advance);
        var invalid = TextShaperCoverageTestSupport.requireOk(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input(TextShaperCoverageTestSupport.surrogateText([0xD83D, 0x41])))));
        TracedAssertions.assertEqualsInt(2, invalid.decisions[0].glyphCount);
        TracedAssertions.assertEqualsFloat(32.0, invalid.clusters[0].advance);
        return Ok(true);
    }

    @:test public static function shapingScriptUsesFirstSpecificSourceScript():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextShaperCoverageTest").section("shapingScriptUsesFirstSpecificSourceScript");
        TracedAssertions.assertEqualsRendered("Cyrl", ResultTools.propagate(TextShaperCoverageTestSupport.input("50%Привет")).script);
        TracedAssertions.assertEqualsRendered("Deva", ResultTools.propagate(TextShaperCoverageTestSupport.input("नमस्ते")).script);
        TracedAssertions.assertEqualsRendered("Grek", ResultTools.propagate(TextShaperCoverageTestSupport.input("\u0301Ω")).script);
        TracedAssertions.assertEqualsRendered("Latn", ResultTools.propagate(TextShaperCoverageTestSupport.input("50%")).script);
        TracedAssertions.assertEqualsRendered("Hani", ResultTools.propagate(TextShaperCoverageTestSupport.input("Ａ", FontRole.CjkText)).script);
        TracedAssertions.assertTrue(ResultTools.propagate(TextShaperCoverageTestSupport.input("ع", FontRole.Unknown)).script == null);
    
        return Ok(true);
    }

    @:test public static function shapingInputWithFeaturesAndConstants():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextShaperCoverageTest").section("shapingInputWithFeaturesAndConstants");
        var inputValue = ResultTools.propagate(TextShaperCoverageTestSupport.input("Test", null, null, ["fwid=1", "vert=1"]));
        TracedAssertions.assertEqualsStringArray(["fwid=1", "vert=1"], inputValue.openTypeFeatures);
        TracedAssertions.assertEqualsString("Test", inputValue.displayText);
        var result = TextShaperCoverageTestSupport.requireOk(new ExplainableStubTextShaper().shape(inputValue));
        TracedAssertions.assertEqualsInt(4, result.decisions[0].glyphCount);
        TracedAssertions.assertEqualsInt(4, result.decisions[0].glyphsWithoutInkBounds);
        TracedAssertions.assertEqualsString("ExplainableStubTextShaper:nominal-em-advance", result.decisions[0].reason);
        TracedAssertions.assertEqualsString(Type.enumConstructor(ShapingSource.Stub), result.decisions[0].source);
        TracedAssertions.recordRenderedNotNull(
            "'" + ShapingIssue.UNVERIFIED_DISPLAY_SUBSTITUTION_COVERAGE_ISSUE + "'");
        TracedAssertions.recordRenderedNotNull(
            "'" + ShapingIssue.PLATFORM_MULTI_FACE_STRING_DRAW_ISSUE + "'");
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("TextShaperCoverageTest");
    }
}
