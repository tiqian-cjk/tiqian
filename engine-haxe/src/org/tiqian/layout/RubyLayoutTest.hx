package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
class RubyLayoutTest {
    @:test public static function rubyDoesNotChangeLineBoxAndCentresOverBase():Result<Bool, TiqianError> {
        var t = new TestTraceRecorder("RubyLayoutTest");
        t.section("rubyDoesNotChangeLineBoxAndCentresOverBase");
        var plain = ResultTools.propagate(RubyLayoutTestSupport.layout([]));
        var ruby = ResultTools.propagate(RubyLayoutTestSupport.layout([new RubySpan(ResultTools.propagate(TextRange.create(0, 1)), "zh\u014Dng")]));
        Test.equalsFloat(plain.lines[0].top, ruby.lines[0].top, 0.001);
        Test.equalsFloat(plain.lines[0].baseline, ruby.lines[0].baseline, 0.001);
        Test.equalsFloat(plain.lines[0].bottom, ruby.lines[0].bottom, 0.001);
        Test.equalsFloat(plain.size.height, ruby.size.height, 0.001);
        var lineHeightDecision = ruby.debug.rubyLineHeightDecision;
        if (lineHeightDecision == null) {
            Test.fail("expected rubyLineHeightDecision");
            return Ok(false);
        }
        Test.equals("PerLine", lineHeightDecision.mode);
        Test.equalsFloat(0, lineHeightDecision.maxExtra, 0.001);
        var allZero = true;
        for (i in 0...lineHeightDecision.lineExtras.length)
            if (lineHeightDecision.lineExtras[i] != 0)
                allZero = false;
        Test.ok(allZero);
        Test.ok(lineHeightDecision.expandedLineIndices.length == 0);
        Test.equals("ExistingInterlineSpaceFitsRuby", lineHeightDecision.reason);
        var decisions = ruby.debug.rubyDecisions;
        Test.equals(1, decisions.length);
        Test.equals("zh\u014Dng", decisions[0].text);
        var firstAdvance = ruby.clusters[0].advance;
        Test.ok(decisions[0].centerX >= 0 && decisions[0].centerX <= firstAdvance, "centre " + decisions[0].centerX + " within \u4E2D's span");
        Test.ok(decisions[0].baselineY < ruby.lines[0].baseline, "ruby baseline above base baseline");
        Test.equalsFloat(ruby.lines[0].baseline - 16 * 0.88, decisions[0].baselineY + decisions[0].fontSize * 0.2, 0.001);
        Test.equals(500, decisions[0].fontWeight, "ruby defaults one weight step heavier than base");
    
        return Ok(true);
    }

    @:test public static function rubyOnOneLineKeepsTheWholeBaselineGridStable():Result<Bool, TiqianError> {
        var t = new TestTraceRecorder("RubyLayoutTest");
        t.section("rubyOnOneLineKeepsTheWholeBaselineGridStable");
        var plain = ResultTools.propagate(RubyLayoutTestSupport.layoutEight([]));
        var annotated = ResultTools.propagate(RubyLayoutTestSupport.layoutEight([new RubySpan(ResultTools.propagate(TextRange.create(4, 5)), "w\u00F9")]));
        Test.equals(plain.lines.length, annotated.lines.length);
        Test.equalsFloat(plain.size.height, annotated.size.height, 0.001);
        for (i in 0...plain.lines.length) {
            var plainLine = plain.lines[i];
            var annotatedLine = annotated.lines[i];
            Test.equalsFloat(plainLine.top, annotatedLine.top, 0.001);
            Test.equalsFloat(plainLine.baseline, annotatedLine.baseline, 0.001);
            Test.equalsFloat(plainLine.bottom, annotatedLine.bottom, 0.001);
        }
        Test.equalsFloat(24, annotated.lines[1].baseline - annotated.lines[0].baseline, 0.001);
    
        return Ok(true);
    }

    @:test public static function tightLineHeightRaisesOnlyTheAnnotatedLineByDefault():Result<Bool, TiqianError> {
        var t = new TestTraceRecorder("RubyLayoutTest");
        t.section("tightLineHeightRaisesOnlyTheAnnotatedLineByDefault");
        var plain = ResultTools.propagate(RubyLayoutTestSupport.layoutTwelve([]));
        var annotated = ResultTools.propagate(RubyLayoutTestSupport.layoutTwelve([new RubySpan(ResultTools.propagate(TextRange.create(4, 5)), "w\u00F9")]));
        Test.equals(3, annotated.lines.length);
        Test.equalsFloat(plain.size.height + 6, annotated.size.height, 0.001);
        Test.equalsFloat(18, annotated.lines[0].bottom - annotated.lines[0].top, 0.001);
        Test.equalsFloat(24, annotated.lines[1].bottom - annotated.lines[1].top, 0.001);
        Test.equalsFloat(18, annotated.lines[2].bottom - annotated.lines[2].top, 0.001);
        Test.equalsFloat(24, annotated.lines[1].baseline - annotated.lines[0].baseline, 0.001);
        Test.equalsFloat(18, annotated.lines[2].baseline - annotated.lines[1].baseline, 0.001);
        var decision = annotated.debug.rubyLineHeightDecision;
        if (decision == null) {
            Test.fail("expected rubyLineHeightDecision");
            return Ok(false);
        }
        Test.equals("PerLine", decision.mode);
        Test.equalsFloat(6, decision.maxExtra, 0.001);
        RubyLayoutTestSupport.assertFloatListEquals([0, 6, 0], decision.lineExtras);
        Test.equals(([1] : std.ReadOnlyArray<Int>), decision.expandedLineIndices);
    
        return Ok(true);
    }

    @:test public static function uniformModeAddsTheSameDeficitToEveryLine():Result<Bool, TiqianError> {
        var t = new TestTraceRecorder("RubyLayoutTest");
        t.section("uniformModeAddsTheSameDeficitToEveryLine");
        var result = ResultTools.propagate(RubyLayoutTestSupport.layoutUniform([new RubySpan(ResultTools.propagate(TextRange.create(4, 5)), "w\u00F9")]));
        Test.equals(3, result.lines.length);
        for (i in 0...result.lines.length) {
            var line = result.lines[i];
            Test.equalsFloat(24, line.bottom - line.top, 0.001);
        }
        Test.equalsFloat(24, result.lines[1].baseline - result.lines[0].baseline, 0.001);
        Test.equalsFloat(24, result.lines[2].baseline - result.lines[1].baseline, 0.001);
        Test.equalsFloat(72, result.size.height, 0.001);
        var decision = result.debug.rubyLineHeightDecision;
        if (decision == null) {
            Test.fail("expected rubyLineHeightDecision");
            return Ok(false);
        }
        Test.equals("UniformParagraph", decision.mode);
        Test.equalsFloat(6, decision.maxExtra, 0.001);
        RubyLayoutTestSupport.assertFloatListEquals([6, 6, 6], decision.lineExtras);
        Test.equals(([0, 1, 2] : std.ReadOnlyArray<Int>), decision.expandedLineIndices);
    
        return Ok(true);
    }

    @:test public static function rubyVerticalGeometryUsesLatinMetricsNotReadingInk():Result<Bool, TiqianError> {
        var t = new TestTraceRecorder("RubyLayoutTest");
        t.section("rubyVerticalGeometryUsesLatinMetricsNotReadingInk");
        var shallowInk = ResultTools.propagate(RubyLayoutTestSupport.layoutContradictory("he"));
        var extremeInk = ResultTools.propagate(RubyLayoutTestSupport.layoutContradictory("pg"));
        var shallowDecision = shallowInk.debug.rubyDecisions[0];
        var extremeDecision = extremeInk.debug.rubyDecisions[0];
        Test.equalsFloat(shallowInk.size.height, extremeInk.size.height, 0.001);
        Test.equalsFloat(shallowInk.lines[0].top, extremeInk.lines[0].top, 0.001);
        Test.equalsFloat(shallowInk.lines[0].baseline, extremeInk.lines[0].baseline, 0.001);
        Test.equalsFloat(shallowInk.lines[0].bottom, extremeInk.lines[0].bottom, 0.001);
        Test.equalsFloat(shallowDecision.baselineY, extremeDecision.baselineY, 0.001);
        Test.equalsFloat(shallowDecision.ascent, extremeDecision.ascent, 0.001);
        Test.equalsFloat(shallowDecision.descent, extremeDecision.descent, 0.001);
        final shallowLineHeight = shallowInk.debug.rubyLineHeightDecision;
        final extremeLineHeight = extremeInk.debug.rubyLineHeightDecision;
        if (shallowLineHeight == null || extremeLineHeight == null) {
            Test.fail("expected rubyLineHeightDecision");
            return Ok(false);
        }
        Test.equalsFloat(shallowLineHeight.rubyExtent, extremeLineHeight.rubyExtent, 0.001);
    
        return Ok(true);
    }

    @:test public static function noRubyIsUnchanged():Result<Bool, TiqianError> {
        var t = new TestTraceRecorder("RubyLayoutTest");
        t.section("noRubyIsUnchanged");
        var plain = ResultTools.propagate(RubyLayoutTestSupport.layout([]));
        Test.ok(plain.debug.rubyDecisions.length == 0);
    
        return Ok(true);
    }

    @:test public static function wideAdjacentReadingsSpreadButNarrowDoNot():Result<Bool, TiqianError> {
        var t = new TestTraceRecorder("RubyLayoutTest");
        t.section("wideAdjacentReadingsSpreadButNarrowDoNot");
        var plain = ResultTools.propagate(RubyLayoutTestSupport.totalWidth(["", "", "", ""]));
        var narrow = ResultTools.propagate(RubyLayoutTestSupport.totalWidth(["y\u012B", "r\u00E9n", "y\u012B", "r\u00E9n"]));
        var wide = ResultTools.propagate(RubyLayoutTestSupport.totalWidth(["zhu\u0101ng", "chu\u00E1ng", "shu\u0101ng", "gu\u0101ng"]));
        Test.ok(narrow >= plain, "spread never shrinks the line (" + narrow + " vs " + plain + ")");
        Test.ok(wide > narrow, "wider readings spread more (" + wide + " vs " + narrow + ")");
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("RubyLayoutTest");
    }
}
