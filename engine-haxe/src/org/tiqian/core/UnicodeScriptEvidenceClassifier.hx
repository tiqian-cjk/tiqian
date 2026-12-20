package org.tiqian.core;

import std.Result;

class UnicodeScriptEvidenceClassifier {
    public static final DATA_REVISION:String = "18.0.0";
    public static final DATA_SOURCE:String = "https://www.unicode.org/Public/18.0.0/ucd/Scripts.txt";
    public static final DATA_SHA256:String = "0071fd81b6aeae25f6e8bce8efec3066a6476a91b49bdb2f52dc76e817862a6a";

    public static function classify(codePoint:Int):Result<UnicodeScriptEvidence, TiqianError> {
        if (codePoint < 0 || codePoint > 0x10FFFF) {
            return Err(InvalidArgument("Not a Unicode scalar value: " + codePoint));
        }
        if (codePoint >= 0xD800 && codePoint <= 0xDFFF) {
            return Err(InvalidArgument("Surrogate is not a Unicode scalar value: " + codePoint));
        }
        return Ok(UnicodeScriptEvidenceData.classify(codePoint));
    }
}
