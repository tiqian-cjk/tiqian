package org.tiqian.layout;
import org.tiqian.core.Cluster;
import org.tiqian.core.EastAsianSpacingEdges;
import org.tiqian.core.IntRange;
import org.tiqian.core.TextRange;
import org.tiqian.core.InlineObjectPreferredStretch;
import org.tiqian.core.InlineObjectPreferredStretchKind;
import std.SortedSet;
import std.SortedMap;
import org.tiqian.core.UnicodeEastAsianSpacing;
import org.tiqian.font.FontRole;
import org.tiqian.layout.PunctuationModel.GlueKind;
import org.tiqian.layout.Justifier.JustificationPlan;
import org.tiqian.layout.Justifier.JustificationOpportunity;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TestTraceRender;
import org.tiqian.test.trace.TracedAssertions;

import org.tiqian.core.TiqianError;
import std.Result;
class JustifierTestSupport {
    public static var em:Float = 16.0;

    public static function cjk(at:Int):Result<Cluster, TiqianError> {
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(at, at + 1)), "\u4E2D", "cjk", em));
    }

    public static function space(at:Int):Result<Cluster, TiqianError> {
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(at, at + 1)), " ", "latin", 0.25 * em));
    }

    public static function latin(at:Int, w:Float):Result<Cluster, TiqianError> {
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(at, at + 2)), "Hi", "latin", w));
    }

    public static function slashLatin(at:Int, w:Float):Result<Cluster, TiqianError> {
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(at, at + 3)), "/Hi", "latin", w));
    }

    public static function punctuation(at:Int, ?text:String):Result<Cluster, TiqianError> {
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(at, at + 1)), text == null ? "\uFF08" : text, "cjk", em));
    }

    public static function westernBracket(at:Int, text:String):Result<Cluster, TiqianError> {
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(at, at + 1)), text, "latin", 0.5 * em));
    }

    public static function inlineObject(at:Int, text:String):Result<Cluster, TiqianError> {
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(at, at + text.length)), text, "inline-object", 2.0 * em, ""));
    }

    public static function spacingEdges(clusters:Array<Cluster>):Result<Array<EastAsianSpacingEdges>, TiqianError> {
        var a:Array<EastAsianSpacingEdges> = [];
        var i = 0;
        while (i < clusters.length) {
            a.push(ResultTools.propagate(UnicodeEastAsianSpacing.resolvedEdges(clusters[i].text, "zh-Hans")));
            i++;
        }
        return Ok(a);
    }

    public static function natural(c:Array<Cluster>):Float {
        var n = 0.0;
        var i = 0;
        while (i < c.length) {
            n += c[i].advance;
            i++;
        }
        return n;
    }

    public static function renderTargetIndexes(plan:JustificationPlan, kind:GlueKind):String {
        var s = "[";
        var first = true;
        var i = 0;
        while (i < plan.allocations.length) {
            var a = plan.allocations[i];
            if (a.kind == kind) {
                if (!first)
                    s += ", ";
                s += a.targetClusterIndex;
                first = false;
            }
            i++;
        }
        return s + "]";
    }

    public static function renderKinds(plan:JustificationPlan):String {
        var s = "[";
        var i = 0;
        while (i < plan.allocations.length) {
            if (i > 0)
                s += ", ";
            s += Std.string(plan.allocations[i].kind);
            i++;
        }
        return s + "]";
    }

    public static function renderDeltas(plan:JustificationPlan):String {
        var s = "[";
        var i = 0;
        while (i < plan.allocations.length) {
            if (i > 0)
                s += ", ";
            s += org.tiqian.test.trace.TestTraceRender.renderFloat(plan.allocations[i].delta);
            i++;
        }
        return s + "]";
    }

    public static function setInts(values:Array<Int>):SortedSet<Int> {
        var b = std.SortedSet.builder();
        var i = 0;
        while (i < values.length) {
            b.put(values[i]);
            i++;
        }
        return b.build();
    }

    public static function roles(n:Int, role:FontRole):Array<FontRole> {
        var a:Array<FontRole> = [];
        var i = 0;
        while (i < n) {
            a.push(role);
            i++;
        }
        return a;
    }
}

class JustifierTest {
    @:test public static function westernDominantLineDoesNotStretchAroundCjkPunctuation():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("westernDominantLineDoesNotStretchAroundCjkPunctuation");
        final clusters:Array<Cluster> = [
            ResultTools.propagate(JustifierTestSupport.latin(0, 3.0 * JustifierTestSupport.em)),
            ResultTools.propagate(JustifierTestSupport.punctuation(2)),
            ResultTools.propagate(JustifierTestSupport.latin(3, 3.0 * JustifierTestSupport.em)),
            ResultTools.propagate(JustifierTestSupport.punctuation(5, "\uFF09")),
            ResultTools.propagate(JustifierTestSupport.punctuation(6, "\u3001")),
            ResultTools.propagate(JustifierTestSupport.latin(7, 3.0 * JustifierTestSupport.em)),
        ];
        final roles:Array<FontRole> = [
            FontRole.WesternText,
            FontRole.CjkPunctuation,
            FontRole.WesternText,
            FontRole.CjkPunctuation,
            FontRole.CjkPunctuation,
            FontRole.WesternText,
        ];
        var natural = 0.0;
        var ni = 0;
        while (ni < clusters.length) {
            natural += clusters[ni].advance;
            ni++;
        }
        final plan = ResultTools.propagate(new Justifier().justify(clusters, roles, ResultTools.propagate(JustifierTestSupport.spacingEdges(clusters)), new IntRange(0, clusters.length - 1),
            natural + 2.0 * JustifierTestSupport.em, JustifierTestSupport.em, false, null, true, 0.25 * JustifierTestSupport.em, 0.5 * JustifierTestSupport.em));
        var noneCjkInterChar = true;
        var ai = 0;
        while (ai < plan.allocations.length) {
            if (plan.allocations[ai].kind == GlueKind.CjkInterChar) {
                noneCjkInterChar = false;
                break;
            }
            ai++;
        }
        TracedAssertions.assertTrue(noneCjkInterChar);
        TracedAssertions.assertEqualsFloatTolerance(2.0 * JustifierTestSupport.em, plan.unfilledDeficit, 0.001);
        TracedAssertions.assertEqualsString("WesternDominantLineNaturalSpacing", plan.fallbackReason);
    
        return Ok(true);
    }

    @:test public static function explicitInlineObjectBoundariesShareUniformStretchOnFormulaOnlyLine():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("explicitInlineObjectBoundariesShareUniformStretchOnFormulaOnlyLine");
        var S = JustifierTestSupport;
        var c = [ResultTools.propagate(S.inlineObject(0, "a+")), ResultTools.propagate(S.inlineObject(2, "b=")), ResultTools.propagate(S.inlineObject(4, "c"))];
        var b = SortedSet.builder();
        b.put(0);
        b.put(1);
        var p = ResultTools.propagate(new Justifier().justify(c, [FontRole.Unknown, FontRole.Unknown, FontRole.Unknown], ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 2), S.natural(c) + S.em,
            S.em, false, null, true, .25, .5, null, null, null, null, null, null, b.build()));
        TracedAssertions.assertEqualsFloatTolerance(0, p.unfilledDeficit, .001);
        TracedAssertions.assertEqualsRendered("[0, 1]", S.renderTargetIndexes(p, GlueKind.InlineObjectBoundary));
        TracedAssertions.assertTrue(p.allocations.length == 2);
        TracedAssertions.assertEqualsFloatTolerance(8, p.allocations[0].delta, .001);
        TracedAssertions.assertEqualsFloatTolerance(8, p.allocations[1].delta, .001);
    
        return Ok(true);
    }

    @:test public static function formulaBoundariesStretchPunctuationThenRelationsThenBinaryOperators():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("formulaBoundariesStretchPunctuationThenRelationsThenBinaryOperators");
        var S = JustifierTestSupport;
        var c = [
            ResultTools.propagate(S.inlineObject(0, "a")),
            ResultTools.propagate(S.inlineObject(1, ",")),
            ResultTools.propagate(S.inlineObject(2, "b")),
            ResultTools.propagate(S.inlineObject(3, "=")),
            ResultTools.propagate(S.inlineObject(4, "c")),
            ResultTools.propagate(S.inlineObject(5, "+")),
            ResultTools.propagate(S.inlineObject(6, "d"))
        ];
        var b = SortedMap.builder();
        b.put(1, ResultTools.propagate(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing, 1, 8)));
        b.put(2, ResultTools.propagate(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.Relation, 2, 8)));
        b.put(3, ResultTools.propagate(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.Relation, 2, 8)));
        b.put(4, ResultTools.propagate(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.BinaryOperator, 3, 8)));
        b.put(5, ResultTools.propagate(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.BinaryOperator, 3, 8)));
        var p = ResultTools.propagate(new Justifier().justify(c, S.roles(7, FontRole.Unknown), ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 6), S.natural(c) + 24, S.em, false, null, true,
            .25, .5, null, null, null, null, null, null, null, b.build()));
        TracedAssertions.assertEqualsRendered("[InlineObjectPunctuationTrailing, InlineObjectRelation, InlineObjectRelation, InlineObjectBinaryOperator, InlineObjectBinaryOperator]",
            S.renderKinds(p));
        TracedAssertions.assertEqualsRendered("[7, 6, 6, 2.500000, 2.500000]", S.renderDeltas(p));
        var i = 0;
        while (i < 3) {
            TracedAssertions.assertEqualsFloatTolerance(8, p.allocations[i].delta + ((i == 0) ? 1 : 2), .001);
            i++;
        }
        TracedAssertions.assertEqualsFloatTolerance(p.allocations[1].delta, p.allocations[2].delta, .001,
            "both relation sides must stretch by exactly the same amount");
        TracedAssertions.assertEqualsFloat(0, p.unfilledDeficit);
        var q = ResultTools.propagate(new Justifier().justify(c, S.roles(7, FontRole.Unknown), ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 6), S.natural(c) + 34, S.em, false, null, true,
            .25, .5, null, null, null, null, null, null, S.setInts([1, 2, 3, 4, 5]), b.build()));
        var sum = 0.0;
        i = 0;
        while (i < 5) {
            sum += q.allocations[i].delta;
            i++;
        }
        TracedAssertions.assertEqualsFloat(29, sum);
        var u:Array<Int> = [];
        i = 0;
        while (i < q.allocations.length) {
            if (q.allocations[i].kind == GlueKind.InlineObjectBoundary)
                u.push(q.allocations[i].targetClusterIndex);
            i++;
        }
        TracedAssertions.assertEqualsIntSetUnordered([1, 2, 3, 4, 5], u);
        i = 0;
        while (i < u.length) {
            TracedAssertions.assertEqualsFloatTolerance(1, q.allocations[5 + i].delta, .001);
            i++;
        }
        var widths = [1, 2, 2, 3, 3];
        i = 0;
        while (i < 5) {
            var total = 0.0;
            var j = 0;
            while (j < q.allocations.length) {
                if (q.allocations[j].targetClusterIndex == p.allocations[i].targetClusterIndex)
                    total += q.allocations[j].delta;
                j++;
            }
            TracedAssertions.assertEqualsFloatTolerance(9, widths[i] + total, .001);
            i++;
        }
        TracedAssertions.assertEqualsFloat(0, q.unfilledDeficit);
    
        return Ok(true);
    }

    @:test public static function mixedCjkLineStillStretchesPunctuationWesternBoundary():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("mixedCjkLineStillStretchesPunctuationWesternBoundary");
        var S = JustifierTestSupport;
        var c = [ResultTools.propagate(S.latin(0, 2 * S.em)), ResultTools.propagate(S.punctuation(2)), ResultTools.propagate(S.cjk(3))];
        var p = ResultTools.propagate(new Justifier().justify(c, [FontRole.WesternText, FontRole.CjkPunctuation, FontRole.CjkText], ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 2),
            S.natural(c) + .5 * S.em, S.em, false, null, true, .25, .5));
        var has = false;
        var i = 0;
        while (i < p.allocations.length) {
            if (p.allocations[i].kind == GlueKind.CjkInterChar && p.allocations[i].targetClusterIndex == 0)
                has = true;
            i++;
        }
        TracedAssertions.assertTrue(has, "mixed CJK lines retain punctuation-western tier-3 tracking");
        TracedAssertions.assertEqualsFloat(0, p.unfilledDeficit);
        final fallbackReason = p.fallbackReason;
        TracedAssertions.assertEqualsRendered("-", fallbackReason == null ? "-" : fallbackReason);
    
        return Ok(true);
    }

    @:test public static function typedSinoWesternSpaceStretchesInTierTwo():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("typedSinoWesternSpaceStretchesInTierTwo");
        var S = JustifierTestSupport;
        var c = [ResultTools.propagate(S.cjk(0)), ResultTools.propagate(S.space(1)), ResultTools.propagate(S.latin(2, 2 * S.em))];
        var p = ResultTools.propagate(new Justifier().justify(c, [FontRole.CjkText, FontRole.WesternText, FontRole.WesternText], ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 2),
            S.natural(c) + .2 * S.em, S.em, false, null, true, .25, .5));
        TracedAssertions.assertEqualsFloat(0, p.unfilledDeficit);
        var a = p.allocations[0];
        TracedAssertions.assertEquals(1, a.targetClusterIndex);
        TracedAssertions.assertEqualsRendered("CjkLatinSpace", Std.string(a.kind));
        TracedAssertions.assertEqualsFloatTolerance(.2 * S.em, a.delta, .001);
    
        return Ok(true);
    }

    @:test public static function typedSinoWesternSpaceIsCappedAtHalfEm():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("typedSinoWesternSpaceIsCappedAtHalfEm");
        var S = JustifierTestSupport;
        var c = [ResultTools.propagate(S.cjk(0)), ResultTools.propagate(S.space(1)), ResultTools.propagate(S.latin(2, 2 * S.em)), ResultTools.propagate(S.cjk(3)), ResultTools.propagate(S.cjk(4))];
        var p = ResultTools.propagate(new Justifier().justify(c, [
            FontRole.CjkText,
            FontRole.WesternText,
            FontRole.WesternText,
            FontRole.CjkText,
            FontRole.CjkText
        ], ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 4),
            S.natural(c) + 2 * S.em, S.em, false, null, true, .25, .5));
        var sinoIdx:Array<Int> = [];
        var si = 0;
        while (si < p.allocations.length) {
            if (p.allocations[si].kind == GlueKind.CjkLatinSpace)
                sinoIdx.push(p.allocations[si].targetClusterIndex);
            si++;
        }
        TracedAssertions.assertEqualsIntSetUnordered([1, 2], sinoIdx);
        si = 0;
        while (si < p.allocations.length) {
            if (p.allocations[si].kind == GlueKind.CjkLatinSpace)
                TracedAssertions.assertEqualsFloatTolerance(.25 * S.em, p.allocations[si].delta, .001);
            si++;
        }
        var uniformCount = 0;
        var ui = 0;
        while (ui < p.allocations.length) {
            if (p.allocations[ui].kind == GlueKind.CjkInterChar)
                uniformCount++;
            ui++;
        }
        TracedAssertions.assertEquals(3, uniformCount);
        var uniformIdx:Array<Int> = [];
        ui = 0;
        while (ui < p.allocations.length) {
            if (p.allocations[ui].kind == GlueKind.CjkInterChar)
                uniformIdx.push(p.allocations[ui].targetClusterIndex);
            ui++;
        }
        TracedAssertions.assertEqualsIntSetUnordered([1, 2, 3], uniformIdx);
        ui = 0;
        while (ui < p.allocations.length) {
            if (p.allocations[ui].kind == GlueKind.CjkInterChar)
                TracedAssertions.assertEqualsFloatTolerance(.5 * S.em, p.allocations[ui].delta, .001);
            ui++;
        }
        TracedAssertions.assertEqualsFloat(0, p.unfilledDeficit);
    
        return Ok(true);
    }

    @:test public static function finalUniformSpacingIncludesWordAndSinoWesternGapsOnceEach():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("finalUniformSpacingIncludesWordAndSinoWesternGapsOnceEach");
        var S = JustifierTestSupport;
        var c = [
            ResultTools.propagate(S.cjk(0)),
            ResultTools.propagate(S.latin(1, 2 * S.em)),
            ResultTools.propagate(S.space(3)),
            ResultTools.propagate(S.latin(4, 2 * S.em)),
            ResultTools.propagate(S.cjk(6)),
            ResultTools.propagate(S.cjk(7))
        ];
        var p = ResultTools.propagate(new Justifier().justify(c, [
            FontRole.CjkText,
            FontRole.WesternText,
            FontRole.WesternText,
            FontRole.WesternText,
            FontRole.CjkText,
            FontRole.CjkText
        ], ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 5),
            S.natural(c) + 2.25 * S.em, S.em, false, null, true, .25, .5));
        var a:Array<Int> = [];
        var i = 0;
        while (i < p.allocations.length) {
            if (p.allocations[i].kind == GlueKind.WordSpace)
                a.push(p.allocations[i].targetClusterIndex);
            i++;
        }
        TracedAssertions.assertEqualsRendered("[2]", S.renderTargetIndexes(p, GlueKind.WordSpace));
        TracedAssertions.assertEqualsFloatTolerance(.25 * S.em, p.allocations[0].delta, .001);
        var s:Array<Int> = [];
        i = 0;
        while (i < p.allocations.length) {
            if (p.allocations[i].kind == GlueKind.CjkLatinSpace)
                s.push(p.allocations[i].targetClusterIndex);
            i++;
        }
        TracedAssertions.assertEqualsIntSetUnordered([0, 3], s);
        i = 0;
        while (i < s.length) {
            TracedAssertions.assertEqualsFloatTolerance(.25 * S.em, p.allocations[1 + i].delta, .001);
            i++;
        }
        var u:Array<Int> = [];
        i = 0;
        while (i < p.allocations.length) {
            if (p.allocations[i].kind == GlueKind.CjkInterChar)
                u.push(p.allocations[i].targetClusterIndex);
            i++;
        }
        TracedAssertions.assertEqualsRendered("[0, 3, 4, 2]", S.renderTargetIndexes(p, GlueKind.CjkInterChar));
        i = 0;
        while (i < u.length) {
            TracedAssertions.assertEqualsFloatTolerance(.375 * S.em, p.allocations[3 + i].delta, .001);
            i++;
        }
        TracedAssertions.assertEqualsFloat(0, p.unfilledDeficit);
    
        return Ok(true);
    }

    @:test public static function westernBracketsTouchingCjkShareTierThreeStretch():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("westernBracketsTouchingCjkShareTierThreeStretch");
        var S = JustifierTestSupport;
        var c = [ResultTools.propagate(S.cjk(0)), ResultTools.propagate(S.westernBracket(1, "(")), ResultTools.propagate(S.cjk(2)), ResultTools.propagate(S.westernBracket(3, ")")), ResultTools.propagate(S.cjk(4))];
        var b = SortedSet.builder();
        var i = 0;
        while (i < 4) {
            b.put(i);
            i++;
        }
        var p = ResultTools.propagate(new Justifier().justify(c, [
            FontRole.CjkText,
            FontRole.WesternText,
            FontRole.CjkText,
            FontRole.WesternText,
            FontRole.CjkText
        ], ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 4),
            S.natural(c) + S.em, S.em, false, null, true, .25, .5, null, null, b.build()));
        var a:Array<Int> = [];
        i = 0;
        while (i < p.allocations.length) {
            if (p.allocations[i].kind == GlueKind.CjkInterChar)
                a.push(p.allocations[i].targetClusterIndex);
            i++;
        }
        TracedAssertions.assertEqualsIntSetUnordered([0, 1, 2, 3], a);
        i = 0;
        while (i < a.length) {
            TracedAssertions.assertEqualsString("WesternBracketCjkInterChar", p.allocations[i].reason);
            TracedAssertions.assertEqualsFloatTolerance(.25 * S.em, p.allocations[i].delta, .001);
            i++;
        }
        TracedAssertions.assertEqualsFloat(0, p.unfilledDeficit);
    
        return Ok(true);
    }

    @:test public static function attachedReferenceUsesTheVirtualProseBoundaryForStretching():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("attachedReferenceUsesTheVirtualProseBoundaryForStretching");
        var S = JustifierTestSupport;
        var c = [
            ResultTools.propagate(S.cjk(0)),
            ResultTools.propagate(S.westernBracket(1, "[")),
            ResultTools.propagate(S.latin(2, S.em)),
            ResultTools.propagate(S.westernBracket(4, "]")),
            ResultTools.propagate(S.cjk(5))
        ];
        var b = SortedMap.builder();
        b.put(3, 0);
        var p = ResultTools.propagate(new Justifier().justify(c, [
            FontRole.CjkText,
            FontRole.WesternText,
            FontRole.WesternText,
            FontRole.WesternText,
            FontRole.CjkText
        ], ResultTools.propagate(S.spacingEdges(c)),
            new IntRange(0, 4), S.natural(c) + S.em, S.em, false, null, true, .25, .5, null, null, null, null, b.build()));
        TracedAssertions.assertEquals(3, p.allocations[0].targetClusterIndex);
        TracedAssertions.assertEqualsString("AttachedInlineVirtualInterChar", p.allocations[0].reason);
        TracedAssertions.assertEqualsFloatTolerance(S.em, p.allocations[0].delta, .001);
        var q = ResultTools.propagate(new Justifier().justify(c, [
            FontRole.CjkText,
            FontRole.WesternText,
            FontRole.WesternText,
            FontRole.WesternText,
            FontRole.CjkText
        ],
            ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 3), S.natural(c) - c[4].advance + S.em, S.em, false, null, true, .25, .5, null, null, null, null, b.build()));
        TracedAssertions.assertTrue(q.allocations.length == 0);
    
        return Ok(true);
    }

    @:test public static function inseparableNumberSymbolBoundaryNeverStretches():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("inseparableNumberSymbolBoundaryNeverStretches");
        var S = JustifierTestSupport;
        var c = [ResultTools.propagate(S.cjk(0)), ResultTools.propagate(S.latin(1, 2 * S.em)), ResultTools.propagate(S.punctuation(3, "%")), ResultTools.propagate(S.cjk(4)), ResultTools.propagate(S.cjk(5))];
        var b = SortedSet.builder();
        b.put(1);
        var p = ResultTools.propagate(new Justifier().justify(c, [
            FontRole.CjkText,
            FontRole.WesternText,
            FontRole.CjkPunctuation,
            FontRole.CjkText,
            FontRole.CjkText
        ], ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 4),
            S.natural(c) + S.em, S.em, false, null, true, .25, .5, null, b.build()));
        TracedAssertions.assertTrue(p.allocations.length > 0);
        var ok = true;
        var i = 0;
        while (i < p.allocations.length) {
            if (p.allocations[i].targetClusterIndex == 1
                && (p.allocations[i].kind == GlueKind.CjkLatinSpace || p.allocations[i].kind == GlueKind.CjkInterChar))
                ok = false;
            i++;
        }
        // The reference interpolates the List into the message, so the operand
        // is the list printed with ", " between elements, not the "," join the
        // Haxe/JS target gives a collection.
        final allocationParts:Array<String> = [];
        for (allocation in p.allocations)
            allocationParts.push(Std.string(allocation));
        TracedAssertions.assertTrue(ok, "50|% must stay closed: " + TestTraceRender.legacyListText(allocationParts));
        TracedAssertions.assertEqualsFloat(0, p.unfilledDeficit);
    
        return Ok(true);
    }

    @:test public static function fixedSinoWesternGapDoesNotJoinFinalUniformSpacing():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("fixedSinoWesternGapDoesNotJoinFinalUniformSpacing");
        var S = JustifierTestSupport;
        var c = [ResultTools.propagate(S.cjk(0)), ResultTools.propagate(S.latin(1, 2 * S.em)), ResultTools.propagate(S.cjk(3)), ResultTools.propagate(S.cjk(4))];
        var p = ResultTools.propagate(new Justifier().justify(c, [FontRole.CjkText, FontRole.WesternText, FontRole.CjkText, FontRole.CjkText], ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 3),
            S.natural(c) + S.em, S.em, false, null, false, .25, .5));
        TracedAssertions.assertEquals(1, p.allocations.length);
        TracedAssertions.assertEqualsRendered("CjkInterChar", Std.string(p.allocations[0].kind));
        TracedAssertions.assertEquals(2, p.allocations[0].targetClusterIndex);
        TracedAssertions.assertEqualsFloatTolerance(S.em, p.allocations[0].delta, .001);
        TracedAssertions.assertEqualsFloat(0, p.unfilledDeficit);
    
        return Ok(true);
    }

    @:test public static function virtualSinoWesternStretchRequiresAlphaNumericBoundaryChar():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("virtualSinoWesternStretchRequiresAlphaNumericBoundaryChar");
        var S = JustifierTestSupport;
        var c = [ResultTools.propagate(S.cjk(0)), ResultTools.propagate(S.slashLatin(1, 2 * S.em)), ResultTools.propagate(S.cjk(4))];
        var p = ResultTools.propagate(new Justifier().justify(c, [FontRole.CjkText, FontRole.WesternText, FontRole.CjkText], ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 2),
            S.natural(c) + .2 * S.em, S.em, false, null, true, .25, .5));
        TracedAssertions.assertEqualsRendered("[1]", S.renderTargetIndexes(p, GlueKind.CjkLatinSpace));
    
        return Ok(true);
    }

    @:test public static function typedSpaceBeforeSlashLedLatinRunIsNotSinoWesternGap():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("typedSpaceBeforeSlashLedLatinRunIsNotSinoWesternGap");
        var S = JustifierTestSupport;
        var c = [ResultTools.propagate(S.cjk(0)), ResultTools.propagate(S.space(1)), ResultTools.propagate(S.slashLatin(2, 2 * S.em))];
        var p = ResultTools.propagate(new Justifier().justify(c, [FontRole.CjkText, FontRole.WesternText, FontRole.WesternText], ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 2),
            S.natural(c) + .2 * S.em, S.em, false, null, true, .25, .5));
        var ok = true;
        var i = 0;
        while (i < p.allocations.length) {
            if (p.allocations[i].kind == GlueKind.CjkLatinSpace)
                ok = false;
            i++;
        }
        TracedAssertions.assertTrue(ok);
    
        return Ok(true);
    }

    @:test public static function sinoWesternStretchRespectsThirdEmCapWhenStyleSetsIt():Result<Bool, TiqianError> {
        new TestTraceRecorder("JustifierTest").section("sinoWesternStretchRespectsThirdEmCapWhenStyleSetsIt");
        var S = JustifierTestSupport;
        var c = [ResultTools.propagate(S.cjk(0)), ResultTools.propagate(S.space(1)), ResultTools.propagate(S.latin(2, 2 * S.em))];
        var p = ResultTools.propagate(new Justifier().justify(c, [FontRole.CjkText, FontRole.WesternText, FontRole.WesternText], ResultTools.propagate(S.spacingEdges(c)), new IntRange(0, 2),
            S.natural(c) + S.em, S.em, false, null, true, .25, 1.0 / 3.0));
        TracedAssertions.assertEqualsFloatTolerance((1.0 / 3.0 - .25) * S.em, p.allocations[0].delta, .001);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("JustifierTest");
    }
}
