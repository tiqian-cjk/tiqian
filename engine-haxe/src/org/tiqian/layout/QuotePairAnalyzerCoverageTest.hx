package org.tiqian.layout;
import org.tiqian.layout.QuotePairAnalyzer.QuotePairAwareFontRoleClassifier;
import org.tiqian.core.TextRange;
import org.tiqian.font.CjkFontRoleClassifier;
import org.tiqian.font.FontRole;
import org.tiqian.font.FontRoleContext;
import org.tiqian.layout.QuotePairAnalyzer.QuoteType;
import org.tiqian.test.TestHelpers;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import org.tiqian.core.TiqianError;
import std.Result;
class QuotePairAnalyzerCoverageTest {
    @:test public static function deprecatedClassifyPairsWithFontRoleClassifierDelegates():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("deprecatedClassifyPairsWithFontRoleClassifierDelegates");
        var t = "\u4ED6\u8BF4\u201C\u4F60\u597D\u201D";
        final res = QuotePairAnalyzerCoverageTestSupport.a().classifyPairsWithClassifier(t, ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.a().analyze(t)), new CjkFontRoleClassifier());
        switch (res) {
            case Ok(m): TracedAssertions.assertEqualsFontRole(FontRole.CjkPunctuation, m.get(2));
            case Err(e): TracedAssertions.fail(Std.string(e));
        }
            return Ok(true);
    }

    @:test public static function deprecatedClassifyQuoteRolesWithFontRoleClassifierDelegates():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("deprecatedClassifyQuoteRolesWithFontRoleClassifierDelegates");
        var t = "\u4ED6\u8BF4\u201C\u4F60\u597D\u201D";
        final res = QuotePairAnalyzerCoverageTestSupport.a().classifyQuoteRolesWithClassifier(t, ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.a().analyze(t)), new CjkFontRoleClassifier());
        switch (res) {
            case Ok(ds): TracedAssertions.assertTrue(ds.length > 0);
            case Err(e): TracedAssertions.fail(Std.string(e));
        }
            return Ok(true);
    }

    @:test public static function codePointBeforeSurrogatePairReturnsSupplementary():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointBeforeSurrogatePairReturnsSupplementary");
        TracedAssertions.assertEquals(0, ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.a().analyze(TestHelpers.surrogateText([0xD83D, 0xDE00, 0x2019]))).length);
            return Ok(true);
    }

    @:test public static function codePointAtOrNullSurrogatePairReturnsSupplementary():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointAtOrNullSurrogatePairReturnsSupplementary");
        ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.nonEmpty(TestHelpers.surrogateText([0x2019, 0xD83D, 0xDE00])));
            return Ok(true);
    }

    @:test public static function codePointAtOrNullNonSurrogateReturnsSelf():Void {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointAtOrNullNonSurrogateReturnsSelf");
        switch (QuotePairAnalyzerCoverageTestSupport.a().classifyQuoteRoles("abc", [])) {
            case Ok(ds): TracedAssertions.assertTrue(ds.length == 0);
            case Err(e): TracedAssertions.fail(Std.string(e));
        }
    }

    @:test public static function codePointBeforeReturnsNullAtStart():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointBeforeReturnsNullAtStart");
        ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.nonEmpty("\u2019"));
            return Ok(true);
    }

    @:test public static function codePointBeforeReturnsSupplementaryForSurrogatePair():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointBeforeReturnsSupplementaryForSurrogatePair");
        ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.nonEmpty(TestHelpers.surrogateText([0xD83D, 0xDE00, 0x2019])));
            return Ok(true);
    }

    @:test public static function quotePairAwareFontRoleClassifierUsesOverride():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("quotePairAwareFontRoleClassifierUsesOverride");
        var b = std.SortedMap.builder();
        b.put(2, FontRole.WesternText);
        var c = new QuotePairAwareFontRoleClassifier(new CjkFontRoleClassifier(), b.build());
        TracedAssertions.assertEqualsFontRole(FontRole.WesternText, c.classify("ab", ResultTools.propagate(TextRange.create(0, 2)), new FontRoleContext()));
    
        return Ok(true);
    }

    @:test public static function quotePairAwareFontRoleClassifierDelegatesWhenNoOverride():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("quotePairAwareFontRoleClassifierDelegatesWhenNoOverride");
        var b = std.SortedMap.builder();
        var c = new CjkFontRoleClassifier();
        var w = new QuotePairAwareFontRoleClassifier(c, b.build());
        TracedAssertions.assertEqualsFontRole(c.classify("ab", ResultTools.propagate(TextRange.create(0, 2)), new FontRoleContext()),
            w.classify("ab", ResultTools.propagate(TextRange.create(0, 2)), new FontRoleContext()));
    
        return Ok(true);
    }

    @:test public static function doubleQuoteCloseWithEmptyStackIgnores():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("doubleQuoteCloseWithEmptyStackIgnores");
        TracedAssertions.assertEquals(0, ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.a().analyze("\u201D")).length);
            return Ok(true);
    }

    @:test public static function singleQuoteCloseWithEmptyStackIgnores():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("singleQuoteCloseWithEmptyStackIgnores");
        TracedAssertions.assertEquals(0, ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.a().analyze("\u2019")).length);
            return Ok(true);
    }

    @:test public static function inWordApostropheAfterSupplementaryDoesNotClose():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("inWordApostropheAfterSupplementaryDoesNotClose");
        ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.nonEmpty(TestHelpers.surrogateText([0xD83D, 0xDE00, 0x2019, 0x78])));
            return Ok(true);
    }

    @:test public static function codePointAtOrNullWithSupplementaryAfterQuote():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointAtOrNullWithSupplementaryAfterQuote");
        ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.nonEmpty(TestHelpers.surrogateText([0x61, 0x2019, 0xD83D, 0xDE00])));
            return Ok(true);
    }

    @:test public static function codePointBeforeWithHighSurrogateBeforeQuote():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointBeforeWithHighSurrogateBeforeQuote");
        ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.nonEmpty(TestHelpers.surrogateText([0xD83D, 0xDE00, 0x2019])));
            return Ok(true);
    }

    @:test(except = ["swift", "rust"]) public static function codePointBeforeWithLowSurrogateAtStart():Void {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointBeforeWithLowSurrogateAtStart");
        QuotePairAnalyzerCoverageTestSupport.failLow(TestHelpers.surrogateText([0xDC00, 0x2019]));
    }

    @:test(except = ["swift", "rust"]) public static function codePointBeforeWithLowSurrogateAfterNonHighSurrogate():Void {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointBeforeWithLowSurrogateAfterNonHighSurrogate");
        QuotePairAnalyzerCoverageTestSupport.failLow(TestHelpers.surrogateText([0x61, 0xDC00, 0x2019]));
    }

    @:test public static function codePointAtOrNullWithIndexOutOfRange():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointAtOrNullWithIndexOutOfRange");
        ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.nonEmpty("a\u2019"));
            return Ok(true);
    }

    @:test(except = ["swift", "rust"]) public static function codePointAtOrNullWithHighSurrogateAtEnd():Void {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointAtOrNullWithHighSurrogateAtEnd");
        QuotePairAnalyzerCoverageTestSupport.failLow(TestHelpers.surrogateText([0x2019, 0xD800]));
    }

    @:test(except = ["swift", "rust"]) public static function codePointAtOrNullWithHighSurrogateFollowedByNonLowSurrogate():Void {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointAtOrNullWithHighSurrogateFollowedByNonLowSurrogate");
        QuotePairAnalyzerCoverageTestSupport.failLow(TestHelpers.surrogateText([0x2019, 0xD800, 0x61]));
    }

    @:test public static function analyzeWithDoubleQuoteOpen():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("analyzeWithDoubleQuoteOpen");
        TracedAssertions.assertEquals(0, ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.a().analyze("\u201Cabc")).length);
            return Ok(true);
    }

    @:test public static function codePointAtOrNullHighSurrogateNotInRangeReturnsHigh():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointAtOrNullHighSurrogateNotInRangeReturnsHigh");
        ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.nonEmpty("x\u2019a"));
            return Ok(true);
    }

    @:test(except = ["swift", "rust"]) public static function codePointBeforeLowInRangeIndexGe2HighNotInRange():Void {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointBeforeLowInRangeIndexGe2HighNotInRange");
        QuotePairAnalyzerCoverageTestSupport.failLow(TestHelpers.surrogateText([0x61, 0xDC00, 0x2019]));
    }

    @:test public static function singleQuotePairMatch():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("singleQuotePairMatch");
        var p = ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.a().analyze("\u2018\u2019"));
        TracedAssertions.assertEquals(1, p.length);
        TracedAssertions.assertEqualsQuoteType(QuoteType.Single, p[0].quoteType);
            return Ok(true);
    }

    @:test(except = ["swift", "rust"]) public static function codePointAtOrNullLoneHighSurrogateAfterQuote():Void {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointAtOrNullLoneHighSurrogateAfterQuote");
        QuotePairAnalyzerCoverageTestSupport.failLow(TestHelpers.surrogateText([0x61, 0x2019, 0xD800, 0x61]));
    }

    @:test(except = ["swift", "rust"]) public static function codePointAtOrNullHighSurrogateAtStringEnd():Void {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointAtOrNullHighSurrogateAtStringEnd");
        QuotePairAnalyzerCoverageTestSupport.failLow(TestHelpers.surrogateText([0x61, 0x2019, 0xD800]));
    }

    @:test public static function analyzeWithAllQuoteTypes():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("analyzeWithAllQuoteTypes");
        TracedAssertions.assertEquals(2, ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.a().analyze("\u201C\u2018abc\u2019\u201D")).length);
            return Ok(true);
    }

    @:test public static function codePointBeforeNonSurrogateBmpChar():Result<Bool, TiqianError> {
        QuotePairAnalyzerCoverageTestSupport.rec("codePointBeforeNonSurrogateBmpChar");
        ResultTools.propagate(QuotePairAnalyzerCoverageTestSupport.nonEmpty("A\u2019"));
            return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("QuotePairAnalyzerCoverageTest");
    }

}
