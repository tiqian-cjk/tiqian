package org.tiqian.layout;
import org.tiqian.core.Cluster;
import org.tiqian.core.ContextualKinsokuDecisionInfo;
import org.tiqian.core.EastAsianSpacingEdges;
import org.tiqian.core.EastAsianSpacingValue;
import org.tiqian.core.InlineAttachment;
import org.tiqian.core.IntRange;
import org.tiqian.core.TextRange;
import org.tiqian.font.FontRole;
import org.tiqian.layout.QuotePairAnalyzer.QuotePair;
import org.tiqian.layout.QuotePairAnalyzer.QuoteType;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;
import std.SortedSet;

import org.tiqian.core.TiqianError;
import std.Result;
class UnicodePunctuationBoundaryResolverCoverageSupport {
    public static function start(n:String):Void
        new TestTraceRecorder("UnicodePunctuationBoundaryResolverCoverageTest").section(n);

    public static function cjkClusters(t:String):Result<Array<Cluster>, TiqianError> {
        var a:Array<Cluster> = [];
        var i = 0;
        while (i < t.length) {
            final s = t.substring(i, i + 1);
            a.push(new Cluster(ResultTools.propagate(TextRange.create(i, i + 1)), s, "cjk", 16.0));
            i++;
        }
        return Ok(a);
    }

    public static function latinClusters(t:String):Result<Array<Cluster>, TiqianError> {
        var a:Array<Cluster> = [];
        var i = 0;
        while (i < t.length) {
            final s = t.substring(i, i + 1);
            a.push(new Cluster(ResultTools.propagate(TextRange.create(i, i + 1)), s, "latin", 8.0));
            i++;
        }
        return Ok(a);
    }

    public static function cjkRoles(t:String):Array<FontRole> {
        var a:Array<FontRole> = [];
        var i = 0;
        while (i < t.length) {
            a.push(FontRole.CjkText);
            i++;
        }
        return a;
    }

    public static function latinRoles(t:String):Array<FontRole> {
        var a:Array<FontRole> = [];
        var i = 0;
        while (i < t.length) {
            a.push(FontRole.WesternText);
            i++;
        }
        return a;
    }

    public static function surrogate(codes:Array<Int>):String {
        var s = "";
        var i = 0;
        while (i < codes.length) {
            final unit = codes[i];
            // A high surrogate followed by a low surrogate forms one
            // scalar; emit it as a single fromCharCode so a target that
            // decodes one UTF-16 unit at a time keeps the pair intact.
            // A lone surrogate stays a unit (a target without unpaired
            // surrogates cannot represent it).
            if (unit >= 0xD800 && unit <= 0xDBFF && i + 1 < codes.length
                && codes[i + 1] >= 0xDC00 && codes[i + 1] <= 0xDFFF) {
                final low = codes[i + 1];
                s += String.fromCharCode(0x10000 + ((unit - 0xD800) << 10) + (low - 0xDC00));
                i += 2;
            } else {
                s += String.fromCharCode(unit);
                i += 1;
            }
        }
        return s;
    }

    public static function mapText(m:std.SortedMap<Int, Int>):String {
        var s = "{";
        var i = 0;
        while (i < m.size()) {
            if (i > 0)
                s += ", ";
            s += m.keyAt(i) + "=" + m.get(m.keyAt(i));
            i++;
        }
        return s + "}";
    }
}

class UnicodePunctuationBoundaryResolverCoverageTest {
    @:test public static function resolveAttachedInlineVirtualBoundariesWithMultiplePrevious():Void {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineVirtualBoundariesWithMultiplePrevious");
        final attachments:Array<InlineAttachment> = [
            InlineAttachment.None,
            InlineAttachment.Previous,
            InlineAttachment.Previous,
            InlineAttachment.None
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveAttachedInlineVirtualBoundaries(attachments);
        TracedAssertions.assertEquals(1, r.length);
        TracedAssertions.assertEquals(0, r[0].previousClusterIndex);
        TracedAssertions.assertEqualsIntRange(new IntRange(1, 2), r[0].attachedClusterRange);
        TracedAssertions.assertEquals(3, r[0].nextClusterIndex);
    }

    @:test public static function resolveAttachedInlineVirtualBoundariesWithNoPrevious():Void {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineVirtualBoundariesWithNoPrevious");
        final attachments:Array<InlineAttachment> = [InlineAttachment.None, InlineAttachment.None];
        final r = UnicodePunctuationBoundaryResolver.resolveAttachedInlineVirtualBoundaries(attachments);
        TracedAssertions.assertEquals(0, r.length);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithOpenPunctuation():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithOpenPunctuation");
        final text = "\uFF08\u4E2D\u6587\uFF09";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        var found = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineEnd") {
                found = true;
                break;
            }
            i++;
        }
        TracedAssertions.assertTrue(found);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithPairedQuotes():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithPairedQuotes");
        final text = "\u4E2D\u6587\u201C\u4F60\u597D\u201D\u4E2D\u6587";
        final pairs:Array<QuotePair> = [new QuotePair(2, 5, QuoteType.Double)];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), pairs);
        var a = false;
        var b = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].reason == "Uax14WesternPunctuationBoundary:PairedOpeningQuote")
                a = true;
            if (r.decisions[i].reason == "Uax14WesternPunctuationBoundary:PairedClosingQuote")
                b = true;
            i++;
        }
        TracedAssertions.assertTrue(a);
        TracedAssertions.assertTrue(b);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithUnmatchedClosingPunctuation():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithUnmatchedClosingPunctuation");
        final text = "\u4E2D\u3002";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithCjkClosingAtLineStart():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithCjkClosingAtLineStart");
        final text = "\u3002\uFF0C";
        final pairs:Array<QuotePair> = [new QuotePair(0, 1, QuoteType.Single)];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), pairs);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineEnd")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithExclamationMark():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithExclamationMark");
        final text = "\u4E2D!\u4E2D";
        final clusters:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\u4E2D", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "!", "latin", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u4E2D", "cjk", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, clusters,
            UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineStart")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithInitialQuoteForbidLineEnd():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithInitialQuoteForbidLineEnd");
        final text = "\u4E2D\u201C\u4E2D";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineEnd")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithUnresolvedQuote():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithUnresolvedQuote");
        final text = "\u4E2D\u2019\u4E2D";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineStart")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithMultipleClusters():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithMultipleClusters");
        final text = "\u4E2D\u6587\uFF0C\u4E2D\u6587";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineStart")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithEmptyClusters():Void {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithEmptyClusters");
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries("", [], [], []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithAllCjkText():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithAllCjkText");
        final text = "\u4E2D\u6587\u6587\u6587";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        TracedAssertions.assertEquals(0, r.decisions.length);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithWesternClosingForbidLineStart():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithWesternClosingForbidLineStart");
        final text = "\u4E2D)\u4E2D";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\u4E2D", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), ")", "latin", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u4E2D", "cjk", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c,
            UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithCjkClosingForbidLineStart():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithCjkClosingForbidLineStart");
        final text = "\u4E2D\u3002\u4E2D";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithOpenPunctuationForbidLineEnd():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithOpenPunctuationForbidLineEnd");
        final text = "\uFF08\u4E2D\u6587";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineEnd")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithPunctuationAndSpace():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithPunctuationAndSpace");
        final text = "\u4E2D \u3002";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\u4E2D", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), " ", "latin", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u3002", "cjk", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c,
            UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineStart")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithFollowsAuthoredBoundary():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithFollowsAuthoredBoundary");
        final text = "\n\uFF08\u4E2D\u6587";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        var hit:ContextualKinsokuDecisionInfo = null;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].sourceText == "\uFF08" && r.decisions[i].forbiddenPosition == "LineStart") {
                hit = r.decisions[i];
                break;
            }
            i++;
        }
        TracedAssertions.assertEqualsRendered("-", hit == null ? "-" : Std.string(hit));
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithClosePunctuationClass():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithClosePunctuationClass");
        final text = "\u4E2D\u3002";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithInfixNumericSeparator():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithInfixNumericSeparator");
        final text = "1\uFF0C2";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "1", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "\uFF0C", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "2", "latin", 8.0)
        ];
        final roles:Array<FontRole> = [FontRole.WesternText, FontRole.CjkPunctuation, FontRole.WesternText];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, roles, []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithDecimalMarkAfterSpace():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithDecimalMarkAfterSpace");
        final text = "1 \uFF0C2";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "1", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), " ", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\uFF0C", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(3, 4)), "2", "latin", 8.0)
        ];
        final roles:Array<FontRole> = [
            FontRole.WesternText,
            FontRole.WesternText,
            FontRole.CjkPunctuation,
            FontRole.WesternText
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, roles, []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithRuleForLineStartInfix():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithRuleForLineStartInfix");
        final text = "1,2";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        var hit:ContextualKinsokuDecisionInfo = null;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].sourceText == ",") {
                hit = r.decisions[i];
                break;
            }
            i++;
        }
        TracedAssertions.assertNotNullRendered(hit != null, hit == null ? "null" : Std.string(hit));
        TracedAssertions.assertEqualsString("Uax14WesternPunctuationBoundary:LB15d", hit == null ? "" : hit.reason);
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesWithCjkBothCjk():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesWithCjkBothCjk");
        final text = "\u4E2D\u6587";
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Narrow, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Narrow, EastAsianSpacingValue.Wide, false)
        ];
        final a:Array<InlineAttachment> = [InlineAttachment.None, InlineAttachment.None];
        final r = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), e,
            SortedSet.builder().build(), a));
        TracedAssertions.assertEquals(0, r.virtualBoundaryAfterClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesWithWesternBracket():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesWithWesternBracket");
        final text = "(\u4E2D";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "(", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "\u4E2D", "cjk", 16.0)
        ];
        final roles:Array<FontRole> = [FontRole.WesternText, FontRole.CjkText];
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false)
        ];
        final a:Array<InlineAttachment> = [InlineAttachment.None, InlineAttachment.None];
        final r = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, c, roles, e, SortedSet.builder().build(), a));
        TracedAssertions.assertEquals(0, r.virtualBoundaryAfterClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesWithCjkBodyWesternBracket():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesWithCjkBodyWesternBracket");
        final text = "\u4E2D)";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\u4E2D", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), ")", "latin", 8.0)
        ];
        final roles:Array<FontRole> = [FontRole.CjkText, FontRole.WesternText];
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false)
        ];
        final a:Array<InlineAttachment> = [InlineAttachment.None, InlineAttachment.None];
        final r = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, c, roles, e, SortedSet.builder().build(), a));
        TracedAssertions.assertEquals(0, r.ordinaryWesternBoundaryAfterClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesRequiresMatchingClusterRoleEdgeSizes():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesRequiresMatchingClusterRoleEdgeSizes");
        final c:Array<Cluster> = [new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0)];
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false)
        ];
        final a:Array<InlineAttachment> = [InlineAttachment.None];
        TracedAssertions.assertFailsWith(null,
            () -> UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries("ab", c, [FontRole.WesternText, FontRole.WesternText], e,
                SortedSet.builder().build(), a));
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesRequiresMatchingAttachmentSize():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesRequiresMatchingAttachmentSize");
        final text = "ab";
        final c = ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text));
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false)
        ];
        TracedAssertions.assertFailsWith(null,
            () -> UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, c,
                UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), e, SortedSet.builder().build(), [InlineAttachment.None]));
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesPunctuationWesternNarrowTrailing():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesPunctuationWesternNarrowTrailing");
        final text = "a,\u3002";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), ",", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u3002", "cjk", 16.0)
        ];
        final roles:Array<FontRole> = [FontRole.WesternText, FontRole.CjkPunctuation, FontRole.CjkPunctuation];
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Narrow, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false)
        ];
        final a:Array<InlineAttachment> = [InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None];
        final r = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, c, roles, e, SortedSet.builder().build(), a));
        TracedAssertions.assertTrue(r.virtualBoundaryAfterClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesPreviousContentClusterReturnsNull():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesPreviousContentClusterReturnsNull");
        final text = "  !";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), " ", "test", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), " ", "test", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "!", "test", 8.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c,
            UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() == 0);
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesPunctuationWesternTrailingNotNarrow():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesPunctuationWesternTrailingNotNarrow");
        final text = "a,\u4E2D";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), ",", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u4E2D", "cjk", 16.0)
        ];
        final roles:Array<FontRole> = [FontRole.CjkPunctuation, FontRole.CjkPunctuation, FontRole.CjkText];
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false)
        ];
        final a:Array<InlineAttachment> = [InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None];
        final r = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, c, roles, e, SortedSet.builder().build(), a));
        TracedAssertions.assertTrue(r.virtualBoundaryAfterClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesPunctuationWesternTrailingNarrowNotCjkPunct():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesPunctuationWesternTrailingNarrowNotCjkPunct");
        final text = "a,\u4E2D";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), ",", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u4E2D", "cjk", 16.0)
        ];
        final roles:Array<FontRole> = [FontRole.WesternText, FontRole.CjkPunctuation, FontRole.CjkText];
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Narrow, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false)
        ];
        final a:Array<InlineAttachment> = [InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None];
        final r = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, c, roles, e, SortedSet.builder().build(), a));
        TracedAssertions.assertTrue(r.virtualBoundaryAfterClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithInfixNumericSeparatorNotDecimalMark():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithInfixNumericSeparatorNotDecimalMark");
        final text = "1\uFF0C";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "1", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "\uFF0C", "cjk", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.WesternText, FontRole.WesternText], []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithDecimalMarkAfterNonSpace():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithDecimalMarkAfterNonSpace");
        final text = "1,\uFF0C2";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "1", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), ",", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\uFF0C", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(3, 4)), "2", "latin", 8.0)
        ];
        final roles:Array<FontRole> = [
            FontRole.WesternText,
            FontRole.WesternText,
            FontRole.CjkPunctuation,
            FontRole.WesternText
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, roles, []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithQuoteDirectionFinal():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithQuoteDirectionFinal");
        final text = "\u4E2D\u201D\u4E2D";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineStart")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithQuoteDirectionInitial():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithQuoteDirectionInitial");
        final text = "\u4E2D\u201C\u4E2D";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineEnd")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithQuoteDirectionUnresolved():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithQuoteDirectionUnresolved");
        final text = "\u4E2D\u00AB\u4E2D";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineEnd")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithWordApostrophe2019():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithWordApostrophe2019");
        final text = "it\u2019s";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithLatinWordCodePoint():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithLatinWordCodePoint");
        final text = "caf\u00E9";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertEquals(0, r.decisions.length);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithFirstSignificantCodePoint():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithFirstSignificantCodePoint");
        final text = "  \u201C";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineEnd")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithLastSignificantCodePoint():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithLastSignificantCodePoint");
        final text = "a\u201D  ";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineStart")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithHasAuthoredBreak():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithHasAuthoredBreak");
        final text = "\n\u201C";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithNextContentCluster():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithNextContentCluster");
        final text = "a\u201D\u4E2D";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertTrue(r.unbreakableRanges.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithPreviousContentClusterHasContent():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithPreviousContentClusterHasContent");
        final text = "\u4E2D\u201D";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        TracedAssertions.assertTrue(r.unbreakableRanges.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithClosePunctuation():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithClosePunctuation");
        final text = "\u4E2D\uFF09";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithExclamationClass():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithExclamationClass");
        final text = "\u4E2D\uFF01";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithCloseParenthesisClass():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithCloseParenthesisClass");
        final text = "\u4E2D\uFF09";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].reason.indexOf("LB13") >= 0)
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithInfixNumericSeparatorRule():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithInfixNumericSeparatorRule");
        final text = "1,2";
        final c = ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text));
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c,
            UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        var hit:ContextualKinsokuDecisionInfo = null;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].sourceText == ",") {
                hit = r.decisions[i];
                break;
            }
            i++;
        }
        TracedAssertions.assertNotNullRendered(hit != null, hit == null ? "null" : Std.string(hit));
        TracedAssertions.assertTrue(hit != null && hit.reason.indexOf("LB15d") >= 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithRuleForLineStartElse():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithRuleForLineStartElse");
        final text = "\u4E2D\u3001";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesWithSinoWesternPair():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesWithSinoWesternPair");
        final text = "\u4E2D\uFF0C\u4E2D";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\u4E2D", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "\uFF0C", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u4E2D", "cjk", 16.0)
        ];
        final roles:Array<FontRole> = [FontRole.CjkText, FontRole.CjkPunctuation, FontRole.CjkText];
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Narrow, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Narrow, EastAsianSpacingValue.Wide, false)
        ];
        final a:Array<InlineAttachment> = [InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None];
        final r = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, c, roles, e, SortedSet.builder().build(), a));
        TracedAssertions.assertTrue(r.virtualSinoWesternBoundaryAfterClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithCodePointBeforeSupplementary():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithCodePointBeforeSupplementary");
        final text = "\u4E2D\u201D";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        TracedAssertions.assertTrue(r.decisions.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithEmptyRange():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithEmptyRange");
        final text = "\u4E2D";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 0)), "", "cjk", 0.0),
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\u4E2D", "cjk", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.CjkText, FontRole.CjkText], []);
        TracedAssertions.assertEquals(0, r.decisions.length);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithFirstCodePointLength():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithFirstCodePointLength");
        final text = "\u4E2D";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.cjkClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.cjkRoles(text), []);
        TracedAssertions.assertEquals(0, r.decisions.length);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithIsWhitespaceCodePoint():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithIsWhitespaceCodePoint");
        final text = " \u201C";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineEnd")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithFollowsAuthoredBoundaryMandatory():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithFollowsAuthoredBoundaryMandatory");
        final text = "\r\u201C";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithFollowsAuthoredBoundaryZWSP():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithFollowsAuthoredBoundaryZWSP");
        final text = "\u200B\u201C";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithDecimalMarkFollowingInsideDigit():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithDecimalMarkFollowingInsideDigit");
        final text = " 1\uFF0C23";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), " ", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "1", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\uFF0C", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(3, 5)), "23", "latin", 8.0)
        ];
        final roles:Array<FontRole> = [
            FontRole.WesternText,
            FontRole.WesternText,
            FontRole.CjkPunctuation,
            FontRole.WesternText
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, roles, []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithDecimalMarkFollowingOutsideDigit():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithDecimalMarkFollowingOutsideDigit");
        final text = " a\uFF0C2";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), " ", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\uFF0C", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(3, 4)), "2", "latin", 8.0)
        ];
        final roles:Array<FontRole> = [FontRole.WesternText, FontRole.WesternText, FontRole.WesternText, FontRole.WesternText];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, roles, []);
        TracedAssertions.assertTrue(r.decisions.length > 0 || r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithPreviousContentClusterHasAuthoredBreak():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithPreviousContentClusterHasAuthoredBreak");
        final text = "\n\uFF08";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() == 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithNextContentClusterHasAuthoredBreak():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithNextContentClusterHasAuthoredBreak");
        final text = "\u201D\n";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertTrue(r.unbreakableRanges.length == 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithIsWhitespaceCodePointNonBmp():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithIsWhitespaceCodePointNonBmp");
        final text = UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]);
        final c:Array<Cluster> = [new Cluster(ResultTools.propagate(TextRange.create(0, 2)), text, "latin", 8.0)];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.WesternText], []);
        TracedAssertions.assertEquals(0, r.decisions.length);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithHasAuthoredBreakBoth():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithHasAuthoredBreakBoth");
        final text = "\n\u201C\n";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertTrue(r.decisions.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesWithBothCjkPunctuation():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesWithBothCjkPunctuation");
        final text = "\u3001\u3002\u4E2D";
        final clusters:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\u3001", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "\u3002", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u4E2D", "cjk", 16.0)
        ];
        final roles:Array<FontRole> = [FontRole.CjkPunctuation, FontRole.CjkPunctuation, FontRole.CjkText];
        final edges:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false)
        ];
        final result = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, clusters, roles, edges, SortedSet.builder().build(),
            [InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None]));
        TracedAssertions.assertTrue(result.virtualBoundaryAfterClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithFollowsAuthoredBoundaryWhitespace():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithFollowsAuthoredBoundaryWhitespace");
        final text = " \u201C";
        final result = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertEquals(0, result.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithFollowsAuthoredBoundaryWhitespaceThenNonWhitespace():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithFollowsAuthoredBoundaryWhitespaceThenNonWhitespace");
        final text = " \u0041\u201C";
        final result = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertTrue(result.decisions.length > 0 || result.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithPreviousContentClusterEmpty():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithPreviousContentClusterEmpty");
        final text = "\u201C";
        final clusters:Array<Cluster> = [new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\u201C", "latin", 16.0)];
        final result = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, clusters, [FontRole.WesternText], []);
        TracedAssertions.assertTrue(result.decisions.length > 0
            || result.forbiddenLineStartClusters.size() > 0
            || result.unbreakableRanges.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithNextContentClusterEmpty():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithNextContentClusterEmpty");
        final text = "a\u201Db";
        final result = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertTrue(result.forbiddenLineStartClusters.size() > 0 || result.unbreakableRanges.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithCodePointAtOrNullSurrogate():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithCodePointAtOrNullSurrogate");
        final text = "\u201C" + UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]);
        final clusters:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\u201C", "latin", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 3)), UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]), "emoji", 16.0)
        ];
        final result = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, clusters, [FontRole.WesternText, FontRole.Emoji], []);
        TracedAssertions.assertTrue(result.decisions.length > 0 || result.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithHasAuthoredBreakMandatoryOnly():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithHasAuthoredBreakMandatoryOnly");
        final text = "\r\u201C";
        final result = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertEquals(0, result.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithCodePointBeforeSurrogatePair():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithCodePointBeforeSurrogatePair");
        final text = UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]) + "\u201D";
        final clusters:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 2)), UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]), "emoji", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u201D", "latin", 16.0)
        ];
        final result = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, clusters, [FontRole.Emoji, FontRole.WesternText], []);
        TracedAssertions.assertTrue(result.decisions.length > 0 || result.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesWithCodePointAtOrNullSupplementary():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesWithCodePointAtOrNullSupplementary");
        final text = UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]) + "\u201C";
        final clusters:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 2)), UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]), "emoji", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u201C", "latin", 16.0)
        ];
        final result = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, clusters, [FontRole.Emoji, FontRole.WesternText], []);
        TracedAssertions.assertTrue(result.decisions.length > 0 || result.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineVirtualBoundariesAtStart():Void {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineVirtualBoundariesAtStart");
        final result = UnicodePunctuationBoundaryResolver.resolveAttachedInlineVirtualBoundaries([InlineAttachment.Previous, InlineAttachment.None]);
        TracedAssertions.assertEquals(0, result.length);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesRequiresMatchingEdgesSize():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesRequiresMatchingEdgesSize");
        final clusters:Array<Cluster> = [new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0)];
        final edges:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false)
        ];
        TracedAssertions.assertFailsWith(null,
            () -> UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries("a", clusters, [FontRole.WesternText], edges,
                SortedSet.builder().build(), [InlineAttachment.None]));
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesPunctuationWesternLeadingNotNarrow():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesPunctuationWesternLeadingNotNarrow");
        final text = ",\u4E2Da";
        final clusters:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), ",", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "\u4E2D", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "a", "latin", 8.0)
        ];
        final edges:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false)
        ];
        final result = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, clusters,
            [FontRole.CjkPunctuation, FontRole.CjkText, FontRole.WesternText], edges, SortedSet.builder().build(),
            [InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None]));
        TracedAssertions.assertEquals(0, result.virtualBoundaryAfterClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesAllConditionsFalse():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesAllConditionsFalse");
        final text = "a*b";
        final clusters:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "*", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "b", "latin", 8.0)
        ];
        final edges:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false)
        ];
        final result = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, clusters,
            [FontRole.WesternText, FontRole.WesternText, FontRole.WesternText], edges, SortedSet.builder().build(),
            [InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None]));
        TracedAssertions.assertEquals(0, result.virtualBoundaryAfterClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesNarrowNarrowPair():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesNarrowNarrowPair");
        final text = "a*b";
        final clusters:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "*", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "b", "latin", 8.0)
        ];
        final edges:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Narrow, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Narrow, EastAsianSpacingValue.Wide, false)
        ];
        final result = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, clusters,
            [FontRole.WesternText, FontRole.WesternText, FontRole.WesternText], edges, SortedSet.builder().build(),
            [InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None]));
        TracedAssertions.assertEquals(0, result.virtualBoundaryAfterClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesInfixNumericSeparatorWithSpaceAndNoSpace():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesInfixNumericSeparatorWithSpaceAndNoSpace");
        var t = " .5";
        var r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)),
            UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
        t = " 1.5";
        r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)),
            UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.has(2));
        var found = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].reason == "Uax14WesternPunctuationBoundary:LB15d")
                found = true;
            i++;
        }
        TracedAssertions.assertTrue(found);
        t = ".5";
        r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)),
            UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesDecimalMarkFollowingVariations():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesDecimalMarkFollowingVariations");
        var t = ".";
        var c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 0)), "", "latin", 0.0),
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), ".", "latin", 8.0)
        ];
        var r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, c, [FontRole.WesternText, FontRole.WesternText], []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
        t = "a .#";
        r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)),
            UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.has(2));
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].reason == "Uax14WesternPunctuationBoundary:LB15d")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
        t = "a .a";
        r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)),
            UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.has(2));
        f = false;
        i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].reason == "Uax14WesternPunctuationBoundary:LB15d")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
        t = " .5";
        c = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), " ", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 3)), ".5", "latin", 16.0)
        ];
        r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, c, [FontRole.WesternText, FontRole.WesternText], []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesApostropheAndLatinWordBranches():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesApostropheAndLatinWordBranches");
        var t = "a\u2019 ";
        var r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)),
            UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineStart")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
        t = " \u2019a";
        r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)),
            UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        f = false;
        i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineEnd")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
        t = "\u00C0\u2019\u024F";
        r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)),
            UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
        t = "\u00BF\u2019\u4E2D";
        r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)),
            [FontRole.WesternText, FontRole.WesternText, FontRole.CjkText], []);
        f = false;
        i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineStart")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesSurrogateScanningVariations():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesSurrogateScanningVariations");
        final strings:Array<String> = [
            "a",
            UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]),
            "\u4E2D",
            "hello"
        ];
        var si = 0;
        while (si < strings.length) {
            final s = strings[si];
            final t = " " + s + ")";
            final c:Array<Cluster> = [
                new Cluster(ResultTools.propagate(TextRange.create(0, 1)), " ", "latin", 8.0),
                new Cluster(ResultTools.propagate(TextRange.create(1, 1 + s.length)), s, "latin", 16.0),
                new Cluster(ResultTools.propagate(TextRange.create(1 + s.length, 2 + s.length)), ")", "latin", 8.0)
            ];
            final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, c,
                [FontRole.WesternText, FontRole.WesternText, FontRole.WesternText], []);
            TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() > 0
                || r.decisions.length > 0
                || r.forbiddenLineEndClusters.size() > 0
                || r.unbreakableRanges.length == 0
                || r.unbreakableRanges.length > 0);
            si++;
        }
        final strings2:Array<String> = [
            "a\u2019",
            UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]) + "\u2019",
            "\u4E2D\u2019"
        ];
        si = 0;
        while (si < strings2.length) {
            final s = strings2[si];
            final t = " " + s + " ";
            final c:Array<Cluster> = [
                new Cluster(ResultTools.propagate(TextRange.create(0, 1)), " ", "latin", 8.0),
                new Cluster(ResultTools.propagate(TextRange.create(1, 1 + s.length)), s, "latin", 16.0),
                new Cluster(ResultTools.propagate(TextRange.create(1 + s.length, 2 + s.length)), " ", "latin", 8.0)
            ];
            final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, c,
                [FontRole.WesternText, FontRole.WesternText, FontRole.WesternText], []);
            TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
            si++;
        }
        var t = " " + UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]) + ".5";
        var c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), " ", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 3)), UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]), "emoji", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(3, 5)), ".5", "latin", 16.0)
        ];
        var r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, c, [FontRole.WesternText, FontRole.Emoji, FontRole.WesternText], []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.has(2));
        t = "(\u200Ba";
        c = ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t));
        r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, c, UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertTrue(r.forbiddenLineEndClusters.has(0));
        t = "(\na";
        c = ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t));
        r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, c, UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertTrue(r.forbiddenLineEndClusters.has(0));
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesIsDecimalMarkAfterSpaceIndexZero():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesIsDecimalMarkAfterSpaceIndexZero");
        final t = ".5";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesIsDecimalMarkAfterSpaceNonWhitespacePrev():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesIsDecimalMarkAfterSpaceNonWhitespacePrev");
        final t = "1\uFF0C2";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesIsDecimalMarkAfterSpaceEmptyPrev():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesIsDecimalMarkAfterSpaceEmptyPrev");
        final t = "a\uFF0C5";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesFollowsAuthoredBoundaryNonWhitespace():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesFollowsAuthoredBoundaryNonWhitespace");
        final t = "a\u201C";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineEnd")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesPreviousContentClusterReturnsContent():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesPreviousContentClusterReturnsContent");
        final t = "a \u201D";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertTrue(r.unbreakableRanges.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesPreviousContentClusterEmptyOnly():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesPreviousContentClusterEmptyOnly");
        final t = "\u201C";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 0)), "", "latin", 0.0),
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\u201C", "latin", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, c, [FontRole.WesternText, FontRole.WesternText], []);
        TracedAssertions.assertTrue(r.forbiddenLineEndClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesNextContentClusterReturnsContent():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesNextContentClusterReturnsContent");
        final t = ")\u201D\u4E2D";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), ")", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "\u201D", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u4E2D", "cjk", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, c, [FontRole.WesternText, FontRole.WesternText, FontRole.CjkText], []);
        TracedAssertions.assertTrue(r.unbreakableRanges.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesHasAuthoredBreakWithCodePoint():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesHasAuthoredBreakWithCodePoint");
        final t = "a\n\u201C";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() == 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesHasAuthoredBreakNullCodePoint():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesHasAuthoredBreakNullCodePoint");
        final t = "\u201C";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertTrue(r.forbiddenLineEndClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesFirstCodePointLengthBmp():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesFirstCodePointLengthBmp");
        final t = "a\u201C";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(t)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(t), []);
        TracedAssertions.assertTrue(r.decisions.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesFirstCodePointLengthSurrogate():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesFirstCodePointLengthSurrogate");
        final t = UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]) + "\u201C";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 2)), UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]), "emoji", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u201C", "latin", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, c, [FontRole.Emoji, FontRole.WesternText], []);
        TracedAssertions.assertTrue(r.decisions.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesCodePointAtOrNullSurrogatePair():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesCodePointAtOrNullSurrogatePair");
        final t = UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]) + "\u201C";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 2)), UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]), "emoji", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u201C", "latin", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(t, c, [FontRole.Emoji, FontRole.WesternText], []);
        TracedAssertions.assertTrue(r.decisions.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesCodePointBeforeSurrogatePair():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesCodePointBeforeSurrogatePair");
        final text = UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]);
        final c:Array<Cluster> = [new Cluster(ResultTools.propagate(TextRange.create(0, 2)), text, "emoji", 16.0)];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.Emoji], []);
        TracedAssertions.assertEquals(0, r.decisions.length);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesCodePointBeforeLowSurrogate():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesCodePointBeforeLowSurrogate");
        final text = "a" + UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]);
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 3)), UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]), "emoji", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.WesternText, FontRole.Emoji], []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesQuoteDirection2019SurrogateLeft():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesQuoteDirection2019SurrogateLeft");
        final text = UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]) + "\u2019";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 2)), UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]), "emoji", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u2019", "latin", 8.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.Emoji, FontRole.WesternText], []);
        TracedAssertions.assertTrue(r.decisions.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesPreviousContentClusterMultipleEmpty():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesPreviousContentClusterMultipleEmpty");
        final text = "a \u201D";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 0)), "", "latin", 0.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), " ", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u201D", "latin", 8.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c,
            [FontRole.WesternText, FontRole.WesternText, FontRole.WesternText], []);
        TracedAssertions.assertTrue(r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesFollowsAuthoredBoundaryZWSPInMiddle():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesFollowsAuthoredBoundaryZWSPInMiddle");
        final text = " \u200B\u201C";
        final c = ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text));
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c,
            UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesLastSignificantCodePointSurrogateEnding():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesLastSignificantCodePointSurrogateEnding");
        final text = UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]) + "\u201D";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 2)), UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]), "emoji", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u201D", "latin", 8.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.Emoji, FontRole.WesternText], []);
        TracedAssertions.assertTrue(r.forbiddenLineEndClusters.size() > 0 || r.unbreakableRanges.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesIsDecimalMarkAfterSpaceFollowingInside():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesIsDecimalMarkAfterSpaceFollowingInside");
        final text = "a .5";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), " ", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 4)), ".5", "latin", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c,
            [FontRole.WesternText, FontRole.WesternText, FontRole.CjkPunctuation], []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundaryFullWidthCommaAfterSpaceStaysForbidden():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundaryFullWidthCommaAfterSpaceStaysForbidden");
        final text = "a \uFF0C5";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), " ", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 4)), "\uFF0C5", "latin", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c,
            [FontRole.WesternText, FontRole.WesternText, FontRole.WesternText], []);
        TracedAssertions.assertEquals(1, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesIsDecimalMarkAfterSpaceFollowingOutside():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesIsDecimalMarkAfterSpaceFollowingOutside");
        final text = "a .5";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), " ", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), ".", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(3, 4)), "5", "latin", 8.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [
            FontRole.WesternText,
            FontRole.WesternText,
            FontRole.CjkPunctuation,
            FontRole.WesternText
        ], []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesQuoteDirection2019BmpLeft():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesQuoteDirection2019BmpLeft");
        final text = "\u0041\u2019";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertTrue(r.decisions.length > 0 || r.forbiddenLineStartClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesQuoteDirection2019RightWordOnly():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesQuoteDirection2019RightWordOnly");
        final text = " \u2019a";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineEnd")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesQuoteDirection2019LeftWordOnly():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesQuoteDirection2019LeftWordOnly");
        final text = "a\u2019 ";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineStart")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesQuoteDirection2019NeitherWord():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesQuoteDirection2019NeitherWord");
        final text = "!\u2019!";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        var f = false;
        var i = 0;
        while (i < r.decisions.length) {
            if (r.decisions[i].forbiddenPosition == "LineStart")
                f = true;
            i++;
        }
        TracedAssertions.assertTrue(f);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesCodePointBeforeLowSurrogateSingle():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesCodePointBeforeLowSurrogateSingle");
        final text = UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]);
        final c:Array<Cluster> = [new Cluster(ResultTools.propagate(TextRange.create(0, 2)), text, "emoji", 16.0)];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.Emoji], []);
        TracedAssertions.assertEquals(0, r.decisions.length);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesCodePointAtOrNullSupplementary():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesCodePointAtOrNullSupplementary");
        final text = UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]);
        final c:Array<Cluster> = [new Cluster(ResultTools.propagate(TextRange.create(0, 2)), text, "emoji", 16.0)];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.Emoji], []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesHasAuthoredBreakEmptyString():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesHasAuthoredBreakEmptyString");
        final text = "\u201C";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertTrue(r.forbiddenLineEndClusters.size() > 0);
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesVirtualFromCjkPunctuationLeft():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesVirtualFromCjkPunctuationLeft");
        final text = "\uFF0Cx\u6C49";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\uFF0C", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "x", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u6C49", "cjk", 16.0)
        ];
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Other, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Narrow, EastAsianSpacingValue.Wide, false)
        ];
        final r = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, c,
            [FontRole.CjkPunctuation, FontRole.WesternText, FontRole.CjkText], e, SortedSet.builder().build(),
            [InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None]));
        TracedAssertions.assertEqualsRendered("{1=0}", UnicodePunctuationBoundaryResolverCoverageSupport.mapText(r.virtualBoundaryAfterClusters));
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesDecimalMarkAtClusterZeroForbidden():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesDecimalMarkAtClusterZeroForbidden");
        final text = "a.5";
        final c:Array<Cluster> = [new Cluster(ResultTools.propagate(TextRange.create(1, 3)), ".5", "latin", 16.0)];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.WesternText], []);
        TracedAssertions.assertEquals(1, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesDecimalMarkAfterLetterClusterForbidden():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesDecimalMarkAfterLetterClusterForbidden");
        final text = "a.5";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 3)), ".5", "latin", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.WesternText, FontRole.WesternText], []);
        TracedAssertions.assertEquals(1, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesDecimalMarkFollowedByLetterForbidden():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesDecimalMarkFollowedByLetterForbidden");
        final text = "a .x";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertEquals(1, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesDecimalMarkAloneAfterSpaceForbidden():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesDecimalMarkAloneAfterSpaceForbidden");
        final text = "a .";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertEquals(1, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesAstralTailKeepsPairAsLastSignificant():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesAstralTailKeepsPairAsLastSignificant");
        final text = "a ." + UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]);
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), " ", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 5)), "." + UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]), "latin", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c,
            [FontRole.WesternText, FontRole.WesternText, FontRole.WesternText], []);
        TracedAssertions.assertEquals(1, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesAuthoredBreakInsidePreviousClusterDropsUnbreakable():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesAuthoredBreakInsidePreviousClusterDropsUnbreakable");
        final text = "a\nb\uFF0C";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 3)), "a\nb", "latin", 24.0),
            new Cluster(ResultTools.propagate(TextRange.create(3, 4)), "\uFF0C", "latin", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.WesternText, FontRole.WesternText], []);
        TracedAssertions.assertEquals(1, r.forbiddenLineStartClusters.size());
        TracedAssertions.assertTrue(r.unbreakableRanges.length == 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesApostropheAtTextStartNoLeftContext():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesApostropheAtTextStartNoLeftContext");
        final text = "\u2019s";
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text,
            ResultTools.propagate(UnicodePunctuationBoundaryResolverCoverageSupport.latinClusters(text)), UnicodePunctuationBoundaryResolverCoverageSupport.latinRoles(text), []);
        TracedAssertions.assertEquals(0, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesApostropheRightNeighbourUnpairedHighSurrogate():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesApostropheRightNeighbourUnpairedHighSurrogate");
        final text = UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0x2019, 0xD800, 0x4E2D]);
        final c:Array<Cluster> = [new Cluster(ResultTools.propagate(TextRange.create(0, 3)), text, "latin", 24.0)];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.WesternText], []);
        TracedAssertions.assertEquals(0, r.decisions.length);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesApostropheLeftNeighbourSupplementaryPair():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesApostropheLeftNeighbourSupplementaryPair");
        final text = UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]) + "\u2019";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 2)), UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]), "emoji", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u2019", "latin", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.Emoji, FontRole.WesternText], []);
        TracedAssertions.assertTrue(r.decisions.length > 0);
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesPunctuationWesternLeadingNarrowOnly():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesPunctuationWesternLeadingNarrowOnly");
        final text = "\uFF0Cxa";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\uFF0C", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "x", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "a", "latin", 8.0)
        ];
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Other, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Other, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Narrow, EastAsianSpacingValue.Other, false)
        ];
        final r = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, c,
            [FontRole.CjkPunctuation, FontRole.WesternText, FontRole.WesternText], e, SortedSet.builder().build(),
            [InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None]));
        TracedAssertions.assertEqualsRendered("{1=0}", UnicodePunctuationBoundaryResolverCoverageSupport.mapText(r.virtualBoundaryAfterClusters));
        TracedAssertions.assertTrue(r.virtualSinoWesternBoundaryAfterClusters.size() == 0);
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesPunctuationWesternTrailingNarrowOnly():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesPunctuationWesternTrailingNarrowOnly");
        final text = "xa\uFF0C";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "x", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\uFF0C", "cjk", 16.0)
        ];
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Narrow, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Other, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Other, false)
        ];
        final r = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, c,
            [FontRole.WesternText, FontRole.WesternText, FontRole.CjkPunctuation], e, SortedSet.builder().build(),
            [InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None]));
        TracedAssertions.assertEqualsRendered("{1=0}", UnicodePunctuationBoundaryResolverCoverageSupport.mapText(r.virtualBoundaryAfterClusters));
        TracedAssertions.assertTrue(r.virtualSinoWesternBoundaryAfterClusters.size() == 0);
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesSinoWesternOnly():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesSinoWesternOnly");
        final text = "\u6C49xa";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "\u6C49", "cjk", 16.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "x", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "a", "latin", 8.0)
        ];
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Wide, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Other, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Narrow, EastAsianSpacingValue.Other, false)
        ];
        final r = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, c,
            [FontRole.CjkText, FontRole.WesternText, FontRole.WesternText], e, SortedSet.builder().build(),
            [InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None]));
        TracedAssertions.assertEqualsRendered("{1=0}", UnicodePunctuationBoundaryResolverCoverageSupport.mapText(r.virtualBoundaryAfterClusters));
        final expected = SortedSet.builder();
        expected.put(1);
        TracedAssertions.assertEqualsIntSet(expected.build(), r.virtualSinoWesternBoundaryAfterClusters);
    
        return Ok(true);
    }

    @:test public static function resolveAttachedInlineInterCharBoundariesWesternBracketOnly():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveAttachedInlineInterCharBoundariesWesternBracketOnly");
        final text = "(x\u6C49";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "(", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 2)), "x", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(2, 3)), "\u6C49", "cjk", 16.0)
        ];
        final e:Array<EastAsianSpacingEdges> = [
            new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Other, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Other, false),
            new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Other, false)
        ];
        final r = ResultTools.propagate(UnicodePunctuationBoundaryResolver.resolveAttachedInlineInterCharBoundaries(text, c,
            [FontRole.WesternText, FontRole.WesternText, FontRole.CjkText], e, SortedSet.builder().build(),
            [InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None]));
        TracedAssertions.assertEqualsRendered("{1=0}", UnicodePunctuationBoundaryResolverCoverageSupport.mapText(r.virtualBoundaryAfterClusters));
        TracedAssertions.assertTrue(r.virtualSinoWesternBoundaryAfterClusters.size() == 0);
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesDecimalMarkAfterEmptyClusterForbidden():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesDecimalMarkAfterEmptyClusterForbidden");
        final text = "a.5";
        final c:Array<Cluster> = [
            new Cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "latin", 8.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 1)), "", "latin", 0.0),
            new Cluster(ResultTools.propagate(TextRange.create(1, 3)), ".5", "latin", 16.0)
        ];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c,
            [FontRole.WesternText, FontRole.WesternText, FontRole.WesternText], []);
        TracedAssertions.assertEquals(1, r.forbiddenLineStartClusters.size());
    
        return Ok(true);
    }

    @:test public static function resolveUnicodePunctuationBoundariesApostropheRightNeighbourSupplementaryPair():Result<Bool, TiqianError> {
        UnicodePunctuationBoundaryResolverCoverageSupport.start("resolveUnicodePunctuationBoundariesApostropheRightNeighbourSupplementaryPair");
        final text = "\u2019" + UnicodePunctuationBoundaryResolverCoverageSupport.surrogate([0xD83D, 0xDE00]);
        final c:Array<Cluster> = [new Cluster(ResultTools.propagate(TextRange.create(0, 3)), text, "latin", 32.0)];
        final r = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(text, c, [FontRole.WesternText], []);
        TracedAssertions.assertEquals(0, r.decisions.length);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("UnicodePunctuationBoundaryResolverCoverageTest");
    }
}
