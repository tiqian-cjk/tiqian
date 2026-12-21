package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.clreq.*;
import org.tiqian.test.trace.*;
import org.tiqian.linebreak.Hyphenator;
import org.tiqian.linebreak.Hyphenator.NoHyphenator;
import org.tiqian.linebreak.EnglishHyphenation;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;

import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TiqianError;
import std.Result;
class HyphenationLayoutTest {
    @:test public static function fittingWordHyphenatesOnlyWhenAHyphenatorIsInjected():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("HyphenationLayoutTest");
        t.section("fittingWordHyphenatesOnlyWhenAHyphenatorIsInjected");
        final n = ResultTools.propagate(HyphenationLayoutTestSupport.layoutWith(new NoHyphenator(), "中文中 coffee", 112));
        final h = ResultTools.propagate(HyphenationLayoutTestSupport.layoutWith(EnglishHyphenation.enUs(), "中文中 coffee", 112));
        var nc = false;
        var nh = true;
        var hc = false;
        var cof = false;
        var fee = false;
        var hh = false;
        for (i in 0...n.clusters.length)
            if (n.clusters[i].text == "coffee")
                nc = true;
        for (i in 0...n.lines.length)
            if (n.lines[i].hyphenAdvance > 0)
                nh = false;
        for (i in 0...h.clusters.length) {
            if (h.clusters[i].text == "coffee")
                hc = true;
            if (h.clusters[i].text == "cof")
                cof = true;
            if (h.clusters[i].text == "fee")
                fee = true;
        }
        for (i in 0...h.lines.length)
            if (h.lines[i].hyphenAdvance > 0)
                hh = true;
        TracedAssertions.assertTrue(nc);
        TracedAssertions.assertTrue(nh);
        TracedAssertions.assertTrue(!hc);
        TracedAssertions.assertTrue(cof);
        TracedAssertions.assertTrue(fee);
        TracedAssertions.assertTrue(hh, "no line hyphenated");
    
        return Ok(true);
    }

    @:test public static function hyphenIsReservedWithinTheMeasureNotHungPastIt():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("HyphenationLayoutTest");
        t.section("hyphenIsReservedWithinTheMeasureNotHungPastIt");
        final h = ResultTools.propagate(HyphenationLayoutTestSupport.layoutWith(EnglishHyphenation.enUs(), "请运行 internationalization 命令", 160));
        var line:LineBox = h.lines[0];
        for (i in 0...h.lines.length)
            if (h.lines[i].hyphenAdvance > 0) {
                line = h.lines[i];
                break;
            }
        TracedAssertions.assertTrue(line.indent
            + line.visualWidth
            + line.hyphenAdvance <= 160 + 0.01,
            "hyphen hung past the measure: "
            + (line.indent + line.visualWidth + line.hyphenAdvance));
    
        return Ok(true);
    }

    @:test public static function hyphenationIsOnByDefault():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("HyphenationLayoutTest");
        t.section("hyphenationIsOnByDefault");
        final r:LayoutResult = ResultTools.propagate(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent("中文中 coffee"), null,
            new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(112)))));
        var cof = false;
        var fee = false;
        var hy = false;
        for (i in 0...r.clusters.length) {
            if (r.clusters[i].text == "cof")
                cof = true;
            if (r.clusters[i].text == "fee")
                fee = true;
        }
        for (i in 0...r.lines.length)
            if (r.lines[i].hyphenAdvance > 0)
                hy = true;
        TracedAssertions.assertTrue(cof);
        TracedAssertions.assertTrue(fee);
        TracedAssertions.assertTrue(hy);
    
        return Ok(true);
    }

    @:test public static function hyphenationIsSkippedWhenStretchingCjkStaysTight():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("HyphenationLayoutTest");
        t.section("hyphenationIsSkippedWhenStretchingCjkStaysTight");
        final r:LayoutResult = ResultTools.propagate(new ExplainableStubParagraphLayoutEngine(null, null,
            HyphenationLayoutTestSupport.pushOutResolver()).layout(new LayoutInput(new TiqianTextContent("中文中文中文中文 coffee"), null,
                new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), ResultTools.propagate(LayoutConstraints.create(180)))));
        var hy = false;
        for (i in 0...r.lines.length)
            if (r.lines[i].hyphenAdvance > 0)
                hy = true;
        TracedAssertions.assertTrue(!hy, "should not hyphenate when tight");
    
        return Ok(true);
    }

    @:test public static function reservedHyphenSqueezesPunctuationGlueToPullItIn():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("HyphenationLayoutTest");
        t.section("reservedHyphenSqueezesPunctuationGlueToPullItIn");
        final r = ResultTools.propagate(HyphenationLayoutTestSupport.layoutWith(EnglishHyphenation.enUs(), "中文，internationalization", 128));
        var c:Cluster = r.clusters[0];
        for (i in 0...r.clusters.length)
            if (r.clusters[i].text == "，")
                c = r.clusters[i];
        TracedAssertions.assertTrue(c.advance < 16, "comma glue not compressed for the hyphen: " + c.advance);
    
        return Ok(true);
    }

    @:test public static function syllableSplitMatchesTheHyphenatorExactly():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("HyphenationLayoutTest");
        t.section("syllableSplitMatchesTheHyphenatorExactly");
        final word = "internationalization";
        final r = ResultTools.propagate(HyphenationLayoutTestSupport.layoutWith(EnglishHyphenation.enUs(), HyphenationLayoutTestSupport.TEXT, 160));
        final parts:Array<String> = [];
        for (i in 0...r.clusters.length)
            if (r.clusters[i].text != "" && HyphenationLayoutTestSupport.isLatin(r.clusters[i].text))
                parts.push(r.clusters[i].text);
        TracedAssertions.assertEqualsString(HyphenationLayoutTestSupport.rebuild(word, EnglishHyphenation.enUs().hyphenate(word)), parts.join("-"));
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("HyphenationLayoutTest");
    }
}
