package org.tiqian.layout;

import org.tiqian.core.TextRange;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

import org.tiqian.core.TiqianError;
import std.Result;
class PunctuationSpacingRuleTest {
    @:test public static function closingPlusClosingCollapsesInnerToZero():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("PunctuationSpacingRuleTest");
        testTrace.section("closingPlusClosingCollapsesInnerToZero");
        final a = PunctuationSpacingRuleTestSupport.compressor.compress([
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("」", 0)),
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("。", 1))
        ], PunctuationSpacingRuleTestSupport.em).adjustments[0];
        Test.equals(8.0, a.naturalInnerGlue);
        Test.equals(0.0, a.adjustedInnerGlue);
        Test.equals(8.0, a.reduction);
    
        return Ok(true);
    }

    @:test public static function openingPlusOpeningCollapsesInnerToZero():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("PunctuationSpacingRuleTest");
        testTrace.section("openingPlusOpeningCollapsesInnerToZero");
        final a = PunctuationSpacingRuleTestSupport.compressor.compress([
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("「", 0)),
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("（", 1))
        ], PunctuationSpacingRuleTestSupport.em).adjustments[0];
        Test.equals(8.0, a.naturalInnerGlue);
        Test.equals(0.0, a.adjustedInnerGlue);
        Test.equals(8.0, a.reduction);
    
        return Ok(true);
    }

    @:test public static function closingPlusOpeningKeepsHalfEmGap():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("PunctuationSpacingRuleTest");
        testTrace.section("closingPlusOpeningKeepsHalfEmGap");
        final a = PunctuationSpacingRuleTestSupport.compressor.compress([
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("。", 0)),
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("「", 1))
        ], PunctuationSpacingRuleTestSupport.em).adjustments[0];
        Test.equals(16.0, a.naturalInnerGlue);
        Test.equals(8.0, a.adjustedInnerGlue);
        Test.equals(8.0, a.reduction);
    
        return Ok(true);
    }

    @:test public static function pauseStopPlusOpeningCollapsesByHalfEm():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("PunctuationSpacingRuleTest");
        testTrace.section("pauseStopPlusOpeningCollapsesByHalfEm");
        final a = PunctuationSpacingRuleTestSupport.compressor.compress([
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("，", 0)),
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("「", 1))
        ], PunctuationSpacingRuleTestSupport.em).adjustments[0];
        Test.equals(16.0, a.naturalInnerGlue);
        Test.equals(8.0, a.adjustedInnerGlue);
        Test.equals(8.0, a.reduction);
    
        return Ok(true);
    }

    @:test public static function consecutivePauseOrStopMarksCompressLikeAnyAdjacentPair():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("PunctuationSpacingRuleTest");
        testTrace.section("consecutivePauseOrStopMarksCompressLikeAnyAdjacentPair");
        final a = PunctuationSpacingRuleTestSupport.compressor.compress([
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("！", 0)),
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("！", 1))
        ], PunctuationSpacingRuleTestSupport.em).adjustments[0];
        Test.equals(8.0, a.naturalInnerGlue);
        Test.equals(0.0, a.adjustedInnerGlue);
        Test.equals(8.0, a.reduction);
    
        return Ok(true);
    }

    @:test public static function closingPlusPauseOrStopStillCompresses():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("PunctuationSpacingRuleTest");
        testTrace.section("closingPlusPauseOrStopStillCompresses");
        final a = PunctuationSpacingRuleTestSupport.compressor.compress([
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("”", 0)),
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("！", 1))
        ], PunctuationSpacingRuleTestSupport.em).adjustments[0];
        Test.equals(8.0, a.naturalInnerGlue);
        Test.equals(0.0, a.adjustedInnerGlue);
        Test.equals(8.0, a.reduction);
    
        return Ok(true);
    }

    @:test public static function nonAdjacentPunctuationAtomsAreNotCompressed():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("PunctuationSpacingRuleTest");
        testTrace.section("nonAdjacentPunctuationAtomsAreNotCompressed");
        Test.equals(0, PunctuationSpacingRuleTestSupport.compressor.compress([
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("，", 0)),
            ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("。", 5))
        ], PunctuationSpacingRuleTestSupport.em).adjustments.length);
    
        return Ok(true);
    }

    @:test public static function cjkClosingBeforeAsciiPointMarkConsumesOnlyClosingGlue():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("PunctuationSpacingRuleTest");
        testTrace.section("cjkClosingBeforeAsciiPointMarkConsumesOnlyClosingGlue");
        final a = PunctuationSpacingRuleTestSupport.compressor.compressCjkClosingBeforeAsciiPointMark([ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("」", 0))], "」,",
            PunctuationSpacingRuleTestSupport.em)
            .adjustments[0];
        Test.equals(8.0, a.naturalInnerGlue);
        Test.equals(0.0, a.adjustedInnerGlue);
        Test.equals(8.0, a.reduction);
        Test.equals("TextRange(start=0, end=1)", a.reductionTargetRange.toString());
        Test.equals("collapse-cjk-closing-before-ascii-point-mark", a.reason);
    
        return Ok(true);
    }

    @:test public static function cjkClosingDoesNotCompressAcrossWhitespaceBeforeAsciiPointMark():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("PunctuationSpacingRuleTest");
        testTrace.section("cjkClosingDoesNotCompressAcrossWhitespaceBeforeAsciiPointMark");
        final plan = PunctuationSpacingRuleTestSupport.compressor.compressCjkClosingBeforeAsciiPointMark([ResultTools.propagate(PunctuationSpacingRuleTestSupport.atom("」", 0))],
            "」 ,", PunctuationSpacingRuleTestSupport.em);
        Test.equals("[]", Std.string(plan.adjustments));
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("PunctuationSpacingRuleTest");
    }
}
