package org.tiqian.font;
import org.tiqian.font.FontPolicy.FontRequest;
import org.tiqian.font.FontPolicy.FontRoleFns;
import org.tiqian.font.FontPolicy.FontCandidate;
import org.tiqian.font.FontPolicy.FontDecision;
import org.tiqian.core.TextRange;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;
import org.tiqian.font.FontMetrics.FontMetricsRequest;
import org.tiqian.font.FontMetrics.StubFontMetricsResolver;
import org.tiqian.font.FontMetrics.ScriptAwareFontMetricsNormalizer;
import org.tiqian.font.FontMetrics.FontMetricsNormalizationInput;

import org.tiqian.core.TiqianError;
import std.Result;
class FontPolicyCoverageTest {
    @:test public static function testCjkFontRoleClassifierAllRanges():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("FontPolicyCoverageTest");
        t.section("testCjkFontRoleClassifierAllRanges");
        final classifier = new CjkFontRoleClassifier();
        Test.equals(FontRole.CjkText, classifier.classify("\u3105", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.CjkText, classifier.classify("\u31A0", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.CjkText, classifier.classify("\u3400", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.CjkText, classifier.classify("\u4E00", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.CjkText, classifier.classify("\uF900", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.CjkText, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xD840, 0xDC00]), ResultTools.propagate(TextRange.create(0, 2))));
        Test.equals(FontRole.CjkText, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xD869, 0xDF00]), ResultTools.propagate(TextRange.create(0, 2))));
        Test.equals(FontRole.CjkText, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xD86D, 0xDF40]), ResultTools.propagate(TextRange.create(0, 2))));
        Test.equals(FontRole.CjkText, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xD86E, 0xDC20]), ResultTools.propagate(TextRange.create(0, 2))));
        Test.equals(FontRole.CjkText, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xD880, 0xDC00]), ResultTools.propagate(TextRange.create(0, 2))));
        Test.equals(FontRole.CjkText, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xD888, 0xDC00]), ResultTools.propagate(TextRange.create(0, 2))));
        final punct = [
            "\u3000", "\u2014", "\u2013", "\u203C", "\u2047", "\u2026", "\u2027", "\u22EF", "\u30FB", "\u2E3A", "\u00B7", "\u2022", "\uFF01", "\uFF1F",
            "\uFF0C", "\uFF0E", "\uFF0F", "\uFF1A", "\uFF1B", "\uFF08", "\uFF09", "\uFF5E"
        ];
        var i = 0;
        while (i < punct.length) {
            var ch = punct[i];
            Test.equals(FontRole.CjkPunctuation, classifier.classify(ch, ResultTools.propagate(TextRange.create(0, ch.length))), "Expected CjkPunctuation for " + ch);
            i++;
        }
        Test.equals(FontRole.WesternText, classifier.classify("a\u2019b", ResultTools.propagate(TextRange.create(1, 2))));
        Test.equals(FontRole.WesternText, classifier.classify("a\u201Db", ResultTools.propagate(TextRange.create(1, 2))));
        Test.equals(FontRole.CjkPunctuation, classifier.classify("\u2019b", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.CjkPunctuation, classifier.classify("a\u2019", ResultTools.propagate(TextRange.create(1, 2))));
        Test.equals(FontRole.CjkPunctuation, classifier.classify("\u4E2D\u2019\u6587", ResultTools.propagate(TextRange.create(1, 2))));
        Test.equals(FontRole.CjkPunctuation, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xD83D, 0xDE00, 0x2019, 'b'.code]), ResultTools.propagate(TextRange.create(2, 3))));
        Test.equals(FontRole.CjkPunctuation, classifier.classify(FontPolicyCoverageTestSupport.surrogateText(['A'.code, 0xDC00, 0x2019, 'b'.code]), ResultTools.propagate(TextRange.create(2, 3))));
        Test.equals(FontRole.CjkPunctuation, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xE000, 0xDC00, 0x2019, 'b'.code]), ResultTools.propagate(TextRange.create(2, 3))));
        Test.equals(FontRole.CjkPunctuation, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xDC00, 0x2019, 'b'.code]), ResultTools.propagate(TextRange.create(1, 2))));
        Test.equals(FontRole.CjkPunctuation, classifier.classify("\uE000\u2019b", ResultTools.propagate(TextRange.create(1, 2))));
        Test.equals(FontRole.CjkPunctuation, classifier.classify(FontPolicyCoverageTestSupport.surrogateText(['a'.code, 0x2019, 0xD83D, 0xDE00]), ResultTools.propagate(TextRange.create(1, 2))));
        Test.equals(FontRole.Unknown, classifier.classify("\uE000", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.WesternText, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xD804, 0xDC00]), ResultTools.propagate(TextRange.create(0, 2))));
        Test.equals(FontRole.WesternText, classifier.classify("A", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.WesternText, classifier.classify("z", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.WesternText, classifier.classify("0", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.WesternText, classifier.classify(" ", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.WesternText, classifier.classify("+", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.WesternText, classifier.classify("\u00C0", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.WesternText, classifier.classify("\u0150", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.Emoji, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xD83D, 0xDE00]), ResultTools.propagate(TextRange.create(0, 2))));
        Test.equals(FontRole.Symbol, classifier.classify("\u2260", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.Symbol, classifier.classify("\u20AC", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.Symbol, classifier.classify("\u02D8", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.Symbol, classifier.classify("\u00A9", ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.Unknown, classifier.classify("\u0001", ResultTools.propagate(TextRange.create(0, 1))));
    
        return Ok(true);
    }

    @:test(except = ["swift", "rust"]) public static function testCjkFontRoleClassifierLoneHighSurrogates():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("FontPolicyCoverageTest");
        t.section("testCjkFontRoleClassifierLoneHighSurrogates");
        final classifier = new CjkFontRoleClassifier();
        Test.equals(FontRole.Unknown, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xD800]), ResultTools.propagate(TextRange.create(0, 1))));
        Test.equals(FontRole.Unknown, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xD800, 'A'.code]), ResultTools.propagate(TextRange.create(0, 2))));
        Test.equals(FontRole.Unknown, classifier.classify(FontPolicyCoverageTestSupport.surrogateText([0xD800, 0xE000]), ResultTools.propagate(TextRange.create(0, 2))));
        return Ok(true);
    }

    @:test public static function testFontEnumsAndModels():Void {
        final t = new TestTraceRecorder("FontPolicyCoverageTest");
        t.section("testFontEnumsAndModels");
        final metricsPolicies = Type.allEnums(FontMetricsPolicy);
        var i = 0;
        while (i < metricsPolicies.length) {
            i++;
        }
        final baselinePolicies = Type.allEnums(BaselinePolicy);
        i = 0;
        while (i < baselinePolicies.length) {
            i++;
        }
        final punctuationPolicies = Type.allEnums(PunctuationFontPolicy);
        i = 0;
        while (i < punctuationPolicies.length) {
            i++;
        }
        final raw = new RawFontMetrics(16, 4, 2, RawTables, 14, 2);
        Test.equals(16.0, raw.ascent);
        Test.equals(4.0, raw.descent);
        Test.equals(2.0, raw.leading);
        Test.equals(14.0, raw.typoAscent);
        Test.equals(2.0, raw.typoDescent);
        final rawCopy = new RawFontMetrics(raw.ascent, raw.descent, raw.leading, raw.source, raw.typoAscent, raw.typoDescent);
        Test.equals(Std.string(raw), Std.string(rawCopy));
        Test.ok(Std.string(raw) == Std.string(rawCopy));
        final layout = new LayoutFontMetrics(14, 2, 0, IdeographicBox, Ideographic, IdeographicLow, IdeographicEmBox, RawTables, "test");
        Test.equals(14.0, layout.ascent);
        final layoutCopy = new LayoutFontMetrics(layout.ascent, layout.descent, layout.baselineOffset, layout.policy, layout.baselinePolicy,
            layout.baselineClass, layout.metricBox, layout.source, layout.reason);
        Test.equals(Std.string(layout), Std.string(layoutCopy));
        Test.ok(Std.string(layout) == Std.string(layoutCopy));
    }

    @:test public static function testFontMetricsRequestAndResolvers():Void {
        final t = new TestTraceRecorder("FontPolicyCoverageTest");
        t.section("testFontMetricsRequestAndResolvers");
        final request = new FontMetricsRequest("key1", 16, CjkText, "zh-Hans", ["FontA"], 700, true, "\u6D4B\u8BD5");
        Test.equals("key1", request.fontKey);
        Test.equals(16.0, request.fontSize);
        Test.equals(FontRole.CjkText, request.role);
        Test.equals("zh-Hans", request.locale);
        Test.equals((["FontA"] : std.ReadOnlyArray<String>), request.fontFamilies);
        Test.equals(700, request.fontWeight);
        Test.ok(request.italic);
        Test.equals("\u6D4B\u8BD5", request.faceSelectionText);
        final requestCopy = new FontMetricsRequest(request.fontKey, request.fontSize, request.role, request.locale,
            FontPolicyCoverageTestSupport.copyStrings(request.fontFamilies), request.fontWeight, request.italic, request.faceSelectionText);
        Test.equals(Std.string(request), Std.string(requestCopy));
        Test.ok(Std.string(request) == Std.string(requestCopy));
        final resolver = new StubFontMetricsResolver();
        final cjk = resolver.resolve(request);
        Test.equals(16 * 1.16, cjk.ascent);
        final typoAscent = cjk.typoAscent;
        Test.equals(16 * 0.88, typoAscent == null ? 0 : typoAscent);
        final punct = resolver.resolve(new FontMetricsRequest(request.fontKey, request.fontSize, CjkPunctuation, request.locale,
            FontPolicyCoverageTestSupport.copyStrings(request.fontFamilies), request.fontWeight, request.italic, request.faceSelectionText));
        Test.equals(16 * 1.16, punct.ascent);
        final latin = resolver.resolve(new FontMetricsRequest(request.fontKey, request.fontSize, WesternText, request.locale,
            FontPolicyCoverageTestSupport.copyStrings(request.fontFamilies), request.fontWeight, request.italic, request.faceSelectionText));
        Test.equals(16 * 0.8, latin.ascent);
        final symbol = resolver.resolve(new FontMetricsRequest(request.fontKey, request.fontSize, Symbol, request.locale,
            FontPolicyCoverageTestSupport.copyStrings(request.fontFamilies), request.fontWeight, request.italic, request.faceSelectionText));
        Test.equals(16 * 0.9, symbol.ascent);
        final emoji = resolver.resolve(new FontMetricsRequest(request.fontKey, request.fontSize, Emoji, request.locale,
            FontPolicyCoverageTestSupport.copyStrings(request.fontFamilies), request.fontWeight, request.italic, request.faceSelectionText));
        Test.equals(16 * 0.9, emoji.ascent);
        final unknown = resolver.resolve(new FontMetricsRequest(request.fontKey, request.fontSize, Unknown, request.locale,
            FontPolicyCoverageTestSupport.copyStrings(request.fontFamilies), request.fontWeight, request.italic, request.faceSelectionText));
        Test.equals(16 * 0.9, unknown.ascent);
    }

    @:test public static function testFontRequestAndRoles():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("FontPolicyCoverageTest");
        t.section("testFontRequestAndRoles");
        final request = new FontRequest(["Source Han Sans"], "zh-Hans", CjkText);
        Test.equals((["Source Han Sans"] : std.ReadOnlyArray<String>), request.preferredFamilies);
        Test.equals("zh-Hans", request.locale);
        Test.equals(FontRole.CjkText, request.role);
        final requestCopy = new FontRequest(request.preferredFamilies, request.locale, request.role);
        Test.equals(Std.string(request), Std.string(requestCopy));
        Test.ok(Std.string(request) == Std.string(requestCopy));
        final roles = Type.allEnums(FontRole);
        var i = 0;
        while (i < roles.length) {
            i++;
        }
        Test.ok(FontRoleFns.usesLatinFace(WesternText));
        Test.ok(!(FontRoleFns.usesLatinFace(CjkText)));
        Test.ok(!(FontRoleFns.usesLatinFace(CjkPunctuation)));
        Test.ok(!(FontRoleFns.usesLatinFace(Symbol)));
        Test.ok(!(FontRoleFns.usesLatinFace(Emoji)));
        Test.ok(!(FontRoleFns.usesLatinFace(Unknown)));
        Test.ok(FontRoleFns.fontRoleNameUsesLatinFace("WesternText"));
        Test.ok(!(FontRoleFns.fontRoleNameUsesLatinFace("CjkText")));
        Test.ok(!(FontRoleFns.fontRoleNameUsesLatinFace("Unknown")));
        Test.ok(!(FontRoleFns.fontRoleNameUsesLatinFace(null)));
        Test.ok(!(FontRoleFns.fontRoleNameUsesLatinFace("NotARole")));
        final candidate = new FontCandidate("cjk-key", "Source Han Sans", CjkText);
        Test.equals("cjk-key", candidate.key);
        Test.equals("Source Han Sans", candidate.family);
        Test.equals(FontRole.CjkText, candidate.role);
        final candidateCopy = new FontCandidate(candidate.key, candidate.family, candidate.role);
        Test.equals(Std.string(candidate), Std.string(candidateCopy));
        Test.ok(Std.string(candidate) == Std.string(candidateCopy));
        final decision = new FontDecision(ResultTools.propagate(TextRange.create(0, 1)), candidate, CjkText, "reason");
        Test.equals("TextRange(start=0, end=1)", Std.string(decision.range));
        Test.equals(Std.string(candidate), Std.string(decision.candidate));
        Test.equals(FontRole.CjkText, decision.role);
        Test.equals("reason", decision.reason);
        final decisionCopy = new FontDecision(decision.range, decision.candidate, decision.role, decision.reason);
        Test.equals(Std.string(decision), Std.string(decisionCopy));
        Test.ok(Std.string(decision) == Std.string(decisionCopy));
        final context = new FontRoleContext("zh-TW", "TW");
        Test.equals("zh-TW", context.locale);
        Test.equals("TW", context.regionHint);
        final contextCopy = new FontRoleContext(context.locale, context.regionHint);
        Test.equals(Std.string(context), Std.string(contextCopy));
        Test.ok(Std.string(context) == Std.string(contextCopy));
    
        return Ok(true);
    }

    @:test public static function testPreferCjkForAmbiguousPunctuationResolver():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("FontPolicyCoverageTest");
        t.section("testPreferCjkForAmbiguousPunctuationResolver");
        final resolver = new PreferCjkForAmbiguousPunctuationResolver("cjk-key", "latin-key", "symbol-key");
        var d = resolver.resolve("\u4E2D", ResultTools.propagate(TextRange.create(0, 1)), new FontRequest(["CustomCjk"], "zh-Hans", CjkText));
        Test.equals("cjk-key", d.candidate.key);
        Test.equals("CustomCjk", d.candidate.family);
        d = resolver.resolve("\u4E2D", ResultTools.propagate(TextRange.create(0, 1)), new FontRequest([], "zh-Hans", CjkPunctuation));
        Test.equals("cjk-key", d.candidate.family);
        d = resolver.resolve("A", ResultTools.propagate(TextRange.create(0, 1)), new FontRequest([], "en", WesternText));
        Test.equals("latin-key", d.candidate.key);
        d = resolver.resolve("\u00A9", ResultTools.propagate(TextRange.create(0, 1)), new FontRequest([], "en", Symbol));
        Test.equals("symbol-key", d.candidate.key);
        d = resolver.resolve(FontPolicyCoverageTestSupport.surrogateText([0xD83D, 0xDE00]), ResultTools.propagate(TextRange.create(0, 2)), new FontRequest([], "en", Emoji));
        Test.equals("symbol-key", d.candidate.key);
        d = resolver.resolve("\u0001", ResultTools.propagate(TextRange.create(0, 1)), new FontRequest([], "en", Unknown));
        Test.equals("symbol-key", d.candidate.key);
    
        return Ok(true);
    }

    @:test public static function testScriptAwareFontMetricsNormalizerBranches():Void {
        final t = new TestTraceRecorder("FontPolicyCoverageTest");
        t.section("testScriptAwareFontMetricsNormalizerBranches");
        final normalizer = new ScriptAwareFontMetricsNormalizer();
        final base = new FontMetricsRequest("key", 16, CjkText, "zh-Hans");
        final inputWithTypo = new FontMetricsNormalizationInput(base, new RawFontMetrics(18, 5, 0, RawTables, 14, 2));
        final typo = normalizer.normalize(inputWithTypo);
        Test.equals(14.0, typo.ascent);
        Test.equals(2.0, typo.descent);
        Test.equals("IdeographicBox", Std.string(typo.policy));
        Test.ok(typo.reason.indexOf("font-typo-box") >= 0);
        final inputPartialTypo1 = new FontMetricsNormalizationInput(base, new RawFontMetrics(18, 5, 0, RawTables, 14, null));
        final partial1 = normalizer.normalize(inputPartialTypo1);
        Test.equals(14.0, partial1.ascent);
        Test.equals(5.0, partial1.descent);
        Test.equals("Raw", Std.string(partial1.policy));
        Test.ok(partial1.reason.indexOf("hhea-fallback-no-os2") >= 0);
        final inputPartialTypo2 = new FontMetricsNormalizationInput(base, new RawFontMetrics(18, 5, 0, RawTables, null, 2));
        final partial2 = normalizer.normalize(inputPartialTypo2);
        Test.equals(18.0, partial2.ascent);
        Test.equals(2.0, partial2.descent);
        Test.equals("Raw", Std.string(partial2.policy));
        final inputNoTypo = new FontMetricsNormalizationInput(base, new RawFontMetrics(18, 5, 0, RawTables, null, null));
        final noTypo = normalizer.normalize(inputNoTypo);
        Test.equals(18.0, noTypo.ascent);
        Test.equals(5.0, noTypo.descent);
        Test.equals("Raw", Std.string(noTypo.policy));
        final inputLatin = new FontMetricsNormalizationInput(new FontMetricsRequest("key", 16, WesternText, "zh-Hans"), new RawFontMetrics(13, 3));
        final latin = normalizer.normalize(inputLatin);
        Test.equals(13.0, latin.ascent);
        Test.equals(3.0, latin.descent);
        Test.equals("Raw", Std.string(latin.policy));
        Test.equals("Alphabetic", Std.string(latin.baselinePolicy));
        final inputSymbol = new FontMetricsNormalizationInput(new FontMetricsRequest("key", 16, Symbol, "zh-Hans"), new RawFontMetrics(14, 4));
        final symbol = normalizer.normalize(inputSymbol);
        Test.equals(14.0, symbol.ascent);
        Test.equals("Raw", Std.string(symbol.policy));
        final inputCopy = new FontMetricsNormalizationInput(inputWithTypo.request, inputWithTypo.rawMetrics);
        Test.equals(Std.string(inputWithTypo), Std.string(inputCopy));
        Test.ok(Std.string(inputWithTypo) == Std.string(inputCopy));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("FontPolicyCoverageTest");
    }
}
