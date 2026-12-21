package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.test.trace.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.layout.ProgressiveBreakDecisions;

import org.tiqian.core.InlineObjectBoundaryAdjustment;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
class ParagraphLayoutEngineValidationCoverageTest {
    @:test public static function emphasisDotGapEmMustBeFiniteAndNonNegative():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphLayoutEngineValidationCoverageTest");
        t.section("emphasisDotGapEmMustBeFiniteAndNonNegative");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(new ParagraphStyle(null, null, null, null,
            null, null, null, null, null, Math.NaN))),
            "emphasisDotGapEm");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(new ParagraphStyle(null, null, null, null,
            null, null, null, null, null, -.1))),
            "emphasisDotGapEm");
    
        return Ok(true);
    }

    @:test public static function inlineObjectMinimumClearanceEmMustBeFiniteAndNonNegative():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphLayoutEngineValidationCoverageTest");
        t.section("inlineObjectMinimumClearanceEmMustBeFiniteAndNonNegative");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(new ParagraphStyle(null, null, null, null,
            null, null, null, null, Math.NaN))),
            "inlineObjectMinimumClearanceEm");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(new ParagraphStyle(null, null, null, null,
            null, null, null, null, -1))),
            "inlineObjectMinimumClearanceEm");
    
        return Ok(true);
    }

    @:test(except = ["swift", "rust"]) public static function sourceTextMustNotContainUnpairedSurrogates():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphLayoutEngineValidationCoverageTest");
        t.section("sourceTextMustNotContainUnpairedSurrogates");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, null,
            new TiqianTextContent(ParagraphLayoutEngineValidationCoverageSupport.code(0x4e2d) + ParagraphLayoutEngineValidationCoverageSupport.code(0xd800)))),
            "unpaired high surrogate");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, null,
            new TiqianTextContent(ParagraphLayoutEngineValidationCoverageSupport.code(0x4e2d) + ParagraphLayoutEngineValidationCoverageSupport.code(0xdc00)))),
            "unpaired low surrogate");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, null,
            new TiqianTextContent(ParagraphLayoutEngineValidationCoverageSupport.code(0xd800)
                + ParagraphLayoutEngineValidationCoverageSupport.code(0xd800)
                + ParagraphLayoutEngineValidationCoverageSupport.code(0xdc00)))),
            "unpaired high surrogate");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, null,
            new TiqianTextContent(ParagraphLayoutEngineValidationCoverageSupport.code(0xd800) + ParagraphLayoutEngineValidationCoverageSupport.code(0xf900)))),
            "unpaired high surrogate");
        return Ok(true);
    }

    @:test public static function inlineBoxSpanMustBeANonEmptyInBoundsRange():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphLayoutEngineValidationCoverageTest");
        t.section("inlineBoxSpanMustBeANonEmptyInBoundsRange");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null,
            [new InlineBoxSpan(ResultTools.propagate(TextRange.create(0, 0)))], null)), "non-empty source range");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null,
            [new InlineBoxSpan(ResultTools.propagate(TextRange.create(1, 9)))], null)), "non-empty source range");
    
        return Ok(true);
    }

    @:test public static function inlineBoxSpanMustHaveFiniteInlineEdges():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphLayoutEngineValidationCoverageTest");
        t.section("inlineBoxSpanMustHaveFiniteInlineEdges");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null,
            [new InlineBoxSpan(ResultTools.propagate(TextRange.create(0, 1)), Math.NaN)], null)), "finite inline edges");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null,
            [new InlineBoxSpan(ResultTools.propagate(TextRange.create(0, 1)), Math.POSITIVE_INFINITY)], null)),
            "finite inline edges");
    
        return Ok(true);
    }

    @:test public static function lineBreakSpansMustBeNonEmptyInBoundsRanges():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphLayoutEngineValidationCoverageTest");
        t.section("lineBreakSpansMustBeNonEmptyInBoundsRanges");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, null,
            new TiqianTextContent("甲乙", null, [new LineBreakSpan(ResultTools.propagate(TextRange.create(0, 0)), LineBreakPolicy.ProgressiveTechnical)]))),
            "LineBreakSpan");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, null,
            new TiqianTextContent("甲乙", null, [new LineBreakSpan(ResultTools.propagate(TextRange.create(2, 3)), LineBreakPolicy.ProgressiveTechnical)]))),
            "LineBreakSpan");
    
        return Ok(true);
    }

    @:test public static function autoSpaceSuppressedRangesMustBeNonEmptyInBounds():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphLayoutEngineValidationCoverageTest");
        t.section("autoSpaceSuppressedRangesMustBeNonEmptyInBounds");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, null,
            new TiqianTextContent("甲乙", null, null, [ResultTools.propagate(TextRange.create(1, 1))]))),
            "Auto-space suppressed range");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, null,
            new TiqianTextContent("甲乙", null, null, [ResultTools.propagate(TextRange.create(0, 8))]))),
            "Auto-space suppressed range");
    
        return Ok(true);
    }

    @:test public static function inlineObjectRangesMustBeUnique():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphLayoutEngineValidationCoverageTest");
        t.section("inlineObjectRangesMustBeUnique");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, [
            ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(ResultTools.propagate(TextRange.create(0, 1)))),
            ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(ResultTools.propagate(TextRange.create(0, 1))))
        ])), "unique");
    
        return Ok(true);
    }

    @:test public static function inlineObjectRangesMustNotOverlap():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphLayoutEngineValidationCoverageTest");
        t.section("inlineObjectRangesMustNotOverlap");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, [
            ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(ResultTools.propagate(TextRange.create(0, 2)))),
            ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(ResultTools.propagate(TextRange.create(1, 2))))
        ])), "overlap");
    
        return Ok(true);
    }

    @:test public static function inlineObjectMustCoverANonEmptyInBoundsRange():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphLayoutEngineValidationCoverageTest");
        t.section("inlineObjectMustCoverANonEmptyInBoundsRange");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null,
            [ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(ResultTools.propagate(TextRange.create(1, 1))))])),
            "non-empty source range");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null,
            [ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(ResultTools.propagate(TextRange.create(0, 9))))])),
            "non-empty source range");
    
        return Ok(true);
    }

    @:test public static function inlineObjectMustHaveFinitePositiveGeometry():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphLayoutEngineValidationCoverageTest");
        t.section("inlineObjectMustHaveFinitePositiveGeometry");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null,
            [ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(null, 0))])),
            "finite positive geometry");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null,
            [ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(null, Math.NaN))])),
            "finite positive geometry");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null,
            [ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(null, null, -1))])),
            "finite positive geometry");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null,
            [ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(null, null, Math.NaN))])),
            "finite positive geometry");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null,
            [ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(null, null, null, Math.NaN))])),
            "finite positive geometry");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null,
            [ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(null, null, null, -1))])),
            "finite positive geometry");
    
        return Ok(true);
    }

    @:test public static function inlineObjectLeadingBoundaryMustBeFixed():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphLayoutEngineValidationCoverageTest");
        t.section("inlineObjectLeadingBoundaryMustBeFixed");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, [
            ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(null, null, null, null, ResultTools.propagate(InlineObjectBoundaryAdjustment.create(null, null, .5))))
        ])), "cannot shrink its leading boundary");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, [
            ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(null, null, null, null, ResultTools.propagate(InlineObjectBoundaryAdjustment.create(null, null, null, .5))))
        ])), "cannot discard advance at its leading boundary");
    
        return Ok(true);
    }

    @:test public static function inlineObjectTrailingBoundaryMustNotExceedAdvance():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ParagraphLayoutEngineValidationCoverageTest");
        t.section("inlineObjectTrailingBoundaryMustNotExceedAdvance");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, [
            ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(null, null, null, null, null, ResultTools.propagate(InlineObjectBoundaryAdjustment.create(null, null, 10.5))))
        ])), "trailing shrink capacity");
        ParagraphLayoutEngineValidationCoverageSupport.reject(ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.input(null, null, [
            ResultTools.propagate(ParagraphLayoutEngineValidationCoverageSupport.obj(null, null, null, null, null, ResultTools.propagate(InlineObjectBoundaryAdjustment.create(null, null, null, 10.5))))
        ])), "trailing line-end discard");
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ParagraphLayoutEngineValidationCoverageTest");
    }
}
