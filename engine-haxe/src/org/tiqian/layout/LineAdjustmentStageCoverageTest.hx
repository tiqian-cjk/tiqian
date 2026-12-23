package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.test.TestHelpers;
import org.tiqian.test.trace.*;
import org.tiqian.layout.LineAdjustmentStageCoverageTestSupport.ZeroSpaceShaper;

import org.tiqian.core.InlineObjectBoundaryAdjustment;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
import std.Test;
class LineAdjustmentStageCoverageTest {
    @:test public static function attachedFootnoteTrailingGlueTrimsWhenTheLineEndsAtTheRun():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("attachedFootnoteTrailingGlueTrimsWhenTheLineEndsAtTheRun");
        final text = "\u6B63\u6587\uFF1A\u201C\u5185\u5BB9\u3002\u201D[1]\u540E\u6587";
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout(text, 164.0, [
            new TextSpan(ResultTools.propagate(TextRange.create(8, 11)), new TextStyle(null, null, null, null, null, null, InlineAttachment.Previous))
        ]));
        Test.equals((new IntRange(0, 8)).start, (r.lines[0].clusterRange).start, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        Test.equals((new IntRange(0, 8)).end, (r.lines[0].clusterRange).end, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        final trim = LineAdjustmentStageCoverageTestSupport.trimByReason(r, "AttachedInlineVirtualBoundaryLineEndTrim");
        Test.equals(ResultTools.propagate(TextRange.create(8, 11)).toString(), trim.clusterRange.toString());
        Test.equals(8.0, trim.trimAmount);
        Test.equals("trailing", trim.side);
    
        return Ok(true);
    }

    @:test public static function attachedObjectMarkHangsInsteadOfLeavingTheSeparatorAtAnEdge():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("attachedObjectMarkHangsInsteadOfLeavingTheSeparatorAtAnEdge");
        final text = "\u4E2D" + InlineObjectSpan.INLINE_OBJECT_REPLACEMENT_CHAR + " \uFF0C\u4E2D";
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout(text, 48.0, null, [new InlineObjectSpan(ResultTools.propagate(TextRange.create(1, 2)), 100.0, 12.0, 12.0)]));
        var hung = r.lines[0];
        for (i in 0...r.lines.length)
            if (r.lines[i].hangingPunctuationAdvance > 0.0) {
                hung = r.lines[i];
                break;
            }
        Test.equals((new IntRange(1, 3)).start, hung.clusterRange.start, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        Test.equals((new IntRange(1, 3)).end, hung.clusterRange.end, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        var noneCollapse = true;
        for (i in 0...r.debug.lineEdgeTrimDecisions.length)
            if (r.debug.lineEdgeTrimDecisions[i].reason == "LineEdgeWordSpaceCollapse") {
                noneCollapse = false;
                break;
            }
        Test.ok(noneCollapse, LineAdjustmentStageCoverageTestSupport.renderTrims(r.debug.lineEdgeTrimDecisions));
    
        return Ok(true);
    }

    @:test public static function baselineShiftSpanRaisesTheFinalClusterShift():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("baselineShiftSpanRaisesTheFinalClusterShift");
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("\u4E2D\u6587\u6B63\u6587", 200.0, [
            new TextSpan(ResultTools.propagate(TextRange.create(0, 2)), new TextStyle(null, null, null, null, null, 4.0))
        ]));
        Test.equals(4.0, r.clusters[0].baselineShift);
        Test.equals(4.0, r.clusters[1].baselineShift);
        Test.equals(0.0, r.clusters[2].baselineShift);
    
        return Ok(true);
    }

    @:test public static function blankMiddleLineSkipsEveryEdgePass():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("blankMiddleLineSkipsEveryEdgePass");
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("\u4E2D\u6587\n\n\u4E2D\u6587", 80.0));
        Test.equals(3.0, r.lines.length, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        Test.equals((new IntRange(3, 3)).start, (r.lines[1].clusterRange).start, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        Test.equals((new IntRange(3, 3)).end, (r.lines[1].clusterRange).end, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        Test.equals(0.0, r.lines[1].naturalWidth);
        var noneJust = true;
        for (i in 0...r.debug.justificationDecisions.length) {
            final d = r.debug.justificationDecisions[i];
            if (d.lineRange.start == r.lines[1].range.start && d.lineRange.end == r.lines[1].range.end) {
                noneJust = false;
                break;
            }
        }
        Test.ok(noneJust, LineAdjustmentStageCoverageTestSupport.renderJustifications(r.debug.justificationDecisions));
    
        return Ok(true);
    }

    @:test public static function dashRunWithoutInkBoundsKeepsSyntheticGlyphs():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("dashRunWithoutInkBoundsKeepsSyntheticGlyphs");
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("\u4E2D\u2014\u2014\u4E2D", 200.0));
        Test.equals(1, r.lines.length, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        Test.equals(1, r.glyphRuns.length);
        Test.equals(3, r.glyphRuns[0].glyphs.length);
        var allNull = true;
        for (i in 0...r.glyphRuns[0].glyphs.length)
            if (r.glyphRuns[0].glyphs[i].bounds != null) {
                allNull = false;
                break;
            }
        Test.ok(allNull, LineAdjustmentStageCoverageTestSupport.renderGlyphs(r.glyphRuns[0].glyphs));
        Test.equals(64.0, r.glyphRuns[0].advance);
    
        return Ok(true);
    }

    @:test public static function emergencySelectedBreakOpensThePreferredTrackingSpan():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("emergencySelectedBreakOpensThePreferredTrackingSpan");
        final text = "deadbeefcafebabefeedfaceabcdefabcdef";
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout(text, 101.0, null, null, [
            new LineBreakSpan(ResultTools.propagate(TextRange.create(0, LineAdjustmentStageCoverageTestSupport.textLength(text))), LineBreakPolicy.ProgressiveTechnical)
        ]));
        Test.ok(r.lines.length > 1, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        final tracking = LineAdjustmentStageCoverageTestSupport.allocationDeltas(r, "EmergencyGraphemeTracking");
        Test.ok(tracking.length > 0, LineAdjustmentStageCoverageTestSupport.renderJustifications(r.debug.justificationDecisions));
    
        return Ok(true);
    }

    @:test public static function emptyTextYieldsZeroHeightWithoutLines():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("emptyTextYieldsZeroHeightWithoutLines");
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("", 100.0));
        Test.ok(r.lines.length == 0, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        Test.equals(0.0, r.size.height);
        Test.equals(0.0, r.size.width);
    
        return Ok(true);
    }

    @:test public static function formulaLineEndDiscardsTheTrailingBoundaryAdvance():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("formulaLineEndDiscardsTheTrailingBoundaryAdvance");
        final text = "\u7532" + InlineObjectSpan.INLINE_OBJECT_REPLACEMENT_CHAR + "\u4E59\u4E19\u4E01\u620A";
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout(text, 48.0, null, [
            new InlineObjectSpan(ResultTools.propagate(TextRange.create(1, 2)), 24.0, 12.0, 12.0, null, ResultTools.propagate(InlineObjectBoundaryAdjustment.create(null, null, null, 6.0)))
        ]));
        Test.equals((new IntRange(0, 1)).start, (r.lines[0].clusterRange).start, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        Test.equals((new IntRange(0, 1)).end, (r.lines[0].clusterRange).end, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        final discard = LineAdjustmentStageCoverageTestSupport.trimByReason(r, "InlineObjectLineEndDiscardableGlue");
        Test.equals(6.0, discard.trimAmount);
        Test.equals(0.0, discard.consumedBefore);
        Test.equals("trailing", discard.side);
    
        return Ok(true);
    }

    @:test public static function formulaObjectWithoutBoundaryDiscardsNothingAtLineEnd():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("formulaObjectWithoutBoundaryDiscardsNothingAtLineEnd");
        final text = "\u7532" + InlineObjectSpan.INLINE_OBJECT_REPLACEMENT_CHAR + "\u4E59\u4E19\u4E01\u620A";
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout(text, 48.0, null, [new InlineObjectSpan(ResultTools.propagate(TextRange.create(1, 2)), 24.0, 12.0, 12.0)]));
        Test.equals((new IntRange(0, 1)).start, (r.lines[0].clusterRange).start, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        Test.equals((new IntRange(0, 1)).end, (r.lines[0].clusterRange).end, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        var noneDiscard = true;
        for (i in 0...r.debug.lineEdgeTrimDecisions.length)
            if (r.debug.lineEdgeTrimDecisions[i].reason == "InlineObjectLineEndDiscardableGlue") {
                noneDiscard = false;
                break;
            }
        Test.ok(noneDiscard, LineAdjustmentStageCoverageTestSupport.renderTrims(r.debug.lineEdgeTrimDecisions));
    
        return Ok(true);
    }

    @:test public static function hyphenSqueezeConsumesOpeningAndClosingBracketGlueChannels():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("hyphenSqueezeConsumesOpeningAndClosingBracketGlueChannels");
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("\uFF08\u4E2D\u00B7\u6587\uFF0Cinternationalization", 112.0, null, null, null, true));
        final opening = LineAdjustmentStageCoverageTestSupport.clusterByText(r, "\uFF08");
        final comma = LineAdjustmentStageCoverageTestSupport.clusterByText(r, "\uFF0C");
        Test.equals(8.0, opening.advance, LineAdjustmentStageCoverageTestSupport.renderClusterTextAdvance(r.clusters));
        Test.equals(8.0, comma.advance, LineAdjustmentStageCoverageTestSupport.renderClusterTextAdvance(r.clusters));
    
        return Ok(true);
    }

    @:test public static function hyphenSqueezeConsumesTheInterpunctPairedChannel():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("hyphenSqueezeConsumesTheInterpunctPairedChannel");
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("\u4E2D\u6587\uFF0C\u6587internationalization", 112.0, null, null, null, true));
        final comma = LineAdjustmentStageCoverageTestSupport.clusterByText(r, "\uFF0C");
        Test.equals(14.0, comma.advance, LineAdjustmentStageCoverageTestSupport.renderClusterTextAdvance(r.clusters));
    
        return Ok(true);
    }

    @:test public static function hyphenSqueezeConsumesTheWordSpaceRawAdvanceChannel():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("hyphenSqueezeConsumesTheWordSpaceRawAdvanceChannel");
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("\u4E2D\u6587aa internationalization", 118.0, null, null, null, true));
        var space = r.clusters[0];
        for (i in 0...r.clusters.length)
            if (r.clusters[i].text == " ") {
                space = r.clusters[i];
                break;
            }
        Test.equals(4.0, space.advance, LineAdjustmentStageCoverageTestSupport.renderClusterTextAdvance(r.clusters));
        final first = r.lines[0];
        Test.equals(16.0, first.hyphenAdvance);
        Test.equalsFloat(118.0, first.adjustedWidth + first.hyphenAdvance, 1e-9);
    
        return Ok(true);
    }

    @:test public static function hyphenSqueezeFallsBackToZeroUsedGlueWhenTheLineAlreadyFits():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("hyphenSqueezeFallsBackToZeroUsedGlueWhenTheLineAlreadyFits");
        final comma = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("\u4E2D\u6587\uFF0Cinternationalization", 88.0, null, null, null, true));
        Test.equals((new IntRange(0, 3)).start, (comma.lines[0].clusterRange).start, LineAdjustmentStageCoverageTestSupport.renderLines(comma.lines));
        Test.equals((new IntRange(0, 3)).end, (comma.lines[0].clusterRange).end, LineAdjustmentStageCoverageTestSupport.renderLines(comma.lines));
        Test.equals(16.0, comma.lines[0].hyphenAdvance);
        Test.equals(8.0, comma.clusters[2].advance, LineAdjustmentStageCoverageTestSupport.renderAdvances(comma.clusters));
        final bracket = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("\uFF08\u4E2D\u6587internationalization", 84.0, null, null, null, true));
        Test.equals((new IntRange(0, 3)).start, (bracket.lines[0].clusterRange).start, LineAdjustmentStageCoverageTestSupport.renderLines(bracket.lines));
        Test.equals((new IntRange(0, 3)).end, (bracket.lines[0].clusterRange).end, LineAdjustmentStageCoverageTestSupport.renderLines(bracket.lines));
        Test.equals(16.0, bracket.lines[0].hyphenAdvance);
        Test.ok(bracket.clusters[0].advance <= 16.0, LineAdjustmentStageCoverageTestSupport.renderAdvances(bracket.clusters));
    
        return Ok(true);
    }

    @:test public static function loneLatinClusterMergesBothAutoSpaceEdgeTrimsIntoOneKey():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("loneLatinClusterMergesBothAutoSpaceEdgeTrimsIntoOneKey");
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("\u4E2DA\u4E2D", 24.0));
        Test.equals((new IntRange(1, 1)).start, (r.lines[1].clusterRange).start, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        Test.equals((new IntRange(1, 1)).end, (r.lines[1].clusterRange).end, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        final trims = LineAdjustmentStageCoverageTestSupport.trimsByReason(r, "TextAutoSpaceLineEdgeTrim");
        final sides:Array<String> = [];
        for (i in 0...trims.length)
            sides.push(trims[i].side);
        Test.equals(["trailing", "leading"], sides);
        var allMatch = true;
        for (i in 0...trims.length) {
            final d = trims[i];
            if (!(d.clusterRange.start == 1 && d.clusterRange.end == 2 && d.trimAmount == 2.0)) {
                allMatch = false;
                break;
            }
        }
        Test.ok(allMatch, LineAdjustmentStageCoverageTestSupport.renderTrims(trims));
        Test.equals(16.0, r.lines[1].adjustedWidth);
    
        return Ok(true);
    }

    @:test public static function loneMandatoryBreakEmitsTwoZeroWidthLines():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("loneMandatoryBreakEmitsTwoZeroWidthLines");
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("\n", 100.0));
        Test.equals(2, r.lines.length, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        var allZero = true;
        for (i in 0...r.lines.length)
            if (!(r.lines[i].naturalWidth == 0.0 && r.lines[i].visualWidth == 0.0)) {
                allZero = false;
                break;
            }
        Test.ok(allZero);
        Test.ok(r.size.height > 0.0, Std.string(r.size.height));
    
        return Ok(true);
    }

    @:test public static function mandatoryBreakMiddleLineSkipsItsJustificationPlan():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("mandatoryBreakMiddleLineSkipsItsJustificationPlan");
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("\u4E2D\u6587\u4E2D\u6587\n\u4E2D\u6587\u4E2D\u6587", 80.0));
        Test.equals(2, r.lines.length, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        Test.equals((new IntRange(0, 4)).start, (r.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 4)).end, (r.lines[0].clusterRange).end);
        Test.equals((new IntRange(5, 8)).start, (r.lines[1].clusterRange).start);
        Test.equals((new IntRange(5, 8)).end, (r.lines[1].clusterRange).end);
        var allAdjusted = true;
        for (i in 0...r.lines.length)
            if (!(r.lines[i].adjustedWidth == r.lines[i].naturalWidth)) {
                allAdjusted = false;
                break;
            }
        Test.ok(allAdjusted, LineAdjustmentStageCoverageTestSupport.lineRangeWidths(r.lines));
        Test.ok(r.debug.justificationDecisions.length == 0);
    
        return Ok(true);
    }

    @:test public static function technicalLineBodyStretchRejectsTheCleanTierAndReplays():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("technicalLineBodyStretchRejectsTheCleanTierAndReplays");
        final text = "\u4E2D\u6587\u4E2D aa bb \u4E2D\u6587\u4E2D\u6587\u4E2D\u6587\u4E2D\u6587\u4E2D\u6587\u4E2D\u6587";
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout(text, 96.0, null, null, [
            new LineBreakSpan(ResultTools.propagate(TextRange.create(0, LineAdjustmentStageCoverageTestSupport.textLength(text))), LineBreakPolicy.ProgressiveTechnical)
        ]));
        Test.ok(r.lines.length > 1, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        final reasons = LineAdjustmentStageCoverageTestSupport.emergencyReasons(r);
        var hasRejection = false;
        for (i in 0...reasons.length)
            if (StringTools.startsWith(reasons[i], "CurrentLineTechnicalTierRejection:")) {
                hasRejection = true;
                break;
            }
        Test.ok(hasRejection, LineAdjustmentStageCoverageTestSupport.renderStrings(reasons));
        final bReasons = LineAdjustmentStageCoverageTestSupport.breakReasons(r);
        var hasEmergency = false;
        for (i in 0...bReasons.length)
            if (bReasons[i] == "CurrentLineTechnicalEmergencyBreak") {
                hasEmergency = true;
                break;
            }
        Test.ok(hasEmergency, LineAdjustmentStageCoverageTestSupport.renderStrings(bReasons));
    
        return Ok(true);
    }

    @:test public static function tinyTechnicalTrackingStaysBelowTheRejectionThreshold():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("tinyTechnicalTrackingStaysBelowTheRejectionThreshold");
        final text = "\u4E2D\u4E2D\u4E2D\u4E2D\u4E2D\u4E2D aaaa";
        final span = [
            new LineBreakSpan(ResultTools.propagate(TextRange.create(0, LineAdjustmentStageCoverageTestSupport.textLength(text))), LineBreakPolicy.ProgressiveTechnical)
        ];
        final tiny = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout(text, TestHelpers.f32Literal(96.004), null, null, span));
        Test.equals((new IntRange(0, 5)).start, (tiny.lines[0].clusterRange).start, LineAdjustmentStageCoverageTestSupport.renderLines(tiny.lines));
        Test.equals((new IntRange(0, 5)).end, (tiny.lines[0].clusterRange).end, LineAdjustmentStageCoverageTestSupport.renderLines(tiny.lines));
        final deltas = LineAdjustmentStageCoverageTestSupport.allocationDeltas(tiny, "CjkInterChar");
        Test.ok(deltas.length > 0, LineAdjustmentStageCoverageTestSupport.renderJustifications(tiny.debug.justificationDecisions));
        var allSmall = true;
        for (i in 0...deltas.length)
            if (!(deltas[i] <= 0.001)) {
                allSmall = false;
                break;
            }
        Test.ok(allSmall, LineAdjustmentStageCoverageTestSupport.renderFloats(deltas));
        final tinyReasons = LineAdjustmentStageCoverageTestSupport.emergencyReasons(tiny);
        var noneRejection = true;
        for (i in 0...tinyReasons.length)
            if (StringTools.startsWith(tinyReasons[i], "CurrentLineTechnicalTierRejection:")) {
                noneRejection = false;
                break;
            }
        Test.ok(noneRejection, LineAdjustmentStageCoverageTestSupport.renderStrings(tinyReasons));
        final rejected = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout(text, 96.4, null, null, span));
        final rejReasons = LineAdjustmentStageCoverageTestSupport.emergencyReasons(rejected);
        var hasWholeToken = false;
        for (i in 0...rejReasons.length)
            if (rejReasons[i] == "CurrentLineTechnicalTierRejection:WholeToken") {
                hasWholeToken = true;
                break;
            }
        Test.ok(hasWholeToken, LineAdjustmentStageCoverageTestSupport.renderStrings(rejReasons));
    
        return Ok(true);
    }

    @:test public static function trailingMandatoryBreakEmitsTerminalEmptyLineWithoutHyphen():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("trailingMandatoryBreakEmitsTerminalEmptyLineWithoutHyphen");
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("\u4E2D\u6587aa internationalization\n", 118.0, null, null, null, true));
        final last = r.lines[r.lines.length - 1];
        Test.ok(last.clusterRange.isEmpty, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        Test.equals(0.0, last.hyphenAdvance);
        final before = r.lines[r.lines.length - 2];
        Test.equals(0.0, before.hyphenAdvance, LineAdjustmentStageCoverageTestSupport.renderLines(r.lines));
        Test.ok(before.hyphenGlyphs.length == 0);
    
        return Ok(true);
    }

    @:test public static function zeroAdvanceEdgeSpaceIsNeverCollapsed():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageCoverageTest");
        t.section("zeroAdvanceEdgeSpaceIsNeverCollapsed");
        final r = ResultTools.propagate(LineAdjustmentStageCoverageTestSupport.layout("\u4E2D\u4E2D\u4E2D\u4E2D aaa bbb", 114.0, null, null, null, null, new ZeroSpaceShaper()));
        final first = r.lines[0];
        final edge = r.clusters[first.clusterRange.end];
        Test.ok(LineAdjustmentStageCoverageTestSupport.isAllSpaces(edge.text), LineAdjustmentStageCoverageTestSupport.renderClusterTexts(r.clusters));
        Test.equals(0.0, edge.advance);
        var noneCollapse = true;
        for (i in 0...r.debug.lineEdgeTrimDecisions.length)
            if (r.debug.lineEdgeTrimDecisions[i].reason == "LineEdgeWordSpaceCollapse") {
                noneCollapse = false;
                break;
            }
        Test.ok(noneCollapse, LineAdjustmentStageCoverageTestSupport.renderTrims(r.debug.lineEdgeTrimDecisions));
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("LineAdjustmentStageCoverageTest");
    }
}
