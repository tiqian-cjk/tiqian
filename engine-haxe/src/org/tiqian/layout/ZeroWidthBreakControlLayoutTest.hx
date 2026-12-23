package org.tiqian.layout;

import org.tiqian.core.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.layout.LineBreaker.GreedyLineBreaker;
import org.tiqian.layout.LineBreaker.LookaheadLineBreaker;
import org.tiqian.linebreak.Hyphenator.NoHyphenator;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

import org.tiqian.core.TiqianError;
import std.Result;
class ZeroWidthBreakControlLayoutTest {
    @:test public static function zeroWidthSpaceIsUnshapedAndProvidesASoftBreakAfterIt():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ZeroWidthBreakControlLayoutTest");
        t.section("zeroWidthSpaceIsUnshapedAndProvidesASoftBreakAfterIt");
        final breakers:Array<LineBreaker> = [new GreedyLineBreaker(), new LookaheadLineBreaker()];
        for (i in 0...breakers.length) {
            final breaker = breakers[i];
            final result = ResultTools.propagate(ZeroWidthBreakControlLayoutTestSupport.layout("foo\u200Bbar", 48.0, breaker));
            var control:Cluster = null;
            for (i in 0...result.clusters.length) {
                final c = result.clusters[i];
                if (c.text == "\u200B")
                    control = c;
            }
            if (control == null) {
                Test.fail("expected zero-width space cluster");
                return Ok(false);
            }
            Test.equals("", control.displayText, breaker.strategyName);
            Test.equalsFloat(0.0, control.advance, 0.001, breaker.strategyName);
            var shaped = false;
            for (ri in 0...result.glyphRuns.length) {
                final run = result.glyphRuns[ri];
                for (gi in 0...run.glyphs.length)
                    if (run.glyphs[gi].clusterRange == control.range)
                        shaped = true;
            }
            Test.ok(!shaped, breaker.strategyName);
            Test.equals("TextRange(start=0, end=4)", Std.string(result.lines[0].range), breaker.strategyName);
            Test.equals("TextRange(start=4, end=7)", Std.string(result.lines[1].range), breaker.strategyName);
            var reason = "";
            for (i in 0...result.debug.shapingDecisions.length) {
                final d = result.debug.shapingDecisions[i];
                if (d.range == control.range)
                    reason = d.reason;
            }
            Test.equals("ZeroWidthSpaceSoftBreakNoShape", reason, breaker.strategyName);
            Test.equals(Std.string(control.range), Std.string(result.debug.zeroWidthBreakDecisions[0].range), breaker.strategyName);
        }
    
        return Ok(true);
    }

    @:test public static function leadingZeroWidthSpaceCannotCreateAnEmptyAutoWrappedLine():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("ZeroWidthBreakControlLayoutTest");
        t.section("leadingZeroWidthSpaceCannotCreateAnEmptyAutoWrappedLine");
        final breakers:Array<LineBreaker> = [new GreedyLineBreaker(), new LookaheadLineBreaker()];
        for (i in 0...breakers.length) {
            final breaker = breakers[i];
            final result = ResultTools.propagate(ZeroWidthBreakControlLayoutTestSupport.layout("\u200B中", 8.0, breaker));
            Test.equals(1, result.lines.length, breaker.strategyName);
            Test.equals("TextRange(start=0, end=2)", Std.string(result.lines[0].range), breaker.strategyName);
        }
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ZeroWidthBreakControlLayoutTest");
    }
}
