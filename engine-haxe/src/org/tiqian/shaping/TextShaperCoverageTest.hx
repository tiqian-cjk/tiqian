package org.tiqian.shaping;
import org.tiqian.shaping.TextShaper.ShapingErrors;
import org.tiqian.shaping.TextShaper.ShapingIssue;

import org.tiqian.font.FontRole;
import org.tiqian.shaping.TextShaper.ShapingSource;
import org.tiqian.shaping.TextShaper.ExplainableStubTextShaper;
import org.tiqian.shaping.TextShaper.UnimplementedTextShaper;
import org.tiqian.shaping.TextShaper.ShapingSource;
import org.tiqian.shaping.TextShaper.ExplainableStubTextShaper;
import org.tiqian.shaping.TextShaper.UnimplementedTextShaper;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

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
        Test.ok(hasStub);
        Test.ok(hasJvmAwt);
        Test.ok(hasAndroidPaint);
        Test.ok(hasSkia);
        Test.ok(hasHarfBuzz);
        Test.ok(hasCoreText);
        Test.equals(6, sources.length);
        var i = 0;
        while (i < sources.length) {
            var source = sources[i];
            var name = Type.enumConstructor(source);
            Test.equals(name, Type.enumConstructor(Type.createEnum(ShapingSource, name)));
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
        Test.ok(errorMessage.indexOf("platform-specific") >= 0);
    
        return Ok(true);
    }

    @:test public static function explainableStubNominalAdvanceBranches():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextShaperCoverageTest").section("explainableStubNominalAdvanceBranches");
        var shaper = new ExplainableStubTextShaper();
        var twoEmInput = ResultTools.propagate(TextShaperCoverageTestSupport.input("\u2E3A", FontRole.CjkPunctuation));
        var twoEm = ResultTools.propagateWith(shaper.shape(twoEmInput), TextShaperCoverageTestSupport.mapShapingError);
        Test.equals(32.0, twoEm.clusters[0].advance);
        var dashInput = ResultTools.propagate(TextShaperCoverageTestSupport.input("——", FontRole.CjkPunctuation, "\u2E3A"));
        var dash = ResultTools.propagateWith(shaper.shape(dashInput), TextShaperCoverageTestSupport.mapShapingError);
        Test.equals(32.0, dash.clusters[0].advance);
        var singleSpaceInput = ResultTools.propagate(TextShaperCoverageTestSupport.input(" "));
        var singleSpace = ResultTools.propagateWith(shaper.shape(singleSpaceInput), TextShaperCoverageTestSupport.mapShapingError);
        Test.equals(8.0, singleSpace.clusters[0].advance);
        var tripleSpaceInput = ResultTools.propagate(TextShaperCoverageTestSupport.input("   "));
        var tripleSpace = ResultTools.propagateWith(shaper.shape(tripleSpaceInput), TextShaperCoverageTestSupport.mapShapingError);
        Test.equals(24.0, tripleSpace.clusters[0].advance);
        var emptyInput = ResultTools.propagate(TextShaperCoverageTestSupport.input(""));
        var empty = ResultTools.propagateWith(shaper.shape(emptyInput), TextShaperCoverageTestSupport.mapShapingError);
        Test.equals(0.0, empty.clusters[0].advance);
        Test.equals(1, empty.glyphRuns[0].glyphs.length);
        var leadingSpaceInput = ResultTools.propagate(TextShaperCoverageTestSupport.input(" a"));
        var leadingSpace = ResultTools.propagateWith(shaper.shape(leadingSpaceInput), TextShaperCoverageTestSupport.mapShapingError);
        Test.equals(32.0, leadingSpace.clusters[0].advance);
        var trailingSpaceInput = ResultTools.propagate(TextShaperCoverageTestSupport.input("a "));
        var trailingSpace = ResultTools.propagateWith(shaper.shape(trailingSpaceInput), TextShaperCoverageTestSupport.mapShapingError);
        Test.equals(32.0, trailingSpace.clusters[0].advance);
    
        return Ok(true);
    }

    @:test(except = ["swift"]) public static function surrogatePairHandlingInCodePointCount():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextShaperCoverageTest").section("surrogatePairHandlingInCodePointCount");
        var shaper = new ExplainableStubTextShaper();
        var one = ResultTools.propagateWith(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input(TextShaperCoverageTestSupport.surrogateText([0xD83D, 0xDE00])))), TextShaperCoverageTestSupport.mapShapingError);
        Test.equals(1.0, one.decisions[0].glyphCount);
        Test.equals(16.0, one.clusters[0].advance);
        var two = ResultTools.propagateWith(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input(TextShaperCoverageTestSupport.surrogateText([0xD83D, 0xDE00, 0xD840, 0xDC0B])))), TextShaperCoverageTestSupport.mapShapingError);
        Test.equals(2.0, two.decisions[0].glyphCount);
        Test.equals(32.0, two.clusters[0].advance);
        var high = ResultTools.propagateWith(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input(TextShaperCoverageTestSupport.surrogateText([0xD83D])))), TextShaperCoverageTestSupport.mapShapingError);
        Test.equals(1.0, high.decisions[0].glyphCount);
        Test.equals(16.0, high.clusters[0].advance);
        var invalid = ResultTools.propagateWith(shaper.shape(ResultTools.propagate(TextShaperCoverageTestSupport.input(TextShaperCoverageTestSupport.surrogateText([0xD83D, 0x41])))), TextShaperCoverageTestSupport.mapShapingError);
        Test.equals(2.0, invalid.decisions[0].glyphCount);
        Test.equals(32.0, invalid.clusters[0].advance);
        return Ok(true);
    }

    @:test public static function shapingScriptUsesFirstSpecificSourceScript():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextShaperCoverageTest").section("shapingScriptUsesFirstSpecificSourceScript");
        Test.equals("Cyrl", ResultTools.propagate(TextShaperCoverageTestSupport.input("50%Привет")).script);
        Test.equals("Deva", ResultTools.propagate(TextShaperCoverageTestSupport.input("नमस्ते")).script);
        Test.equals("Grek", ResultTools.propagate(TextShaperCoverageTestSupport.input("\u0301Ω")).script);
        Test.equals("Latn", ResultTools.propagate(TextShaperCoverageTestSupport.input("50%")).script);
        Test.equals("Hani", ResultTools.propagate(TextShaperCoverageTestSupport.input("Ａ", FontRole.CjkText)).script);
        Test.ok(ResultTools.propagate(TextShaperCoverageTestSupport.input("ع", FontRole.Unknown)).script == null);
    
        return Ok(true);
    }

    @:test public static function shapingInputWithFeaturesAndConstants():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextShaperCoverageTest").section("shapingInputWithFeaturesAndConstants");
        var inputValue = ResultTools.propagate(TextShaperCoverageTestSupport.input("Test", null, null, ["fwid=1", "vert=1"]));
        Test.equals((["fwid=1", "vert=1"] : std.ReadOnlyArray<String>), inputValue.openTypeFeatures);
        Test.equals("Test", inputValue.displayText);
        var result = ResultTools.propagateWith(new ExplainableStubTextShaper().shape(inputValue), TextShaperCoverageTestSupport.mapShapingError);
        Test.equals(4, result.decisions[0].glyphCount);
        Test.equals(4, result.decisions[0].glyphsWithoutInkBounds);
        Test.equals("ExplainableStubTextShaper:nominal-em-advance", result.decisions[0].reason);
        Test.equals(Type.enumConstructor(ShapingSource.Stub), result.decisions[0].source);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("TextShaperCoverageTest");
    }
}
