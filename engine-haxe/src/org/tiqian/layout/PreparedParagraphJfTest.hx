package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.protocol.PlanJsonNumber;
import org.tiqian.layout.PreparedParagraph.PreparedParagraphFns;
import org.tiqian.test.TestHelpers;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import org.tiqian.core.Glyph;
import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
class PreparedParagraphJfTest {
    @:test public static function dashShapingDecisionWithGlyphIds():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PreparedParagraphJfTest");
        t.section("dashShapingDecisionWithGlyphIds");
        final c = new TiqianTextContent("——");
        final r = new LayoutResult(new LayoutInput(c, null, null, ResultTools.propagate(LayoutConstraints.create(200))), new Size(200, 24),
            [new Cluster(ResultTools.propagate(TextRange.create(0, 2)), "——", "k", 32)], [
                new GlyphRun(ResultTools.propagate(TextRange.create(0, 2)), "k", [ResultTools.propagate(Glyph.create(42, ResultTools.propagate(TextRange.create(0, 2)), 32))], 32)
            ],
            [PreparedParagraphJfTestSupport.line(ResultTools.propagate(TextRange.create(0, 2)), new IntRange(0, 0), 32)], null, new LayoutPresentationDecisions(null, null, null, null, null, null, [
                new ShapingDecisionInfo(ResultTools.propagate(TextRange.create(0, 2)), "——", "——", "k", 1, 32, "test", "DashRule", null, null, "NotoSansCJK", null, "zh",
                    "DashTwoEmLigature")
            ]));
        final json = PreparedParagraphFns.toPreparedParagraphJson(r, true);
        TracedAssertions.assertTrue(json.indexOf("\"glyphIds\":\"42\"") >= 0);
        TracedAssertions.assertTrue(json.indexOf("\"shapingLanguage\":\"zh\"") >= 0);
        TracedAssertions.assertTrue(json.indexOf("\"resolvedFace\":\"NotoSansCJK\"") >= 0);
    
        return Ok(true);
    }

    @:test public static function ecmaJsonNumberEdgeCases():Void {
        final t = new TestTraceRecorder("PreparedParagraphJfTest");
        t.section("ecmaJsonNumberEdgeCases");
        TracedAssertions.assertTrue(PlanJsonNumber.ecmaJsonNumber(TestHelpers.f32Bits(1)).length > 0);
        TracedAssertions.assertTrue(PlanJsonNumber.ecmaJsonNumber(TestHelpers.f32Bits(0x007FFFFF)).length > 0);
        TracedAssertions.assertEqualsString("8.999999688540309e-17", PlanJsonNumber.ecmaJsonNumber(TestHelpers.f32Literal(9.000000000000001e-17)));
        for (i in 1...2001) {
            PlanJsonNumber.ecmaJsonNumber(TestHelpers.f32Literal(i * 1e-17));
            PlanJsonNumber.ecmaJsonNumber(TestHelpers.f32Literal(i * 1e-15));
            PlanJsonNumber.ecmaJsonNumber(TestHelpers.f32Literal(i * 1e-20));
        }
        for (shift in 1...61) {
            final v = TestHelpers.f32Literal(Math.pow(2, shift));
            TracedAssertions.assertTrue(PlanJsonNumber.ecmaJsonNumber(v).length > 0);
            TracedAssertions.assertTrue(PlanJsonNumber.ecmaJsonNumber(-v).length > 0);
            final inv = TestHelpers.f32Literal(1.0 / v);
            TracedAssertions.assertTrue(PlanJsonNumber.ecmaJsonNumber(inv).length > 0);
            TracedAssertions.assertTrue(PlanJsonNumber.ecmaJsonNumber(-inv).length > 0);
        }
        final edgeValues = [
            0.9999999999999999,
            0.09999999999999999,
            0.009999999999999999,
            9.999999999999999e-5,
            1.9999999999999998e-4,
            9.999999999999999e20,
            1.9999999999999999e20,
            1e-300,
            1e300,
            1.401298464324817e-45,
            3.4028234663852886e38,
            1.0e-302,
            5.960464477539063e-8,
            2.9802322387695312e-8
        ];
        for (raw in edgeValues) {
            final v = TestHelpers.f32Literal(raw);
            TracedAssertions.assertTrue(PlanJsonNumber.ecmaJsonNumber(v).length > 0);
            TracedAssertions.assertTrue(PlanJsonNumber.ecmaJsonNumber(-v).length > 0);
        }
    }

    @:test public static function inlineBoxEdgesAndEmphasisDotsFilter():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PreparedParagraphJfTest");
        t.section("inlineBoxEdgesAndEmphasisDotsFilter");
        final c = new TiqianTextContent("甲乙");
        final cs = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "甲", "k", 16),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "乙", "k", 16)
        ];
        final presentation = new LayoutPresentationDecisions(null, null, null, null, null, null, null, null, [
            new DecorationDecisionInfo(ResultTools.propagate(TextRange.create(0, 1)), "甲", "Emphasis", false, "test", null, null, 4),
            new DecorationDecisionInfo(ResultTools.propagate(TextRange.create(0, 1)), "甲", "ProperNoun", true, "test", null, null, 4),
            new DecorationDecisionInfo(ResultTools.propagate(TextRange.create(0, 1)), "甲", "Emphasis", true, "test", null, null, 0),
            new DecorationDecisionInfo(ResultTools.propagate(TextRange.create(0, 1)), "甲", "Emphasis", true, "test", 8, 20, 4)
        ]);
        final r = new LayoutResult(new LayoutInput(c, null, null, ResultTools.propagate(LayoutConstraints.create(200)), null, null, null, [
            new InlineBoxSpan(ResultTools.propagate(TextRange.create(0, 1)), 4, 0),
            new InlineBoxSpan(ResultTools.propagate(TextRange.create(1, 2)), 0, 6)
        ]), new Size(200, 24), cs, [
            new GlyphRun(ResultTools.propagate(TextRange.create(0, 2)), "k", [ResultTools.propagate(Glyph.create(1, ResultTools.propagate(TextRange.create(0, 1)), 16)), ResultTools.propagate(Glyph.create(2, ResultTools.propagate(TextRange.create(1, 2)), 16))], 32)
        ],
            [PreparedParagraphJfTestSupport.line(ResultTools.propagate(TextRange.create(0, 2)), new IntRange(0, 1), 32)], null, presentation);
        final json = PreparedParagraphFns.toPreparedParagraphJson(r, true);
        TracedAssertions.assertTrue(json.indexOf("\"inlineStart\":4") >= 0);
        TracedAssertions.assertTrue(json.indexOf("\"inlineEnd\":6") >= 0);
        TracedAssertions.assertTrue(json.indexOf("\"emphasisDots\":") >= 0);
    
        return Ok(true);
    }

    @:test public static function styleAtAndStyleDeltasInPreparedParagraphJson():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PreparedParagraphJfTest");
        t.section("styleAtAndStyleDeltasInPreparedParagraphJson");
        final content = new TiqianTextContent("甲乙丙丁戊己", [
            new TextSpan(ResultTools.propagate(TextRange.create(1, 3)), new TextStyle(null, 20, null, 700, true)),
            new TextSpan(ResultTools.propagate(TextRange.create(2, 4)), new TextStyle(null, 16, null, 700, false)),
            new TextSpan(ResultTools.propagate(TextRange.create(4, 5)), new TextStyle(null, 16, null, 400, true))
        ]);
        final texts = ["甲", "乙", "丙", "丁", "戊", "己"];
        final clusters = [
            for (i in 0...6)
                new Cluster(ResultTools.propagate(TextRange.create(i, i + 1)), texts[i], "k", i == 1 ? 20 : 16)
        ];
        final glyphs = [for (i in 0...6) ResultTools.propagate(Glyph.create(i + 1, ResultTools.propagate(TextRange.create(i, i + 1)), i == 1 ? 20 : 16))];
        final r = new LayoutResult(new LayoutInput(content, new TextStyle(), null, ResultTools.propagate(LayoutConstraints.create(200))), new Size(200, 24), clusters,
            [new GlyphRun(ResultTools.propagate(TextRange.create(0, 6)), "k", glyphs, 100, ["liga", "dlig"])], [
                PreparedParagraphJfTestSupport.line(ResultTools.propagate(TextRange.create(0, 6)), new IntRange(0, 5), 100)
            ], null, new LayoutPresentationDecisions());
        final json = PreparedParagraphFns.toPreparedParagraphJson(r, true);
        TracedAssertions.assertTrue(json.indexOf("\"openTypeFeatures\":[\"liga\",\"dlig\"]") >= 0);
        TracedAssertions.assertTrue(json.indexOf("\"fontSize\":20") >= 0);
        TracedAssertions.assertTrue(json.indexOf("\"fontWeight\":700") >= 0);
        TracedAssertions.assertTrue(json.indexOf("\"italic\":true") >= 0);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("PreparedParagraphJfTest");
    }
}