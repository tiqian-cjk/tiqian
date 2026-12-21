package org.tiqian.core;

import std.Result;

/** Unicode 18 Number membership for contextual punctuation policies. */
class UnicodeNumber {
    public static function contains(codePoint:Int):Result<Bool, TiqianError> {
        if (codePoint < 0 || codePoint > 0x10FFFF) {
            return Err(InvalidArgument("Not a Unicode scalar value: " + codePoint));
        }
        if (codePoint >= 0xD800 && codePoint <= 0xDFFF) {
            return Err(InvalidArgument("Surrogate is not a Unicode scalar value: " + codePoint));
        }
        return Ok(UnicodeNumberData.contains(codePoint));
    }
}
