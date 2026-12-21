package org.tiqian.font;

import org.tiqian.core.TextRange;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import org.tiqian.core.TiqianError;
import std.Result;
class CjkFontRoleClassifierTest {
    @:test public static function classifiesAsciiBracketsAsLatin():Result<Bool, TiqianError> {
        new TestTraceRecorder("CjkFontRoleClassifierTest").section("classifiesAsciiBracketsAsLatin");
        var xs = ["(", ")", "[", "]", "{", "}", "中(文"];
        var xi = 0;
        while (xi < xs.length) {
            var x = xs[xi];
            final actualPropagated1 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c(x, x == "中(文" ? 1 : 0, x == "中(文" ? 2 : 1));
            TracedAssertions.assertEqualsRendered("WesternText", Std.string(actualPropagated1));
            xi++;
        }
    
        return Ok(true);
    }

    @:test public static function classifiesAsciiHyphenSlashTildeAsLatinRegardlessOfContext():Result<Bool, TiqianError> {
        new TestTraceRecorder("CjkFontRoleClassifierTest").section("classifiesAsciiHyphenSlashTildeAsLatinRegardlessOfContext");
        var xs = [
            "well-known",
            "https://example",
            "https://example",
            "中文/TERFism",
            "中文-中文",
            "中文~中文"
        ];
        var xi = 0;
        while (xi < xs.length) {
            var x = xs[xi];
            var p = xi == 0 ? 4 : (xi == 1 ? 6 : (xi == 2 ? 7 : 2));
            final actualPropagated2 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c(x, p, p + 1));
            TracedAssertions.assertEqualsRendered("WesternText", Std.string(actualPropagated2));
            xi++;
        }
    
        return Ok(true);
    }

    @:test public static function classifiesAsciiSymbolsAndPunctuationAsLatin():Result<Bool, TiqianError> {
        new TestTraceRecorder("CjkFontRoleClassifierTest").section("classifiesAsciiSymbolsAndPunctuationAsLatin");
        var xs = [
            "%", ".", ",", ":", ";", "!", "?", "#", "@", "&", "*", "+", "=", "<", ">", "|", "^", "_", "$", "'", "\""
        ];
        var xi = 0;
        while (xi < xs.length) {
            var x = xs[xi];
            final actualPropagated3 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c(x, 0, 1));
            TracedAssertions.assertEqualsRendered("WesternText", Std.string(actualPropagated3), "char=" + x);
            xi++;
        }
        final actualPropagated4 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("中%文", 1, 2));
        TracedAssertions.assertEqualsRendered("WesternText", Std.string(actualPropagated4));
    
        return Ok(true);
    }

    @:test public static function classifiesCjkPunctuation():Result<Bool, TiqianError> {
        new TestTraceRecorder("CjkFontRoleClassifierTest").section("classifiesCjkPunctuation");
        var a = ["……", "⋯⋯", "——", "⸺", "。", "・", "‧", "～", "／"];
        var i = 0;
        while (i < a.length) {
            var x = a[i];
            final actualPropagated5 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c(x, 0, 1));
            TracedAssertions.assertEqualsRendered("CjkPunctuation", Std.string(actualPropagated5));
            i++;
        }
    
        return Ok(true);
    }

    @:test public static function classifiesUnicodeScriptsByFontPolicy():Result<Bool, TiqianError> {
        new TestTraceRecorder("CjkFontRoleClassifierTest").section("classifiesUnicodeScriptsByFontPolicy");
        final east = ["𬺰", "𱍐", "丽", "𗀀", "𛅰", "𘬀", "あ", "Ａ", "９", "한", "ｰ"];
        for (i in 0...east.length) {
            final x = east[i];
            final actualPropagated6 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c(x, 0, x.length));
            TracedAssertions.assertEqualsRendered("CjkText", Std.string(actualPropagated6), x);
        }
        final west = ["ệ", "ɐ", "Ω", "я", "न"];
        for (i in 0...west.length) {
            final x = west[i];
            final actualPropagated7 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c(x, 0, x.length));
            TracedAssertions.assertEqualsRendered("WesternText", Std.string(actualPropagated7), x);
        }
        final actualPropagated8 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("я’Ω", 1, 2));
        TracedAssertions.assertEqualsRendered("WesternText", Std.string(actualPropagated8));
    
        return Ok(true);
    }

    @:test public static function classifiesCjkText():Result<Bool, TiqianError> {
        new TestTraceRecorder("CjkFontRoleClassifierTest").section("classifiesCjkText");
        final actualPropagated9 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("提", 0, 1));
        TracedAssertions.assertEqualsRendered("CjkText", Std.string(actualPropagated9));
    
        return Ok(true);
    }

    @:test public static function classifiesCurlyQuotesAsCjkAtTextBoundary():Result<Bool, TiqianError> {
        new TestTraceRecorder("CjkFontRoleClassifierTest").section("classifiesCurlyQuotesAsCjkAtTextBoundary");
        final actualPropagated10 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("“你好”", 0, 1));
        TracedAssertions.assertEqualsRendered("CjkPunctuation", Std.string(actualPropagated10));
        final actualPropagated11 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("“你好”", 3, 4));
        TracedAssertions.assertEqualsRendered("CjkPunctuation", Std.string(actualPropagated11));
    
        return Ok(true);
    }

    @:test public static function classifiesCurlyQuotesAsCjkInMixedContext():Result<Bool, TiqianError> {
        new TestTraceRecorder("CjkFontRoleClassifierTest").section("classifiesCurlyQuotesAsCjkInMixedContext");
        final actualPropagated12 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("他说“hello”", 2, 3));
        TracedAssertions.assertEqualsRendered("CjkPunctuation", Std.string(actualPropagated12));
        final actualPropagated13 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("他说“hello”", 8, 9));
        TracedAssertions.assertEqualsRendered("CjkPunctuation", Std.string(actualPropagated13));
    
        return Ok(true);
    }

    @:test public static function classifiesCurlyQuotesAsCjkWhenSurroundedByCjk():Result<Bool, TiqianError> {
        new TestTraceRecorder("CjkFontRoleClassifierTest").section("classifiesCurlyQuotesAsCjkWhenSurroundedByCjk");
        final actualPropagated14 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("他说“你好”", 2, 3));
        TracedAssertions.assertEqualsRendered("CjkPunctuation", Std.string(actualPropagated14));
        final actualPropagated15 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("他说“你好”", 5, 6));
        TracedAssertions.assertEqualsRendered("CjkPunctuation", Std.string(actualPropagated15));
        final actualPropagated16 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("他说‘你好’", 2, 3));
        TracedAssertions.assertEqualsRendered("CjkPunctuation", Std.string(actualPropagated16));
        final actualPropagated17 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("他说‘你好’", 5, 6));
        TracedAssertions.assertEqualsRendered("CjkPunctuation", Std.string(actualPropagated17));
    
        return Ok(true);
    }

    @:test public static function classifiesCurlyQuotesAsLatinWhenSurroundedByLatin():Result<Bool, TiqianError> {
        new TestTraceRecorder("CjkFontRoleClassifierTest").section("classifiesCurlyQuotesAsLatinWhenSurroundedByLatin");
        final actualPropagated18 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("said “hello” end", 5, 6));
        TracedAssertions.assertEqualsRendered("WesternText", Std.string(actualPropagated18));
        final actualPropagated19 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("said “hello” end", 11, 12));
        TracedAssertions.assertEqualsRendered("WesternText", Std.string(actualPropagated19));
        final actualPropagated20 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("it’s", 2, 3));
        TracedAssertions.assertEqualsRendered("WesternText", Std.string(actualPropagated20));
    
        return Ok(true);
    }

    @:test public static function classifiesWesternText():Result<Bool, TiqianError> {
        new TestTraceRecorder("CjkFontRoleClassifierTest").section("classifiesWesternText");
        final actualPropagated21 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("English", 0, 1));
        TracedAssertions.assertEqualsRendered("WesternText", Std.string(actualPropagated21));
    
        return Ok(true);
    }

    @:test public static function classifiesUnicodeEmojiPresentationWithoutReclassifyingPlainKeycapBases():Result<Bool, TiqianError> {
        new TestTraceRecorder("CjkFontRoleClassifierTest").section("classifiesUnicodeEmojiPresentationWithoutReclassifyingPlainKeycapBases");
        var xs = ["⌚", "🀄", "🫪"];
        var xi = 0;
        while (xi < xs.length) {
            var x = xs[xi];
            final actualPropagated22 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c(x, 0, x.length));
            TracedAssertions.assertEqualsRendered("Emoji", Std.string(actualPropagated22), x);
            xi++;
        }
        final actualPropagated23 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("1", 0, 1));
        TracedAssertions.assertEqualsRendered("WesternText", Std.string(actualPropagated23));
        final actualPropagated24 = ResultTools.propagate(CjkFontRoleClassifierTestSupport.c("❤", 0, 1));
        TracedAssertions.assertEqualsRendered("Symbol", Std.string(actualPropagated24));
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("CjkFontRoleClassifierTest");
    }
}
