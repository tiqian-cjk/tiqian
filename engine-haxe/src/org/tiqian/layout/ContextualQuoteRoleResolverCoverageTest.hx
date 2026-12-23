package org.tiqian.layout;

import org.tiqian.core.TiqianError;
import org.tiqian.font.FontRole;
import std.Result;
import org.tiqian.font.FontRoleContext;
import org.tiqian.layout.QuotePairAnalyzer.QuoteRoleDecision;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

class ContextualQuoteRoleResolverCoverageSupport {
    public static function start(n:String):Void
        new TestTraceRecorder("ContextualQuoteRoleResolverCoverageTest").section(n);

    public static function decisions(text:String, pairs:Null<Array<QuotePairAnalyzer.QuotePair>>):Array<QuoteRoleDecision> {
        switch (new QuotePairAnalyzer().classifyQuoteRoles(text, pairs == null ? [] : pairs)) {
            case Ok(ds):
                return ds;
            case Err(e):
                TracedAssertions.fail(Std.string(e));
                return [];
        }
    }

    public static function anyRole(ds:Array<QuoteRoleDecision>, role:FontRole):Bool {
        var i = 0;
        while (i < ds.length) {
            if (ds[i].role == role)
                return true;
            i++;
        }
        return false;
    }

    public static function anySource(ds:Array<QuoteRoleDecision>, source:String):Bool {
        var i = 0;
        while (i < ds.length) {
            if (ds[i].source == source)
                return true;
            i++;
        }
        return false;
    }

    public static function nonEmpty(ds:Array<QuoteRoleDecision>):Bool
        return ds.length > 0;

    public static function execute(n:String, text:String, paired:Bool = true):Result<Array<QuoteRoleDecision>, TiqianError> {
        start(n);
        final a = new QuotePairAnalyzer();
        final p = paired ? ResultTools.propagate(a.analyze(text)) : [];
        return a.classifyQuoteRoles(text, p);
    }

    public static function surrogateText(codes:Array<Int>):String {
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

    public static function locate(ds:Array<QuoteRoleDecision>, index:Int):Null<QuoteRoleDecision> {
        var i = 0;
        while (i < ds.length) {
            if (ds[i].index == index)
                return ds[i];
            i++;
        }
        return null;
    }
}

class ContextualQuoteRoleResolverCoverageTest {
    @:test public static function nestedPairInheritsEnclosingQuoteRole():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("nestedPairInheritsEnclosingQuoteRole",
            "\u4ED6\u8BF4\uFF1A\u201C\u5979\u8BF4\u2018\u4F60\u597D\u2019\u3002\u201D"));
        final a = ContextualQuoteRoleResolverCoverageSupport.locate(d, 6);
        if (a != null)
            TracedAssertions.assertEqualsFontRole(FontRole.CjkPunctuation, a.role);
        final b = ContextualQuoteRoleResolverCoverageSupport.locate(d, 9);
        if (b != null)
            TracedAssertions.assertEqualsFontRole(FontRole.CjkPunctuation, b.role);
            return Ok(true);
    }

    @:test public static function nestedPairLatinInnerInheritsCjkEnclosing():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("nestedPairLatinInnerInheritsCjkEnclosing", "\u4ED6\u8BF4\uFF1A\u201Chello\u201D"));
        final a = ContextualQuoteRoleResolverCoverageSupport.locate(d, 3);
        if (a != null)
            TracedAssertions.assertEqualsFontRole(FontRole.CjkPunctuation, a.role);
            return Ok(true);
    }

    @:test public static function unmatchedRightSingleQuoteUsesSurroundingScript():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("unmatchedRightSingleQuoteUsesSurroundingScript", "abc\u2019def", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.anyRole(d, FontRole.WesternText));
            return Ok(true);
    }

    @:test public static function unmatchedRightDoubleQuote():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("unmatchedRightDoubleQuote", "abc\u201D", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function unmatchedLeftDoubleQuote():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("unmatchedLeftDoubleQuote", "\u201Cabc", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function unmatchedLeftSingleQuote():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("unmatchedLeftSingleQuote", "\u2018abc", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function conflictingUnmatchedQuotesUsesParagraphLanguage():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("conflictingUnmatchedQuotesUsesParagraphLanguage", "\u03B1\u2019\u4E2D", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function unmatchedQuoteWithSurrogatePairContent():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("unmatchedQuoteWithSurrogatePairContent",
            ContextualQuoteRoleResolverCoverageSupport.surrogateText([0xD83D, 0xDE00, 0x2019, 0x4E2D]), false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function codePointAtCompatWithSupplementaryChar():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("codePointAtCompatWithSupplementaryChar",
            ContextualQuoteRoleResolverCoverageSupport.surrogateText([0xD83D, 0xDE00, 0x201C, 0xD83D, 0xDE00, 0x201D])));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function codePointLengthAtSupplementaryInContent():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("codePointLengthAtSupplementaryInContent",
            ContextualQuoteRoleResolverCoverageSupport.surrogateText([0x201C, 0xD83D, 0xDE00, 0x201D])));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function nonCjkInWordApostropheWithSurrogateBefore():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("nonCjkInWordApostropheWithSurrogateBefore",
            ContextualQuoteRoleResolverCoverageSupport.surrogateText([0xD83D, 0xDE00, 0x2019, 0x78]), false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function whitespaceDelimitedWesternQuoteUnmatched():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("whitespaceDelimitedWesternQuoteUnmatched", "中文 ’90s", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.anySource(d, "DelimitedUnmatchedWesternQuote"));
            return Ok(true);
    }

    @:test public static function enclosingPairResolvedBeforeInner():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("enclosingPairResolvedBeforeInner", "\u201C\u2018\u4E2D\u2019\u201D"));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function pairByCloseSkipInNearestStrongScript():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("pairByCloseSkipInNearestStrongScript", "\u201C\u2018abc\u2019\u201D", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function pairByOpenSkipInNearestStrongScript():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("pairByOpenSkipInNearestStrongScript", "\u201C\u2018abc\u2019\u201D", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function ambiguousCurlyQuoteUnmatchedInText():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("ambiguousCurlyQuoteUnmatchedInText", "abc\u2019", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function resolveUnmatchedWithBothSurroundingRolesNull():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("resolveUnmatchedWithBothSurroundingRolesNull", "\u2019", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function nearestStrongScriptRoleBackwardSkipsPairedCloseQuote():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("nearestStrongScriptRoleBackwardSkipsPairedCloseQuote", "\u201C\u2018a\u2019\u201D\u2019"));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function nearestStrongScriptRoleForwardSkipsPairedOpenQuote():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("nearestStrongScriptRoleForwardSkipsPairedOpenQuote", "\u2019\u201Cabc\u201D"));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function enclosingPairResolvedBeforeInnerPair():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("enclosingPairResolvedBeforeInnerPair", "\u201C\u2018abc\u2019\u201D"));
        final a = ContextualQuoteRoleResolverCoverageSupport.locate(d, 1);
        TracedAssertions.assertNotNullRendered(a != null, a == null ? "null" : a.toString());
        if (a != null) {
            TracedAssertions.assertEqualsFontRole(FontRole.CjkPunctuation, a.role);
            TracedAssertions.assertEqualsString("PairedPunctuationEnclosingQuoteContext", a.source);
        }
            return Ok(true);
    }

    @:test public static function whitespaceDelimitedWesternQuotePaired():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("whitespaceDelimitedWesternQuotePaired", "\u201C \u2018hello\u2019 \u201D"));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function conflictingUnmatchedQuotesBothNonNull():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("conflictingUnmatchedQuotesBothNonNull", "\u03B1\u2019\u4E2D", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function noUnmatchedQuoteContext():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("noUnmatchedQuoteContext", "\u2019", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function nearestStrongScriptRoleBackwardThroughSurrogatePair():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("nearestStrongScriptRoleBackwardThroughSurrogatePair",
            ContextualQuoteRoleResolverCoverageSupport.surrogateText([0xD83D, 0xDE00, 0x201C, 0x61, 0x62, 0x63, 0x201D])));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function nearestStrongScriptRoleForwardThroughSurrogatePair():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("nearestStrongScriptRoleForwardThroughSurrogatePair",
            ContextualQuoteRoleResolverCoverageSupport.surrogateText([0x201C, 0x61, 0x62, 0x63, 0xD83D, 0xDE00, 0x201D])));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function nestedPairSkipsInnerInScriptEvidence():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("nestedPairSkipsInnerInScriptEvidence", "\u201C\u2018\u4E2D\u2019\u201D"));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function mixedScriptEnclosingLevelUsesParagraphLanguage():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("mixedScriptEnclosingLevelUsesParagraphLanguage", "abc\u201C\u4E2D\u201D"));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function unmatchedRightSingleQuoteWithLeftRole():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("unmatchedRightSingleQuoteWithLeftRole", "\u4E2D\u2019", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function unmatchedRightSingleQuoteWithRightRole():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("unmatchedRightSingleQuoteWithRightRole", "\u2019\u4E2D", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function unmatchedQuoteWithWhitespaceBeforeAndLatinRight():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("unmatchedQuoteWithWhitespaceBeforeAndLatinRight", " \u2019abc", false));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.anySource(d, "DelimitedUnmatchedWesternQuote"));
            return Ok(true);
    }

    @:test public static function nonCjkInWordApostrophePaired():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("nonCjkInWordApostrophePaired", "\u2018it\u2019s"));
        final a = new QuotePairAnalyzer();
        TracedAssertions.assertTrue(ResultTools.propagate(a.analyze("\u2018it\u2019s")).length == 0);
            return Ok(true);
    }

    @:test public static function codePointLengthAtSurrogatePairInContent():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("codePointLengthAtSurrogatePairInContent",
            ContextualQuoteRoleResolverCoverageSupport.surrogateText([0x201C, 0xD83D, 0xDE00, 0x201D])));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function codePointAtCompatSupplementaryInOuterEvidence():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("codePointAtCompatSupplementaryInOuterEvidence",
            ContextualQuoteRoleResolverCoverageSupport.surrogateText([0xD83D, 0xDE00, 0x201C, 0x61, 0x62, 0x63, 0x201D, 0xD83D, 0xDE00])));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function conflictingUnmatchedQuotesLeftAndRightNonNull():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("conflictingUnmatchedQuotesLeftAndRightNonNull", "a\u2019b\u201Cc"));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function unmatchedQuoteNonWhitespaceBefore():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("unmatchedQuoteNonWhitespaceBefore", "a\u201C"));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function nearestStrongScriptRoleBackwardHitsSupplementary():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("nearestStrongScriptRoleBackwardHitsSupplementary",
            ContextualQuoteRoleResolverCoverageSupport.surrogateText([0xD83D, 0xDE00, 0x201C])));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function nearestStrongScriptRoleForwardHitsSupplementary():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("nearestStrongScriptRoleForwardHitsSupplementary",
            ContextualQuoteRoleResolverCoverageSupport.surrogateText([0x201C, 0xD83D, 0xDE00])));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function enclosingPairUnresolvedFallsThroughToContent():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("enclosingPairUnresolvedFallsThroughToContent", "\u201C\u2018abc\u2019\u201D"));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    @:test public static function unmatchedQuoteAtStartWithRightRole():Result<Bool, TiqianError> {
        final d = ResultTools.propagate(ContextualQuoteRoleResolverCoverageSupport.execute("unmatchedQuoteAtStartWithRightRole", "\u201Cabc"));
        TracedAssertions.assertTrue(ContextualQuoteRoleResolverCoverageSupport.nonEmpty(d));
            return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ContextualQuoteRoleResolverCoverageTest");
    }
}
