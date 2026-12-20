package org.tiqian.core;

import std.Result;

class UnicodeEastAsianSpacing {
    public static final DATA_REVISION:String = "draft-2024-12-16";
    public static final DATA_SOURCE:String = "https://www.unicode.org/reports/tr59/east-asian-spacing.txt";
    public static final DATA_SHA256:String = "49fe340a964a6e8e0ebc30099709c665cc6138d444b5c36dc336604047f1010f";
    public static final LANGUAGE_REGISTRY_REVISION:String = "2026-06-14";
    public static final LANGUAGE_REGISTRY_SOURCE:String = "https://www.iana.org/assignments/language-subtag-registry/language-subtag-registry";

    public static function isChineseLanguageContext(locale:String):Bool {
        final language:String = languageSubtag(locale);
        if (language == "zh") {
            return true;
        }
        return language == "cdo" || language == "cjy" || language == "cmn" || language == "cnp" || language == "cpx" || language == "csp"
            || language == "czh" || language == "czo" || language == "gan" || language == "hak" || language == "hnm" || language == "hsn"
            || language == "luh" || language == "lzh" || language == "mnp" || language == "nan" || language == "sjc" || language == "wuu" || language == "yue";
    }

    public static function propertyOf(codePoint:Int):Result<EastAsianSpacingValue, TiqianError> {
        var valErr:Null<TiqianError> = null;
        switch (validateScalar(codePoint)) {
            case Ok(_): valErr = null;
            case Err(err): valErr = err;
        }
        if (valErr != null)
            return Err(valErr);
        return EastAsianSpacingData.lookup(codePoint);
    }

    public static function resolvedForGraphemeCluster(graphemeCluster:String, locale:String):Result<EastAsianSpacingValue, TiqianError> {
        if (graphemeCluster.length == 0) {
            return Ok(EastAsianSpacingValue.Other);
        }
        var index:Int = 0;
        while (index < graphemeCluster.length) {
            final codePoint:Int = SourceInteractionBoundaries.codePointAtCompat(graphemeCluster, index, graphemeCluster.length);
            if (isEnclosingMark(codePoint)) {
                return Ok(EastAsianSpacingValue.Other);
            }
            final advance:Int = codePoint > 0xFFFF ? 2 : 1;
            index += advance;
        }
        var property:EastAsianSpacingValue = EastAsianSpacingValue.Other;
        var propErr:Null<TiqianError> = null;
        switch (propertyOf(SourceInteractionBoundaries.codePointAtCompat(graphemeCluster, 0, graphemeCluster.length))) {
            case Ok(value): property = value;
            case Err(err): propErr = err;
        }
        if (propErr != null)
            return Err(propErr);
        if (property == EastAsianSpacingValue.Conditional) {
            return Ok(isChineseLanguageContext(locale) ? EastAsianSpacingValue.Narrow : EastAsianSpacingValue.Other);
        }
        return Ok(property);
    }

    public static function resolvedEdges(text:String, locale:String):Result<EastAsianSpacingEdges, TiqianError> {
        if (text.length == 0) {
            return Ok(new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Other, false));
        }
        var range:Null<TextRange> = null;
        var rangeErr:Null<TiqianError> = null;
        switch (TextRange.create(0, text.length)) {
            case Ok(r): range = r;
            case Err(err): rangeErr = err;
        }
        if (rangeErr != null || range == null)
            return Err(rangeErr == null ? InvalidArgument("Invalid text range.") : rangeErr);
        final boundaries:Array<Int> = SourceInteractionBoundaries.interactionBoundaries(text, range);
        var index:Int = 0;
        var leading:EastAsianSpacingValue = EastAsianSpacingValue.Other;
        var trailing:EastAsianSpacingValue = EastAsianSpacingValue.Other;
        var containsWide:Bool = false;
        while (index + 1 < boundaries.length) {
            var value:EastAsianSpacingValue = EastAsianSpacingValue.Other;
            var valErr:Null<TiqianError> = null;
            switch (resolvedForGraphemeCluster(text.substring(boundaries[index], boundaries[index + 1]), locale)) {
                case Ok(v): value = v;
                case Err(err): valErr = err;
            }
            if (valErr != null)
                return Err(valErr);
            if (index == 0) {
                leading = value;
            }
            trailing = value;
            if (value == EastAsianSpacingValue.Wide) {
                containsWide = true;
            }
            index += 1;
        }
        return Ok(new EastAsianSpacingEdges(leading, trailing, containsWide));
    }

    private static function validateScalar(codePoint:Int):Result<Bool, TiqianError> {
        if (codePoint < 0 || codePoint > 0x10FFFF) {
            return Err(InvalidArgument("Not a Unicode scalar value: " + codePoint));
        }
        if (codePoint >= 0xD800 && codePoint <= 0xDFFF) {
            return Err(InvalidArgument("Surrogate is not a Unicode scalar value: " + codePoint));
        }
        return Ok(true);
    }

    private static function languageSubtag(locale:String):String {
        var end:Int = locale.indexOf("-");
        final underscore:Int = locale.indexOf("_");
        if (end < 0 || (underscore >= 0 && underscore < end)) {
            end = underscore;
        }
        if (end < 0) {
            end = locale.length;
        }
        return locale.substring(0, end).toLowerCase();
    }

    private static function isEnclosingMark(codePoint:Int):Bool {
        return codePoint == 0x0488
            || codePoint == 0x0489
            || codePoint == 0x1ABE
            || (codePoint >= 0x20DD && codePoint <= 0x20E0)
            || (codePoint >= 0xA670 && codePoint <= 0xA672)
            || (codePoint >= 0xA674 && codePoint <= 0xA67D);
    }
}
