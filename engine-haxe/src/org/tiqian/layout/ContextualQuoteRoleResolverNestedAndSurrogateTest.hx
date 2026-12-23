package org.tiqian.layout;

import org.tiqian.core.TiqianError;

import std.Result;

import org.tiqian.font.FontRole;
import org.tiqian.font.FontRoleContext;
import org.tiqian.layout.QuotePairAnalyzer.QuoteRoleDecision;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

class ContextualQuoteRoleResolverNestedAndSurrogateSupport {
    public static function start(n:String):Void
        new TestTraceRecorder("ContextualQuoteRoleResolverNestedAndSurrogateTest").section(n);

    public static function decisionsResult(text:String, ?locale:String):Result<Array<QuoteRoleDecision>, TiqianError> {
        final c = locale == null ? new FontRoleContext() : new FontRoleContext(locale);
        final a = new QuotePairAnalyzer();
        switch (a.analyze(text)) {
            case Ok(pairs):
                return a.classifyQuoteRoles(text, pairs, c);
            case Err(e):
                return Err(e);
        }
    }

    public static function decisions(text:String, ?locale:String):Result<Array<QuoteRoleDecision>, TiqianError> {
        switch (decisionsResult(text, locale)) {
            case Ok(ds):
                return Ok(ds);
            case Err(e):
                Test.fail(Std.string(e));
                return Ok([]);
        }
    }

    public static function locate(ds:Array<QuoteRoleDecision>, i:Int):QuoteRoleDecision {
        var n = 0;
        while (n < ds.length) {
            if (ds[n].index == i)
                return ds[n];
            n++;
        }
        return ds[0];
    }

    public static function surrogateText(codes:Array<Int>):String {
        var s = "";
        var i = 0;
        while (i < codes.length) {
            s += String.fromCharCode(codes[i]);
            i++;
        }
        return s;
    }

    public static function assertIllegal<T>(f:() -> Result<T, TiqianError>):Void
        Test.expectErr(f());
}

class ContextualQuoteRoleResolverNestedAndSurrogateTest {
    @:test public static function nestedPairInsideNeutralEnclosingInheritsTheOuterQuotation():Result<Bool, TiqianError> {
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.start("nestedPairInsideNeutralEnclosingInheritsTheOuterQuotation");
        final d = ResultTools.propagate(ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisions("\u201C\u2014\u2018\u6587\u2019\u2014\u201D"));
        final outer = ContextualQuoteRoleResolverNestedAndSurrogateSupport.locate(d, 0);
        final inner = ContextualQuoteRoleResolverNestedAndSurrogateSupport.locate(d, 2);
        Test.equals("PairedPunctuationEnclosingQuoteContext", inner.source);
        Test.equals("quote-pair-inherits-enclosing-quotation", inner.reason);
        Test.equals(outer.role, inner.role);
        var has = false;
        var i = 0;
        while (i < d.length) {
            if (d[i].source == "DelimitedWesternQuotationRun")
                has = true;
            i++;
        }
        Test.ok(!has);
    
        return Ok(true);
    }

    @:test public static function spaceBeforeUnmatchedQuoteWithCjkRightSkipsTheDelimitedRule():Result<Bool, TiqianError> {
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.start("spaceBeforeUnmatchedQuoteWithCjkRightSkipsTheDelimitedRule");
        final d = ResultTools.propagate(ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisions(" \u2019\u4E2D"));
        final x = ContextualQuoteRoleResolverNestedAndSurrogateSupport.locate(d, 1);
        Test.equals("UnmatchedQuoteSurroundingScriptContext", x.source);
        Test.equals(FontRole.CjkPunctuation, x.role);
    
        return Ok(true);
    }

    @:test(except = ["swift", "rust"]) public static function leftwardScanFromALowSurrogateWalksEveryBacktrackArm():Result<Bool, TiqianError> {
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.start("leftwardScanFromALowSurrogateWalksEveryBacktrackArm");
        final s = ContextualQuoteRoleResolverNestedAndSurrogateSupport.surrogateText;
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.assertIllegal(() ->
            ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisionsResult(s([0xDC00, 0x201C])));
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.assertIllegal(() ->
            ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisionsResult(s([0x61, 0xDC00, 0x201C])));
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.assertIllegal(() ->
            ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisionsResult(s([0x78, 0xDC00, 0xDC00, 0x201C])));
        return Ok(true);
    }

    @:test public static function tabBeforeAWhollyWesternPairDelimitsLikeASpace():Result<Bool, TiqianError> {
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.start("tabBeforeAWhollyWesternPairDelimitsLikeASpace");
        final x = ContextualQuoteRoleResolverNestedAndSurrogateSupport.locate(ResultTools.propagate(ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisions("\t\u201Ca\u201D")),
            1);
        Test.equals("DelimitedWesternQuotationRun", x.source);
    
        return Ok(true);
    }

    @:test public static function spaceBeforeAPairWithNonWesternContentSkipsTheDelimitedRule():Result<Bool, TiqianError> {
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.start("spaceBeforeAPairWithNonWesternContentSkipsTheDelimitedRule");
        final x = ContextualQuoteRoleResolverNestedAndSurrogateSupport.locate(ResultTools.propagate(ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisions(" \u201C\u4E2D\u201D")),
            1);
        Test.equals("PairedPunctuationContentScriptContext", x.source);
        Test.equals(FontRole.CjkPunctuation, x.role);
    
        return Ok(true);
    }

    @:test public static function spaceBeforeAMixedContentPairReportsMixedContent():Result<Bool, TiqianError> {
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.start("spaceBeforeAMixedContentPairReportsMixedContent");
        final x = ContextualQuoteRoleResolverNestedAndSurrogateSupport.locate(ResultTools.propagate(ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisions(" \u201Ca\u4E2D\u201D")),
            1);
        Test.equals("ParagraphLanguageQuoteContext", x.source);
        Test.ok(x.reason.indexOf("mixed-quoted-content") >= 0, x.reason);
    
        return Ok(true);
    }

    @:test public static function mixedEnclosingLevelFallsBackToParagraphLanguage():Result<Bool, TiqianError> {
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.start("mixedEnclosingLevelFallsBackToParagraphLanguage");
        final x = ContextualQuoteRoleResolverNestedAndSurrogateSupport.locate(ResultTools.propagate(ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisions("a\u201C\u4E2D\u201D\u6587")),
            1);
        Test.equals("ParagraphLanguageQuoteContext", x.source);
        Test.ok(x.reason.indexOf("mixed-enclosing-level-script") >= 0, x.reason);
    
        return Ok(true);
    }

    @:test public static function nonChineseLocaleResolvesNeutralContextToWesternText():Result<Bool, TiqianError> {
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.start("nonChineseLocaleResolvesNeutralContextToWesternText");
        final d = ResultTools.propagate(ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisions("\u2019", "en-US"));
        final x = d[0];
        Test.equals(FontRole.WesternText, x.role);
        Test.ok(x.reason.indexOf("paragraph-language=en-US") >= 0);
    
        return Ok(true);
    }

    @:test public static function privateUseCharBeforeAQuoteFailsTheLowSurrogateRangeAbove():Result<Bool, TiqianError> {
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.start("privateUseCharBeforeAQuoteFailsTheLowSurrogateRangeAbove");
        final x = ContextualQuoteRoleResolverNestedAndSurrogateSupport.locate(ResultTools.propagate(ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisions("\uE000\u201C\u4E2D")),
            1);
        Test.equals("UnmatchedQuoteSurroundingScriptContext", x.source);
        Test.equals(FontRole.CjkPunctuation, x.role);
    
        return Ok(true);
    }

    @:test(except = ["swift", "rust"]) public static function highSurrogateAtTheContentEndHasNoRoomAndThrows():Result<Bool, TiqianError> {
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.start("highSurrogateAtTheContentEndHasNoRoomAndThrows");
        final s = ContextualQuoteRoleResolverNestedAndSurrogateSupport.surrogateText;
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.assertIllegal(() ->
            ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisionsResult(s([0x201C, 0xD83D, 0x201D])));
        return Ok(true);
    }

    @:test public static function siblingPairsInsideOneQuotationEachInheritTheOuterRole():Result<Bool, TiqianError> {
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.start("siblingPairsInsideOneQuotationEachInheritTheOuterRole");
        final d = ResultTools.propagate(ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisions("\u201C\u2018a\u2019\u2018b\u2019\u201D"));
        final a = ContextualQuoteRoleResolverNestedAndSurrogateSupport.locate(d, 1);
        final b = ContextualQuoteRoleResolverNestedAndSurrogateSupport.locate(d, 4);
        Test.equals("PairedPunctuationEnclosingQuoteContext", a.source);
        Test.equals("PairedPunctuationEnclosingQuoteContext", b.source);
        Test.equals(a.role, b.role);
    
        return Ok(true);
    }

    @:test(except = ["swift", "rust"]) public static function plainFollowerOfAHighSurrogateCountsAsOneUnit():Result<Bool, TiqianError> {
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.start("plainFollowerOfAHighSurrogateCountsAsOneUnit");
        final s = ContextualQuoteRoleResolverNestedAndSurrogateSupport.surrogateText;
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.assertIllegal(() ->
            ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisionsResult(s([0x201C, 0xD83D, 0x78, 0x201D])));
        return Ok(true);
    }

    @:test(except = ["swift", "rust"]) public static function privateUseFollowerOfAHighSurrogateCountsAsOneUnit():Result<Bool, TiqianError> {
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.start("privateUseFollowerOfAHighSurrogateCountsAsOneUnit");
        final s = ContextualQuoteRoleResolverNestedAndSurrogateSupport.surrogateText;
        ContextualQuoteRoleResolverNestedAndSurrogateSupport.assertIllegal(() ->
            ContextualQuoteRoleResolverNestedAndSurrogateSupport.decisionsResult(s([0x201C, 0xD83D, 0xE000, 0x201D])));
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ContextualQuoteRoleResolverNestedAndSurrogateTest");
    }
}
