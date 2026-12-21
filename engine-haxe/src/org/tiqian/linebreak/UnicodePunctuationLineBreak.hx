package org.tiqian.linebreak;

import std.Result;
import org.tiqian.core.TiqianError;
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

    public static function classOf(codePoint:Int):Result<UnicodePunctuationLineBreakClass, TiqianError> {
        if (codePoint < 0 || codePoint > 0x10FFFF)
            return Err(InvalidArgument("Not a Unicode scalar value: " + codePoint));
        if (codePoint >= 0xD800 && codePoint <= 0xDFFF)
            return Err(InvalidArgument("Surrogate is not a Unicode scalar value: " + codePoint));
        final kind:Int = UnicodeLineBreakData.lookup(codePoint) & UnicodeLineBreakData.CLASS_MASK;
        if (kind == UnicodeLineBreakData.BA)
            return Ok(BreakAfter);
        if (kind == UnicodeLineBreakData.B2)
            return Ok(BreakBoth);
        if (kind == UnicodeLineBreakData.CL)
            return Ok(ClosePunctuation);
        if (kind == UnicodeLineBreakData.CP)
            return Ok(CloseParenthesis);
        if (kind == UnicodeLineBreakData.EX)
            return Ok(Exclamation);
        if (kind == UnicodeLineBreakData.HH)
            return Ok(HyphenHH);
        if (kind == UnicodeLineBreakData.HY)
            return Ok(Hyphen);
        if (kind == UnicodeLineBreakData.IN)
            return Ok(Inseparable);
        if (kind == UnicodeLineBreakData.IS)
            return Ok(InfixNumericSeparator);
        if (kind == UnicodeLineBreakData.NS)
            return Ok(Nonstarter);
        if (kind == UnicodeLineBreakData.OP)
            return Ok(OpenPunctuation);
        if (kind == UnicodeLineBreakData.QU)
            return Ok(Quotation);
        if (kind == UnicodeLineBreakData.SY)
            return Ok(SymbolsAllowingBreakAfter);
        return Ok(Other);
    }
}
