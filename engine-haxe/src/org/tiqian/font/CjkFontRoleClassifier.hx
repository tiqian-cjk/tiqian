package org.tiqian.font;

import org.tiqian.font.FontRoleContext.FontRoleClassifier;
import org.tiqian.core.SourceInteractionBoundaries;

class CjkFontRoleClassifier implements FontRoleClassifier {
    public function new() {}

    public function classify(text:String, range:org.tiqian.core.TextRange, ?context:Null<FontRoleContext>):FontRole {
        final c = SourceInteractionBoundaries.codePointAtCompat(text, range.start, text.length);
        if (c == 0x2018 || c == 0x2019 || c == 0x201C || c == 0x201D) {
            var left = range.start - 1;
            if (left > 0 && text.charCodeAt(left) >= 0xDC00 && text.charCodeAt(left) <= 0xDFFF
                && text.charCodeAt(left - 1) >= 0xD800 && text.charCodeAt(left - 1) <= 0xDBFF)
                left--;
            return left >= 0 && range.end < text.length
                && isWesternNeighbor(SourceInteractionBoundaries.codePointAtCompat(text, left, range.start))
                && isWesternNeighbor(SourceInteractionBoundaries.codePointAtCompat(text, range.end, text.length))
                ? WesternText : CjkPunctuation;
        }
        if (c >= 0x20 && c <= 0x7E)
            return WesternText;
        if (c >= 0x3000 && c <= 0x303F || c == 0x2014 || c == 0x2013 || c == 0x203C || c == 0x2047 || c == 0x2026 || c == 0x2027 || c == 0x22EF
            || c == 0x30FB || c == 0x2E3A || c == 0x00B7 || c == 0x2022 || c == 0xFF01 || c == 0xFF1F || c == 0xFF0C || c == 0xFF0E || c == 0xFF0F
            || c == 0xFF1A || c == 0xFF1B || c == 0xFF08 || c == 0xFF09 || c == 0xFF5E)
            return CjkPunctuation;
        if (UnicodeEmojiPresentationData.contains(c))
            return Emoji;
        final value = UnicodeFontScriptClass.of(c);
        if (value == UnicodeFontScriptClass.EAST_ASIAN)
            return CjkText;
        if (UnicodeFontScriptClass.western(value))
            return WesternText;
        if (value == UnicodeFontScriptClass.RIGHT_TO_LEFT)
            return Unknown;
        // Mirrors Kotlin isSymbolCodePoint: toCharOrNull()?.category in {Sm, Sc, Sk, So},
        // so only the BMP classifies as Symbol; supplementary code points stay Unknown.
        if (c <= 0xFFFF && UnicodeSymbolData.contains(c))
            return Symbol;
        return Unknown;
    }

    static function isWesternNeighbor(c:Int):Bool {
        return (c >= 0x20 && c <= 0x7E) || UnicodeFontScriptClass.western(UnicodeFontScriptClass.of(c));
    }
}
