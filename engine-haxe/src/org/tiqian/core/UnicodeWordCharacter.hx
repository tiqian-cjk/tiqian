package org.tiqian.core;

import std.Result;

/** Stable Unicode 18 Letter/Mark/Number membership for lexical boundaries. */
class UnicodeWordCharacter {
    public static final DATA_REVISION:String = "18.0.0";
    public static final DATA_SOURCE:String = "https://www.unicode.org/Public/18.0.0/ucd/extracted/DerivedGeneralCategory.txt";
    public static final DATA_SHA256:String = "d6b151d2d40ee9b1876d26f417980f45ffae47b6055ccf7203cb31f07a030f94";

    public static function contains(codePoint:Int):Result<Bool, TiqianError> {
        if (codePoint < 0 || codePoint > 0x10FFFF) {
            return Err(InvalidArgument("Not a Unicode scalar value: " + codePoint));
        }
        if (codePoint >= 0xD800 && codePoint <= 0xDFFF) {
            return Err(InvalidArgument("Surrogate is not a Unicode scalar value: " + codePoint));
        }
        return Ok(UnicodeWordCharacterData.contains(codePoint));
    }
}
