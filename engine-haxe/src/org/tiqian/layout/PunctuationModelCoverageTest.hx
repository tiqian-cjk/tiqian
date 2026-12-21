package org.tiqian.layout;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;
import org.tiqian.test.trace.TestTraceRender;
import org.tiqian.clreq.GlueSide;
import org.tiqian.clreq.InteriorPunctuationStyle;
import org.tiqian.clreq.PunctuationGluePlacement;
import org.tiqian.clreq.PunctuationWidthPolicy;
import org.tiqian.clreq.PunctuationClass;
import org.tiqian.core.Rect;
import org.tiqian.core.TextRange;
import org.tiqian.layout.PunctuationModel.Glue;
import org.tiqian.layout.PunctuationModel.PunctuationAtom;
import org.tiqian.layout.PunctuationModel.PunctuationInkInput;
import org.tiqian.layout.PunctuationModel.PunctuationAtomBuilder;
import org.tiqian.layout.PunctuationModel.PunctuationSpacingCompressor;
import org.tiqian.layout.PunctuationModel.PunctuationSpacingCompressionResult;
import org.tiqian.layout.PunctuationModel.PunctuationSpacingAdjustment;
import org.tiqian.layout.PunctuationModel.AdjustmentOpportunity;
import org.tiqian.layout.PunctuationModel.PunctuationAnchor;
import org.tiqian.layout.PunctuationModel.GlueKind;
import org.tiqian.clreq.PunctuationGluePlacements;

import org.tiqian.core.TiqianError;
import std.Result;
using std.RecordCopy;

class PunctuationModelCoverageTest {
    @:test public static function glueRejectsInvertedBounds():Void {
        PunctuationModelCoverageSupport.start("glueRejectsInvertedBounds");
        TracedAssertions.assertFailsWith(null, function() return Glue.create(PunctuationTrailing, 2, 1, 3, 0, 0));
        TracedAssertions.assertFailsWith(null, function() return Glue.create(PunctuationTrailing, 0, 3, 1, 0, 0));
    }

    @:test public static function adjustmentOpportunityCarriesRangeAndGlue():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("adjustmentOpportunityCarriesRangeAndGlue");
        final o = new AdjustmentOpportunity(ResultTools.propagate(TextRange.create(1, 2)), ResultTools.propagate(PunctuationModelCoverageSupport.glue(4)));
        final actualPropagated1 = ResultTools.propagate(TextRange.create(1, 2));
        PunctuationModelCoverageSupport.eqr(Std.string(actualPropagated1), Std.string(o.range));
        PunctuationModelCoverageSupport.eqf(4, o.glue.natural);
    
        return Ok(true);
    }

    @:test public static function compressionResultSumsAdjustmentReductions():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("compressionResultSumsAdjustmentReductions");
        final r = new PunctuationSpacingCompressionResult([
            new PunctuationSpacingAdjustment(ResultTools.propagate(TextRange.create(0, 2)), ResultTools.propagate(TextRange.create(0, 1)), "。", "「", 16, 8, 8, "test-a"),
            new PunctuationSpacingAdjustment(ResultTools.propagate(TextRange.create(2, 4)), ResultTools.propagate(TextRange.create(2, 3)), "，", "「", 8, 4, 4, "test-b")
        ]);
        PunctuationModelCoverageSupport.eqf(12, r.totalReduction);
        PunctuationModelCoverageSupport.eqf(0, new PunctuationSpacingCompressionResult([]).totalReduction);
    
        return Ok(true);
    }

    @:test public static function adjacentPunctuationInnerGlueCollapsesByHalfEm():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("adjacentPunctuationInnerGlueCollapsesByHalfEm");
        final stop = ResultTools.propagate(PunctuationModelCoverageSupport.atom("。", 0)), opening = ResultTools.propagate(PunctuationModelCoverageSupport.atom("「", 1));
        final r = new PunctuationSpacingCompressor().compress([stop, opening], PunctuationModelCoverageSupport.em);
        TracedAssertions.assertEqualsInt(1, r.adjustments.length);
        final a = r.adjustments[0];
        PunctuationModelCoverageSupport.eqf(16, a.naturalInnerGlue);
        PunctuationModelCoverageSupport.eqf(8, a.adjustedInnerGlue);
        PunctuationModelCoverageSupport.eqf(8, a.reduction);
        PunctuationModelCoverageSupport.eqr(Std.string(stop.range), Std.string(a.reductionTargetRange));
        PunctuationModelCoverageSupport.eqs("。", a.leftChar);
        PunctuationModelCoverageSupport.eqs("「", a.rightChar);
        PunctuationModelCoverageSupport.eqs("collapse-adjacent-punctuation-inner-glue", a.reason);
        final actualPropagated2 = ResultTools.propagate(TextRange.create(0, 2));
        PunctuationModelCoverageSupport.eqr(Std.string(actualPropagated2), Std.string(a.range));
    
        return Ok(true);
    }

    @:test public static function adjacentPunctuationTargetsTheWiderSide():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("adjacentPunctuationTargetsTheWiderSide");
        final stop = ResultTools.propagate(PunctuationModelCoverageSupport.atom("。", 0)).copy(trailingGlueInitiallyConsumed = 8);
        final opening = ResultTools.propagate(PunctuationModelCoverageSupport.atom("「", 1));
        final r = new PunctuationSpacingCompressor().compress([stop, opening], PunctuationModelCoverageSupport.em);
        PunctuationModelCoverageSupport.eqr(Std.string(opening.range), Std.string(r.adjustments[0].reductionTargetRange));
    
        return Ok(true);
    }

    @:test public static function adjacentPunctuationSkipsNonAdjacentZeroGlueAndZeroEm():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("adjacentPunctuationSkipsNonAdjacentZeroGlueAndZeroEm");
        final stop = ResultTools.propagate(PunctuationModelCoverageSupport.atomOrFail("。", 0)), opening = ResultTools.propagate(PunctuationModelCoverageSupport.atomOrFail("「", 2));
        TracedAssertions.assertTrue(new PunctuationSpacingCompressor().compress([stop, opening], PunctuationModelCoverageSupport.em).adjustments.length == 0);
        final c = stop.copy(trailingGlueInitiallyConsumed = 8), ao = ResultTools.propagate(PunctuationModelCoverageSupport.atomOrFail("「", 1)).copy(leadingGlueInitiallyConsumed = 8);
        TracedAssertions.assertTrue(new PunctuationSpacingCompressor().compress([c, ao], PunctuationModelCoverageSupport.em).adjustments.length == 0);
        TracedAssertions.assertTrue(new PunctuationSpacingCompressor().compress([stop], PunctuationModelCoverageSupport.em).adjustments.length == 0);
        TracedAssertions.assertTrue(new PunctuationSpacingCompressor().compress([
            ResultTools.propagate(PunctuationModelCoverageSupport.atomOrFail("。", 0)),
            ResultTools.propagate(PunctuationModelCoverageSupport.atomOrFail("「", 1))
        ], 0).adjustments.length == 0);
    
        return Ok(true);
    }

    @:test public static function cjkClosingBeforeAsciiPointMarkCollapsesTrailingGlue():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("cjkClosingBeforeAsciiPointMarkCollapsesTrailingGlue");
        final c = ResultTools.propagate(PunctuationModelCoverageSupport.atomOrFail("」", 0));
        final a = new PunctuationSpacingCompressor().compressCjkClosingBeforeAsciiPointMark([c], "」, rest", PunctuationModelCoverageSupport.em).adjustments[0];
        final actualPropagated3 = ResultTools.propagate(TextRange.create(0, 2));
        PunctuationModelCoverageSupport.eqr(Std.string(actualPropagated3), Std.string(a.range));
        PunctuationModelCoverageSupport.eqr(Std.string(c.range), Std.string(a.reductionTargetRange));
        PunctuationModelCoverageSupport.eqf(8, a.naturalInnerGlue);
        PunctuationModelCoverageSupport.eqf(0, a.adjustedInnerGlue);
        PunctuationModelCoverageSupport.eqs("」", a.leftChar);
        PunctuationModelCoverageSupport.eqs(",", a.rightChar);
        PunctuationModelCoverageSupport.eqs("collapse-cjk-closing-before-ascii-point-mark", a.reason);
    
        return Ok(true);
    }

    @:test public static function cjkClosingCompressionRejectsNonMatchingNeighbours():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("cjkClosingCompressionRejectsNonMatchingNeighbours");
        final x = new PunctuationSpacingCompressor(), o = ResultTools.propagate(PunctuationModelCoverageSupport.atomOrFail("「", 0)), c = ResultTools.propagate(PunctuationModelCoverageSupport.atomOrFail("」", 0));
        TracedAssertions.assertTrue(x.compressCjkClosingBeforeAsciiPointMark([o], "「, x", PunctuationModelCoverageSupport.em).adjustments.length == 0);
        TracedAssertions.assertTrue(x.compressCjkClosingBeforeAsciiPointMark([c], "」", PunctuationModelCoverageSupport.em).adjustments.length == 0);
        TracedAssertions.assertTrue(x.compressCjkClosingBeforeAsciiPointMark([c], "」中", PunctuationModelCoverageSupport.em).adjustments.length == 0);
        TracedAssertions.assertTrue(x.compressCjkClosingBeforeAsciiPointMark([c.copy(trailingGlueInitiallyConsumed = 8)], "」,x",
            PunctuationModelCoverageSupport.em)
            .adjustments.length == 0);
        TracedAssertions.assertTrue(x.compressCjkClosingBeforeAsciiPointMark([c], "」,x", 0).adjustments.length == 0);
    
        return Ok(true);
    }

    @:test public static function indexedBuildRejectsOutOfRangeIndex():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("indexedBuildRejectsOutOfRangeIndex");
        PunctuationModelCoverageSupport.nul(PunctuationModelCoverageSupport.builder.buildAtIndex("，", 5, PunctuationModelCoverageSupport.em));
        final a = PunctuationModelCoverageSupport.builder.buildAtIndex("，", 0, PunctuationModelCoverageSupport.em);
        PunctuationModelCoverageSupport.nn(a);
        final actualPropagated4 = ResultTools.propagate(TextRange.create(0, 1));
        PunctuationModelCoverageSupport.eqr(Std.string(actualPropagated4), Std.string(a.range));
        PunctuationModelCoverageSupport.eqs("，", a.char);
    
        return Ok(true);
    }

    @:test public static function nonPunctuationCharactersProduceNoAtom():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("nonPunctuationCharactersProduceNoAtom");
        PunctuationModelCoverageSupport.nul(ResultTools.propagate(PunctuationModelCoverageSupport.atom("中")));
        PunctuationModelCoverageSupport.nul(ResultTools.propagate(PunctuationModelCoverageSupport.atom("a")));
    
        return Ok(true);
    }

    @:test public static function policyFallbackSplitsGlueByClassSide():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("policyFallbackSplitsGlueByClassSide");
        final s = ResultTools.propagate(PunctuationModelCoverageSupport.atom("，"));
        PunctuationModelCoverageSupport.eqf(0, s.leadingGlue.natural);
        PunctuationModelCoverageSupport.eqf(8, s.trailingGlue.natural);
        PunctuationModelCoverageSupport.eqr(Std.string(PunctuationAnchor.Leading), Std.string(s.anchor));
        PunctuationModelCoverageSupport.eqf(8, s.bodyWidth);
        PunctuationModelCoverageSupport.eqs("ProfileGlueFallbackWithoutFontGeometry", s.geometrySource);
        PunctuationModelCoverageSupport.nul(s.haltAdvance);
        PunctuationModelCoverageSupport.nul(s.inkContainmentBodyFloor);
        TracedAssertions.assertFalse(s.inkContainmentApplied);
        PunctuationModelCoverageSupport.nul(s.inkBoundsFallback);
        PunctuationModelCoverageSupport.nul(s.haltValidation);
        final o = ResultTools.propagate(PunctuationModelCoverageSupport.atom("「"));
        PunctuationModelCoverageSupport.eqf(8, o.leadingGlue.natural);
        PunctuationModelCoverageSupport.eqf(0, o.trailingGlue.natural);
        PunctuationModelCoverageSupport.eqr(Std.string(PunctuationAnchor.Trailing), Std.string(o.anchor));
        final t = PunctuationModelCoverageSupport.builder.build("，", ResultTools.propagate(TextRange.create(0, 1)), PunctuationModelCoverageSupport.em, null,
            PunctuationGluePlacement.Traditional);
        PunctuationModelCoverageSupport.eqf(4, t.leadingGlue.natural);
        PunctuationModelCoverageSupport.eqf(4, t.trailingGlue.natural);
        PunctuationModelCoverageSupport.eqr(Std.string(PunctuationAnchor.Center), Std.string(t.anchor));
    
        return Ok(true);
    }

    @:test public static function underwidthGlyphsExpandIntoFullWidthCellByClassSide():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("underwidthGlyphsExpandIntoFullWidthCellByClassSide");
        final o = ResultTools.propagate(PunctuationModelCoverageSupport.atom("「", 0, new PunctuationInkInput(8)));
        PunctuationModelCoverageSupport.eqf(8, o.glyphInlineShift);
        PunctuationModelCoverageSupport.eqs("UnderwidthPunctuationFullWidthBoxPlacement", o.glyphPlacementReason);
        PunctuationModelCoverageSupport.eqf(8, o.advanceExpansion);
        PunctuationModelCoverageSupport.eqf(16, o.advance);
        final m = ResultTools.propagate(PunctuationModelCoverageSupport.atom("·", 0, new PunctuationInkInput(8)));
        PunctuationModelCoverageSupport.eqf(4, m.glyphInlineShift);
        PunctuationModelCoverageSupport.eqf(8, m.advanceExpansion);
        final c = ResultTools.propagate(PunctuationModelCoverageSupport.atom("」", 0, new PunctuationInkInput(8)));
        PunctuationModelCoverageSupport.eqf(0, c.glyphInlineShift);
        PunctuationModelCoverageSupport.nul(c.glyphPlacementReason);
        PunctuationModelCoverageSupport.eqf(8, c.advanceExpansion);
        final e = ResultTools.propagate(PunctuationModelCoverageSupport.atom("「", 0, new PunctuationInkInput(16)));
        PunctuationModelCoverageSupport.eqf(0, e.glyphInlineShift);
        PunctuationModelCoverageSupport.nul(e.glyphPlacementReason);
        PunctuationModelCoverageSupport.eqf(0, e.advanceExpansion);
    
        return Ok(true);
    }

    @:test public static function haltFittedCompressionUsesFontMeasurements():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("haltFittedCompressionUsesFontMeasurements");
        final a = ResultTools.propagate(PunctuationModelCoverageSupport.atomOrFail("·", 0, new PunctuationInkInput(16, new Rect(2, 4, 10, 12), 8, -2)));
        PunctuationModelCoverageSupport.eqs("FontHaltFittedBodyCompression", a.geometrySource);
        PunctuationModelCoverageSupport.eqf(2, a.leadingGlue.natural);
        PunctuationModelCoverageSupport.eqf(6, a.trailingGlue.natural);
        PunctuationModelCoverageSupport.eqf(8, a.bodyWidth);
        PunctuationModelCoverageSupport.eqr(Std.string(PunctuationAnchor.Center), Std.string(a.anchor));
        PunctuationModelCoverageSupport.eqf(8, a.haltAdvance);
        PunctuationModelCoverageSupport.nul(a.haltValidation);
        TracedAssertions.assertFalse(a.inkContainmentApplied);
        TracedAssertions.assertNotNullRendered(a.inkContainmentBodyFloor != null, PunctuationModelCoverageSupport.renderNullableBodyFloor(a.inkContainmentBodyFloor));
    
        return Ok(true);
    }

    @:test public static function haltTrimIsLimitedByInkBoundsAndRecordsWhy():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("haltTrimIsLimitedByInkBoundsAndRecordsWhy");
        final a = ResultTools.propagate(PunctuationModelCoverageSupport.atom("·", 0, new PunctuationInkInput(16, new Rect(2, 4, 14, 12), 8, -2)));
        PunctuationModelCoverageSupport.eqf(2, a.leadingGlue.natural);
        PunctuationModelCoverageSupport.eqf(2, a.trailingGlue.natural);
        TracedAssertions.assertTrue(a.inkContainmentApplied);
        PunctuationModelCoverageSupport.eqs("halt-trim-limited-by-default-ink-bounds", a.haltValidation);
    
        return Ok(true);
    }

    @:test public static function haltAdvanceWithoutPlacementFallsBackToFittedInkOrProfile():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("haltAdvanceWithoutPlacementFallsBackToFittedInkOrProfile");
        final i = ResultTools.propagate(PunctuationModelCoverageSupport.atom("·", 0, new PunctuationInkInput(16, new Rect(8, 4, 16, 12), 8)));
        PunctuationModelCoverageSupport.eqs("FontHaltAdvanceWithInkBoundsFittedPlacement", i.geometrySource);
        final p = ResultTools.propagate(PunctuationModelCoverageSupport.atom("，", 0, new PunctuationInkInput(16, null, 8)));
        PunctuationModelCoverageSupport.eqs("FontHaltAdvanceWithProfileFallback", p.geometrySource);
        PunctuationModelCoverageSupport.eqf(0, p.leadingGlue.natural);
        PunctuationModelCoverageSupport.eqf(8, p.trailingGlue.natural);
    
        return Ok(true);
    }

    @:test public static function haltFromProportionalGlyphIsRejected():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("haltFromProportionalGlyphIsRejected");
        final a = ResultTools.propagate(PunctuationModelCoverageSupport.atom("「", 0, new PunctuationInkInput(8, null, 4, -2)));
        PunctuationModelCoverageSupport.nul(a.haltAdvance);
        PunctuationModelCoverageSupport.eqf(8, a.glyphInlineShift);
        PunctuationModelCoverageSupport.eqs("UnderwidthPunctuationFullWidthBoxPlacement", a.glyphPlacementReason);
    
        return Ok(true);
    }

    @:test public static function inkBoundsFittedFramePicksTheNarrowestContainingAnchor():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("inkBoundsFittedFramePicksTheNarrowestContainingAnchor");
        final r = ResultTools.propagate(PunctuationModelCoverageSupport.atom("」", 0, new PunctuationInkInput(16, new Rect(8, 4, 16, 12))));
        PunctuationModelCoverageSupport.eqr(Std.string(PunctuationAnchor.Trailing), Std.string(r.anchor));
        PunctuationModelCoverageSupport.eqf(8, r.leadingGlue.natural);
        PunctuationModelCoverageSupport.eqf(0, r.trailingGlue.natural);
        PunctuationModelCoverageSupport.eqs("InkBoundsFittedBodyCompression", r.geometrySource);
        TracedAssertions.assertFalse(r.inkContainmentApplied);
        final l = ResultTools.propagate(PunctuationModelCoverageSupport.atom("「", 0, new PunctuationInkInput(16, new Rect(0, 4, 8, 12))));
        PunctuationModelCoverageSupport.eqr(Std.string(PunctuationAnchor.Leading), Std.string(l.anchor));
        PunctuationModelCoverageSupport.eqf(0, l.leadingGlue.natural);
        PunctuationModelCoverageSupport.eqf(8, l.trailingGlue.natural);
        final w = ResultTools.propagate(PunctuationModelCoverageSupport.atom("」", 0, new PunctuationInkInput(16, new Rect(1, 4, 15, 12))));
        TracedAssertions.assertTrue(w.inkContainmentApplied);
        PunctuationModelCoverageSupport.eqf(14, w.inkContainmentBodyFloor);
    
        return Ok(true);
    }

    @:test public static function forcedHalfWidthConnectorsConsumeGlueUpFront():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("forcedHalfWidthConnectorsConsumeGlueUpFront");
        final h = ResultTools.propagate(PunctuationModelCoverageSupport.atom("-"));
        PunctuationModelCoverageSupport.eqf(8, h.advance);
        PunctuationModelCoverageSupport.eqf(8, h.bodyWidth);
        TracedAssertions.assertTrue(StringTools.endsWith(h.geometrySource, "FixedHalfWidth"));
        PunctuationModelCoverageSupport.eqf(0, h.leadingGlueInitiallyConsumed);
        PunctuationModelCoverageSupport.eqf(0, h.trailingGlueInitiallyConsumed);
        final d = PunctuationModelCoverageSupport.builder.build("·", ResultTools.propagate(TextRange.create(0, 1)), PunctuationModelCoverageSupport.em, null, null,
            new PunctuationWidthPolicy(null, true));
        TracedAssertions.assertTrue(StringTools.endsWith(d.geometrySource, "FixedHalfWidth"));
        PunctuationModelCoverageSupport.eqf(4, d.leadingGlueInitiallyConsumed);
        PunctuationModelCoverageSupport.eqf(4, d.trailingGlueInitiallyConsumed);
        final k = PunctuationModelCoverageSupport.builder.build("，", ResultTools.propagate(TextRange.create(0, 1)), PunctuationModelCoverageSupport.em, null, null,
            new PunctuationWidthPolicy(Kaiming));
        TracedAssertions.assertTrue(StringTools.endsWith(k.geometrySource, "FixedHalfWidth"));
        PunctuationModelCoverageSupport.eqf(8, k.trailingGlueInitiallyConsumed);
        final ks = PunctuationModelCoverageSupport.builder.build("。", ResultTools.propagate(TextRange.create(0, 1)), PunctuationModelCoverageSupport.em, null, null,
            new PunctuationWidthPolicy(Kaiming));
        TracedAssertions.assertFalse(StringTools.endsWith(ks.geometrySource, "FixedHalfWidth"));
    
        return Ok(true);
    }

    @:test public static function inkInputRecordsWhyBoundsAreMissing():Result<Bool, TiqianError> {
        PunctuationModelCoverageSupport.start("inkInputRecordsWhyBoundsAreMissing");
        final a = ResultTools.propagate(PunctuationModelCoverageSupport.atom("，", 0, new PunctuationInkInput(16, null, null, null, "shaper-no-ink-bounds")));
        PunctuationModelCoverageSupport.eqs("shaper-no-ink-bounds", a.inkBoundsFallback);
        PunctuationModelCoverageSupport.nul(a.inkBounds);
        final b = ResultTools.propagate(PunctuationModelCoverageSupport.atom("，", 0, new PunctuationInkInput(0, null, null, null, "glyph-cluster-mapping-ambiguous")));
        PunctuationModelCoverageSupport.eqs("glyph-cluster-mapping-ambiguous", b.inkBoundsFallback);
        PunctuationModelCoverageSupport.eqf(16, b.advance);
    
        return Ok(true);
    }

    @:test public static function glueSideForMainlandSimplifiedMapsClassesToSides():Void {
        PunctuationModelCoverageSupport.start("glueSideForMainlandSimplifiedMapsClassesToSides");
        PunctuationModelCoverageSupport.eqr(Std.string(LeadingOnly), Std.string(PunctuationGluePlacements.glueSideFor(MainlandSimplified, Opening)));
        PunctuationModelCoverageSupport.eqr(Std.string(TrailingOnly), Std.string(PunctuationGluePlacements.glueSideFor(MainlandSimplified, Closing)));
        PunctuationModelCoverageSupport.eqr(Std.string(TrailingOnly), Std.string(PunctuationGluePlacements.glueSideFor(MainlandSimplified, PauseOrStop)));
        PunctuationModelCoverageSupport.eqr(Std.string(BothSides), Std.string(PunctuationGluePlacements.glueSideFor(MainlandSimplified, MiddleDot)));
        PunctuationModelCoverageSupport.eqr(Std.string(BothSides), Std.string(PunctuationGluePlacements.glueSideFor(Traditional, Opening)));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("PunctuationModelCoverageTest");
    }
}

/** Shared fixtures and traced-assertion helpers for PunctuationModelCoverageTest; the Kotlin test-class lowering admits test functions only. */
class PunctuationModelCoverageSupport {
    public static final em:Float = 16.0;
    public static final builder = new PunctuationAtomBuilder();

    public static function start(n:String):Void
        new TestTraceRecorder("PunctuationModelCoverageTest").section(n);

    public static function glue(n:Float):Result<Glue, TiqianError>
        return Ok(ResultTools.propagate(Glue.create(PunctuationTrailing, 0, n, n, 0, 0)));

    public static function atom(c:String, ?s:Int, ?ink:PunctuationInkInput):Result<Null<PunctuationAtom>, TiqianError> {
        final i = s == null ? 0 : s;
        return Ok(builder.build(c, ResultTools.propagate(TextRange.create(i, i + 1)), em, ink));
    }

    /**
     * Non-null accessor for cases that require the built atom. The declared
     * non-null return keeps the generated Kotlin free of the safe-call
     * extraction a nullable return forces, so a field read or a null
     * comparison does not become an unconditional extraction. Cases asserting
     * the absent atom keep `atom`.
     */
    public static function atomOrFail(c:String, ?s:Int, ?ink:PunctuationInkInput):Result<PunctuationAtom, TiqianError> {
        final a = ResultTools.propagate(atom(c, s, ink));
        rejectMissingAtom(a);
        return Ok(a);
    }

    /**
     * Records the traced non-null assertion only when the atom is absent, so a
     * passing case adds no event and the recorded trace keeps matching the
     * legacy Kotlin test golden, which asserts no non-null atom there.
     */
    public static function rejectMissingAtom(v:Null<PunctuationAtom>):Void {
        if (v == null)
            TracedAssertions.assertNotNullRendered(false, "-");
    }

    public static function nul<T>(v:Null<T>):Void
        TracedAssertions.assertNullRendered(v == null, "-");

    public static function nn(v:Null<PunctuationAtom>):Void
        TracedAssertions.assertNotNullRendered(v != null, v == null ? "-" : PunctuationModelCoverageSupport.renderPunctuationAtom(v));

    public static function renderNullableBodyFloor(v:Null<Float>):String
        return v == null ? "null" : renderBodyFloorText(v);

    public static function renderBodyFloorText(v:Float):String
        return TestTraceRender.cap(Std.string(v));

    public static function renderPunctuationAtom(v:PunctuationAtom):String
        return TestTraceRender.cap(Std.string(v));

    public static function eqf(e:Float, a:Float):Void
        TracedAssertions.assertEqualsFloat(e, a);

    public static function eqs(e:String, a:String):Void
        TracedAssertions.assertEqualsString(e, a);

    public static function eqr(e:String, a:String):Void
        TracedAssertions.assertEqualsRendered(e, a);
}
