package org.tiqian.linebreak;

import org.tiqian.core.TiqianIllegalArgumentException;
import org.tiqian.core.TextRangeError;

enum UnicodePunctuationLineBreakClass {
    BreakAfter;
    BreakBoth;
    ClosePunctuation;
    CloseParenthesis;
    Exclamation;
    HyphenHH;
    Hyphen;
    Inseparable;
    InfixNumericSeparator;
    Nonstarter;
    OpenPunctuation;
    Quotation;
    SymbolsAllowingBreakAfter;
    Other;
}

class UnicodePunctuationLineBreak {
    public static inline final DATA_REVISION:String = "18.0.0";
    public static inline final DATA_SOURCE:String = "https://www.unicode.org/Public/18.0.0/ucd/LineBreak.txt";
    public static inline final DATA_SHA256:String = "ae8cf1970c73f3f1a12d77852df96c4b2b1723ca8b388e36bb5739250c6849de";

    public static function classOf(codePoint:Int):UnicodePunctuationLineBreakClass {
        if (codePoint < 0 || codePoint > 0x10FFFF)
            throw new TiqianIllegalArgumentException(Message("Not a Unicode scalar value: " + codePoint));
        if (codePoint >= 0xD800 && codePoint <= 0xDFFF)
            throw new TiqianIllegalArgumentException(Message("Surrogate is not a Unicode scalar value: " + codePoint));
        final kind:Int = UnicodeLineBreakData.lookup(codePoint) & UnicodeLineBreakData.CLASS_MASK;
        if (kind == UnicodeLineBreakData.BA)
            return BreakAfter;
        if (kind == UnicodeLineBreakData.B2)
            return BreakBoth;
        if (kind == UnicodeLineBreakData.CL)
            return ClosePunctuation;
        if (kind == UnicodeLineBreakData.CP)
            return CloseParenthesis;
        if (kind == UnicodeLineBreakData.EX)
            return Exclamation;
        if (kind == UnicodeLineBreakData.HH)
            return HyphenHH;
        if (kind == UnicodeLineBreakData.HY)
            return Hyphen;
        if (kind == UnicodeLineBreakData.IN)
            return Inseparable;
        if (kind == UnicodeLineBreakData.IS)
            return InfixNumericSeparator;
        if (kind == UnicodeLineBreakData.NS)
            return Nonstarter;
        if (kind == UnicodeLineBreakData.OP)
            return OpenPunctuation;
        if (kind == UnicodeLineBreakData.QU)
            return Quotation;
        if (kind == UnicodeLineBreakData.SY)
            return SymbolsAllowingBreakAfter;
        return Other;
    }
}
