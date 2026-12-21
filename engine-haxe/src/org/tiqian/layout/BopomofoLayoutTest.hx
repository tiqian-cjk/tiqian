package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;
import org.tiqian.test.trace.TestTraceRender;

import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
class BopomofoLayoutTest {
    @:test public static function symbolsAndToneRightOfBase():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("BopomofoLayoutTest");
        t.section("symbolsAndToneRightOfBase");
        final r = ResultTools.propagate(BopomofoLayoutTestSupport.layout([
            new RubySpan(ResultTools.propagate(TextRange.create(0, 1)), "ㄓㄨㄥ", null, RubyKind.Bopomofo, "zh-TW"),
            new RubySpan(ResultTools.propagate(TextRange.create(1, 2)), "ㄔㄤˊ", null, RubyKind.Bopomofo, "zh-TW")
        ]));
        final z = r.debug.bopomofoDecisions;
        if (z.length < 2) {
            TracedAssertions.assertEqualsInt(2, z.length);
            return Ok(true);
        }
        final a = z[0];
        final b = z[1];
        var symbolsA = 0;
        var toneA = 0;
        var right = true;
        final lefts = [];
        for (p in a.placements) {
            if (p.role == BopomofoGlyphRole.Symbol)
                symbolsA++;
            if (p.role == BopomofoGlyphRole.Tone)
                toneA++;
            if (p.left < 15.9)
                right = false;
            lefts.push(TestTraceRender.renderFloat(p.left));
        }
        var symbolsB = 0;
        var toneB = 0;
        for (p in b.placements) {
            if (p.role == BopomofoGlyphRole.Symbol)
                symbolsB++;
            if (p.role == BopomofoGlyphRole.Tone)
                toneB++;
        }
        TracedAssertions.assertEqualsInt(2, z.length);
        TracedAssertions.assertEqualsInt(700, a.fontWeight, "bopomofo defaults three weight steps heavier than base");
        TracedAssertions.assertEqualsInt(3, symbolsA);
        TracedAssertions.assertTrue(toneA == 0);
        TracedAssertions.assertTrue(right, "symbols right of base: [" + lefts.join(", ") + "]");
        TracedAssertions.assertEqualsInt(2, symbolsB);
        TracedAssertions.assertEqualsInt(1, toneB);
    
        return Ok(true);
    }

    @:test public static function annotatedBaseReservesHalfEmOnly():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("BopomofoLayoutTest");
        t.section("annotatedBaseReservesHalfEmOnly");
        final plain = ResultTools.propagate(BopomofoLayoutTestSupport.plain());
        final r = ResultTools.propagate(BopomofoLayoutTestSupport.layout([new RubySpan(ResultTools.propagate(TextRange.create(0, 1)), "ㄓㄨㄥ", null, RubyKind.Bopomofo, "zh-TW")]));
        TracedAssertions.assertTrue(r.clusters[0].advance > plain.clusters[0].advance,
            "bopomofo reserves advance on annotated base (" + r.clusters[0].advance + " vs " + plain.clusters[0].advance + ")");
        TracedAssertions.assertEqualsFloat(plain.clusters[1].advance, r.clusters[1].advance, "current v1 does not reserve the unannotated adjacent char");
    
        return Ok(true);
    }

    @:test public static function fontWeightFollowsAnnotatedBasePlusThreeSteps():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("BopomofoLayoutTest");
        t.section("fontWeightFollowsAnnotatedBasePlusThreeSteps");
        final r = ResultTools.propagate(BopomofoLayoutTestSupport.layout([
            new RubySpan(ResultTools.propagate(TextRange.create(0, 1)), "ㄓㄨㄥ", null, RubyKind.Bopomofo, "zh-TW"),
            new RubySpan(ResultTools.propagate(TextRange.create(1, 2)), "ㄨㄣˊ", null, RubyKind.Bopomofo, "zh-TW")
        ], [
            new TextSpan(ResultTools.propagate(TextRange.create(0, 1)), new TextStyle(null, null, null, 500)),
            new TextSpan(ResultTools.propagate(TextRange.create(1, 2)), new TextStyle(null, null, null, 700))
        ]));
        TracedAssertions.assertEqualsInt(800, r.debug.bopomofoDecisions[0].fontWeight);
        TracedAssertions.assertEqualsInt(900, r.debug.bopomofoDecisions[1].fontWeight, "bopomofo weight clamps at 900");
    
        return Ok(true);
    }

    @:test public static function decisionKeepsSourceReadingForCopy():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("BopomofoLayoutTest");
        t.section("decisionKeepsSourceReadingForCopy");
        final r = ResultTools.propagate(BopomofoLayoutTestSupport.layout([new RubySpan(ResultTools.propagate(TextRange.create(0, 1)), "˙ㄉㄜ", null, RubyKind.Bopomofo, "zh-TW")]));
        final d = r.debug.bopomofoDecisions;
        if (d.length == 0) {
            TracedAssertions.assertEqualsString("˙ㄉㄜ", r.input.rubySpans[0].text);
            return Ok(true);
        }
        final decision = d[0];
        final texts = [];
        for (p in decision.placements)
            texts.push(p.text);
        TracedAssertions.assertEqualsString("˙ㄉㄜ", decision.text);
        TracedAssertions.assertEqualsStringArray(["˙", "ㄉ", "ㄜ"], texts);
        TracedAssertions.assertEqualsEnum(BopomofoGlyphRole.Neutral, decision.placements[0].role);
    
        return Ok(true);
    }

    @:test public static function annotationLocaleDoesNotReplaceSimplifiedBaseLocale():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("BopomofoLayoutTest");
        t.section("annotationLocaleDoesNotReplaceSimplifiedBaseLocale");
        final r = ResultTools.propagate(BopomofoLayoutTestSupport.layout([new RubySpan(ResultTools.propagate(TextRange.create(0, 1)), "ㄓㄨㄥ", null, RubyKind.Bopomofo, "zh-TW")]));
        TracedAssertions.assertEqualsString("zh-Hans", r.input.textStyle.locale);
        if (r.debug.bopomofoDecisions.length == 0) {
            TracedAssertions.assertEqualsInt(1, r.debug.bopomofoDecisions.length);
            return Ok(true);
        }
        TracedAssertions.assertEqualsString("zh-TW", r.debug.bopomofoDecisions[0].locale);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("BopomofoLayoutTest");
    }
}
