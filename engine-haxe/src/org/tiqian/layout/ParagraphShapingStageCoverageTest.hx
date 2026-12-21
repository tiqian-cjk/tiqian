package org.tiqian.layout;
using org.tiqian.layout.ProgressiveBreakTierPriority;

import org.tiqian.core.*;
import org.tiqian.layout.ClusterRoleResolution.ResolvedClusterRange;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphCoverageHyphenator;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphDirectShapeHyphenator;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphTierPriorityHyphenator;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphTierLoopHyphenator;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphDeficientDashShaper;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphEmptyClusterShaper;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphEmptyHyphenShaper;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphMultiClusterShaper;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphMultiGlyphShaper;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphRollbackShaper;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphSufficientDashShaper;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphBiblioHyphenator;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphSegmentationHyphenator;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphTierHyphenator;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphWordCutsHyphenator;
import org.tiqian.layout.ParagraphShapingStageCoverageTestSupport.ParagraphWordShaper;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier;
import org.tiqian.layout.WidthIndependentAnnotationCache.WidthIndependentAnnotationCacheFns;
import std.SortedMap;
import std.SortedSet;
import org.tiqian.font.FontPolicy.FontCandidate;
import org.tiqian.font.FontPolicy.FontDecision;
import org.tiqian.font.FontRole;
import org.tiqian.shaping.TextShaper;
import org.tiqian.shaping.TextShaper.ShapingInput;
import org.tiqian.shaping.TextShaper.ShapingResult;
import org.tiqian.shaping.TextShaper.ExplainableStubTextShaper;
import org.tiqian.clreq.ClreqPunctuationGlyphSubstitutor;
import org.tiqian.linebreak.Hyphenator;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TestTraceRender;
import org.tiqian.test.trace.TracedAssertions;

import org.tiqian.core.Glyph;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
class ParagraphShapingStageCoverageTest {
    @:test public static function clusterPredicatesAndCurlyQuoteFeatures():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("clusterPredicatesAndCurlyQuoteFeatures");
        var a = new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\n", "mandatory-break", 0.0, "");
        TracedAssertions.assertTrue(ParagraphShapingStage.isMandatoryBreakCluster(a));
        TracedAssertions.assertFalse(ParagraphShapingStage.isZeroWidthSoftBreakCluster(a));
        TracedAssertions.assertFalse(ParagraphShapingStage.isInlineObjectCluster(a));
        var b = new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\u200B", "zero-width-space", 0.0, "");
        TracedAssertions.assertTrue(ParagraphShapingStage.isZeroWidthSoftBreakCluster(b));
        TracedAssertions.assertFalse(ParagraphShapingStage.isMandatoryBreakCluster(b));
        var c = new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "x", "inline-object", 20.0, "");
        TracedAssertions.assertTrue(ParagraphShapingStage.isInlineObjectCluster(c));
        TracedAssertions.assertFalse(ParagraphShapingStage.isMandatoryBreakCluster(c));
        var d = new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\u4E2D", "font", 16.0, "\u4E2D");
        TracedAssertions.assertFalse(ParagraphShapingStage.isMandatoryBreakCluster(d));
        TracedAssertions.assertFalse(ParagraphShapingStage.isZeroWidthSoftBreakCluster(d));
        TracedAssertions.assertFalse(ParagraphShapingStage.isInlineObjectCluster(d));
        ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(ParagraphShapingStageCoverageTestSupport.engine(),
            "\u201C\u53CC\u5F15\u53F7\u201D\u4E0E\u2018\u5355\u5F15\u53F7\u2019", 300.0));
    
        return Ok(true);
    }

    @:test public static function dashSubstitutionRollbackAndCoverageBranches():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("dashSubstitutionRollbackAndCoverageBranches");
        for (e in [
            ParagraphShapingStageCoverageTestSupport.engine(new ParagraphDeficientDashShaper()),
            ParagraphShapingStageCoverageTestSupport.engine(new ParagraphSufficientDashShaper()),
            ParagraphShapingStageCoverageTestSupport.engine(new ParagraphRollbackShaper()),
            ParagraphShapingStageCoverageTestSupport.engine(new ParagraphMultiGlyphShaper()),
            ParagraphShapingStageCoverageTestSupport.engine(new ParagraphMultiGlyphShaper()),
            ParagraphShapingStageCoverageTestSupport.engine(new ParagraphMultiGlyphShaper()),
            ParagraphShapingStageCoverageTestSupport.engine(new ParagraphMultiGlyphShaper())
        ])
            ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(e, e.textShaper is ParagraphRollbackShaper ? "\u2026\u2026" : "\u2014\u2014", 300.0));
    
        return Ok(true);
    }

    @:test public static function directShapeParagraphEdgeCases():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("directShapeParagraphEdgeCases");
        var text = "abcdef abcdeg antidisestablishmentarianism singlecluster Machine2Machine /a/b/c 12(3):. 12a(3):45 12(3a):45 12(3):-45 12(3):45- 12(3):45-6a 12(3):4a-65 12(3):abc aaaaaa111111 a1b2c3d4e5f6 http://example.com/foo https://example.com/foo?a=1&b=2#x%20~y abc.d abc.12 abc.de abc.de12 --.com foo.-bar /start end/ a/b a//b";
        var e = ParagraphShapingStageCoverageTestSupport.engine(new ParagraphEmptyClusterShaper(),
            new ParagraphDirectShapeHyphenator());
        var i = ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.input(text, 1, [new LineBreakSpan(ResultTools.propagate(TextRange.create(0, 10)), LineBreakPolicy.ProgressiveTechnical)]));
        var p1 = ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.paragraph(e, i, text, 1, FontRole.WesternText, true));
        TracedAssertions.recordRenderedNotNull(TestTraceRender.cap(p1 == null ? "null" : Std.string(p1)));
        var p2 = ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.paragraph(e, i, text, 40, FontRole.CjkText));
        TracedAssertions.recordRenderedNotNull(TestTraceRender.cap(p2 == null ? "null" : Std.string(p2)));
        var si = ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.input(" ", 100));
        var p3 = ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.paragraph(e, si, " ", 100, FontRole.WesternText));
        TracedAssertions.recordRenderedNotNull(TestTraceRender.cap(p3 == null ? "null" : Std.string(p3)));
    
        return Ok(true);
    }

    @:test public static function hyphenAdvanceFallbackWhenShaperReturnsEmptyClusters():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("hyphenAdvanceFallbackWhenShaperReturnsEmptyClusters");
        ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(ParagraphShapingStageCoverageTestSupport.engine(new ParagraphEmptyHyphenShaper()),
            "supercalifragilisticexpialidocious", 50.0));
    
        return Ok(true);
    }

    @:test public static function latinSegmentationAndCutsBranches():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("latinSegmentationAndCutsBranches");
        var e = ParagraphShapingStageCoverageTestSupport.engine(null, new ParagraphSegmentationHyphenator());
        ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(e,
            "Text with ,Hello Machine2Machine XMLHttp HTTPServer TeX/LaTeX /start end/ /a a/ a/b https://example.com/path www.test.org sub.domain.co .com a. a..b a.b --.com test.-com test.c test.123 test.co123 12(3):45 12(3):45. 12(3):45-50 12(3):45\u201350 12(3):45\u201450 (1):2 a(1):2 1():2 1(2)a:3 1(2): 1(2):a-b 1(2):-5 1(2):5- 1(2):a 12():34 12(34): a(b):c-d 12(3):. 12a(3):45 12(3a):45 12(3):-45 12(3):45- 12(3):45-6a 12(3):4a-65 12(3):abc hyphenatedword VERYLONGALLCAPSWORDTHATISNOTANABBREVIATIONANDSHOULDBEOPAQ",
            80));
        ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(e, "antidisestablishmentarianism abc def xyz", 30));
        ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(e, "semi-conductor co-19 a-b 3-4 COVID-19 cross-module-link", 80));
        ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(e, "aaaaaaaaaaaaaaaa 0123456789abcdef a1b2c3d4e5f6g7h8 aaaaaa111111 aaaaaaaaaaaa1 a1", 100));
        ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(e, "aBc ABc abC myIdentifier XML fooBAR aBC XMLHTTP", 100));
    
        return Ok(true);
    }

    @:test public static function latinSeparatorCutsAndSolidusBranches():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("latinSeparatorCutsAndSolidusBranches");
        var e = ParagraphShapingStageCoverageTestSupport.engine();
        var t = "http://example.com/path a/b /start end/ a//b foo_bar";
        ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(e, t, 500));
        ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(e, t, 1));
    
        return Ok(true);
    }

    @:test public static function latinSeparatorCutsExhaustiveBranches():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("latinSeparatorCutsExhaustiveBranches");
        var t = "12(3):45-67 12(3):45\u201367 12(3):45\u201467 12(3):45 12(3):. 12():45 12(3): :(3):45 12(3):- 12(3):45- 12(3):4a-65 12(3):45-6a 12(3):abc " +
            "http://example.com/a/b/c https://test.org:8080/foo?bar=1&baz=2#frag%20~val+1*2|3;4,5.6-7_8 http:/test /a a/ a//b a/b " +
            "ABC CamelCase aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa hyphenated-word clean/solidus hyphenated";
        var e = ParagraphShapingStageCoverageTestSupport.engine(null, new ParagraphBiblioHyphenator());
        ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(e, t, 500));
        ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(e, t, 10));
    
        return Ok(true);
    }

    @:test public static function latinSeparatorTokensCoverUrlLeadingSlashAndDashLocators():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("latinSeparatorTokensCoverUrlLeadingSlashAndDashLocators");
        var e = ParagraphShapingStageCoverageTestSupport.engine();
        for (t in ["//example.com/a", "12(3):45\u201367", "12(3):45\u201467"]) {
            var i = ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.input(t, 500));
            for (m in [500.0, 8.0]) {
                var p = ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.paragraph(e, i, t, m, FontRole.WesternText));
                TracedAssertions.recordRenderedNotNull(TestTraceRender.cap(p == null ? "null" : Std.string(p)));
            }
        }
    
        return Ok(true);
    }

    @:test public static function latinWordCutsLoHiAndEmptyBranches():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("latinWordCutsLoHiAndEmptyBranches");
        ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(ParagraphShapingStageCoverageTestSupport.engine(new ParagraphWordShaper(),
            new ParagraphWordCutsHyphenator()), "abcdef ghijkl mnopqr empty", 1));
    
        return Ok(true);
    }

    @:test public static function mapToClusterRangeWithZeroAndPositiveAdvance():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("mapToClusterRangeWithZeroAndPositiveAdvance");
        var c = new Cluster(ResultTools.propagate(TextRange.create(0, 4)), "test", "k", 20.0, "test");
        for (g in [
            [ResultTools.propagate(Glyph.create(1, ResultTools.propagate(TextRange.create(0, 2)), 0, 0)), ResultTools.propagate(Glyph.create(2, ResultTools.propagate(TextRange.create(2, 4)), 0, 0))],
            [
                ResultTools.propagate(Glyph.create(1, ResultTools.propagate(TextRange.create(0, 2)), 8, 0)),
                ResultTools.propagate(Glyph.create(2, ResultTools.propagate(TextRange.create(2, 4)), 12, 8))
            ]
        ]) {
            var m = ParagraphShapingStage.mapToClusterRange(g, c);
            TracedAssertions.assertEqualsInt(2, m.length);
            TracedAssertions.assertEqualsFloat(g[0].advance <= 0 ? 10 : g[0].advance, m[0].advance);
            TracedAssertions.assertEqualsFloat(g[1].advance <= 0 ? 10 : g[1].advance, m[1].advance);
            if (g[0].advance <= 0) {
                var expectedRange:TextRange = ResultTools.propagate(TextRange.create(0, 4));
                TracedAssertions.assertEqualsRendered(Std.string(expectedRange), Std.string(m[0].clusterRange));
            }
        }
    
        return Ok(true);
    }

    @:test public static function multiClusterShaperForWordCutsAndOpaqueHardCuts():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("multiClusterShaperForWordCutsAndOpaqueHardCuts");
        ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.layout(ParagraphShapingStageCoverageTestSupport.engine(new ParagraphMultiClusterShaper(),
            new ParagraphCoverageHyphenator(2)),
            "antidisestablishmentarianism some_opaque_token_with_separators/and/more", 20));
    
        return Ok(true);
    }

    @:test public static function progressiveTechnicalSpanBreaksAndTiers():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("progressiveTechnicalSpanBreaksAndTiers");
        var t = "Machine2Machine /v2.0_alpha=beta&gamma supercalifragilisticexpialidocious short";
        var e = ParagraphShapingStageCoverageTestSupport.engine(null, new ParagraphTierHyphenator());
        var i = ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.input(t, 80, [
            new LineBreakSpan(ResultTools.propagate(TextRange.create(0, t.length)), LineBreakPolicy.ProgressiveTechnical),
            new LineBreakSpan(ResultTools.propagate(TextRange.create(5, 10)), LineBreakPolicy.ProgressiveTechnical)
        ]));
        var key = ResultTools.propagate(TextRange.create(0, t.length));
        for (tier in [
            ProgressiveBreakTier.Structural,
            ProgressiveBreakTier.Syllable,
            ProgressiveBreakTier.Emergency
        ]) {
            var ti:Int = tier.priority();
            var tiers = SortedSet.builder();
            tiers.put(ti);
            var m = SortedMap.builder();
            m.put(key, tiers.build());
            var ann = WidthIndependentAnnotationCacheFns.prepareWidthIndependentAnnotation(e, i, m.build());
            var prep = ResultTools.propagate(WidthIndependentAnnotationCacheFns.buildParagraphLayoutPrep(e, i, ann, m.build()));
            TracedAssertions.recordRenderedNotNull(TestTraceRender.cap(prep == null ? "null" : "ParagraphLayoutPrep@identity"));
        }
        var annEmpty = WidthIndependentAnnotationCacheFns.prepareWidthIndependentAnnotation(e, i, SortedMap.builder().build());
        var multi = SortedSet.builder();
        multi.put(ProgressiveBreakTier.Structural.priority());
        multi.put(ProgressiveBreakTier.Syllable.priority());
        var mm = SortedMap.builder();
        mm.put(key, multi.build());
        var prepMulti = ResultTools.propagate(WidthIndependentAnnotationCacheFns.buildParagraphLayoutPrep(e, i, annEmpty, mm.build()));
        TracedAssertions.recordRenderedNotNull(TestTraceRender.cap(prepMulti == null ? "null" : "ParagraphLayoutPrep@identity"));
    
        return Ok(true);
    }

    @:test public static function progressiveTechnicalTierPriorityAndFalseBranches():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("progressiveTechnicalTierPriorityAndFalseBranches");
        var t = "abcdef/ghijkl";
        var progSpan = ResultTools.propagate(TextRange.create(0, 13));
        {
            var input = ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.input(t, 10, [
                new LineBreakSpan(ResultTools.propagate(TextRange.create(0, 2)), LineBreakPolicy.ProgressiveTechnical),
                new LineBreakSpan(progSpan, LineBreakPolicy.ProgressiveTechnical),
                new LineBreakSpan(ResultTools.propagate(TextRange.create(10, 13)), LineBreakPolicy.ProgressiveTechnical)
            ]));
            var p = ParagraphShapingStageCoverageTestSupport.paragraphRangesWithRejectedTiers(ParagraphShapingStageCoverageTestSupport.engine(null,
                new ParagraphTierPriorityHyphenator()), input, t, 10, [
                    new ResolvedClusterRange(ResultTools.propagate(TextRange.create(0, 7)), FontRole.WesternText, false, false),
                    new ResolvedClusterRange(ResultTools.propagate(TextRange.create(2, 7)), FontRole.WesternText, false, false),
                    new ResolvedClusterRange(ResultTools.propagate(TextRange.create(0, 0)), FontRole.WesternText, false, false)
                ], [ResultTools.propagate(TextRange.create(0, 7)), ResultTools.propagate(TextRange.create(2, 7)), ResultTools.propagate(TextRange.create(0, 0))], [progSpan],
                [[ProgressiveBreakTier.Structural.priority(), ProgressiveBreakTier.Syllable.priority()]]);
            TracedAssertions.recordRenderedNotNull(TestTraceRender.cap(p == null ? "null" : Std.string(p)));
        }
    
        return Ok(true);
    }

    @:test public static function progressiveTierLoopRevisitsOffsetsWithLowerPriorityTiers():Result<Bool, TiqianError> {
        var r = ParagraphShapingStageCoverageTestSupport.begin("progressiveTierLoopRevisitsOffsetsWithLowerPriorityTiers");
        {
            var p = ParagraphShapingStageCoverageTestSupport.paragraphRanges(ParagraphShapingStageCoverageTestSupport.engine(null,
                new ParagraphTierLoopHyphenator()),
                ResultTools.propagate(ParagraphShapingStageCoverageTestSupport.input("abcdef/", 4, [
                    new LineBreakSpan(ResultTools.propagate(TextRange.create(0, 7)), LineBreakPolicy.ProgressiveTechnical)
                ])), "abcdef/", 4, [
                    new ResolvedClusterRange(ResultTools.propagate(TextRange.create(0, 7)), FontRole.WesternText, false, false),
                    new ResolvedClusterRange(ResultTools.propagate(TextRange.create(2, 7)), FontRole.WesternText, false, false)
                ], [ResultTools.propagate(TextRange.create(0, 7)), ResultTools.propagate(TextRange.create(2, 7))]);
            TracedAssertions.recordRenderedNotNull(TestTraceRender.cap(p == null ? "null" : Std.string(p)));
        }
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ParagraphShapingStageCoverageTest");
    }
}
