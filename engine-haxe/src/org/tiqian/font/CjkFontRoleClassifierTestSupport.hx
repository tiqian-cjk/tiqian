package org.tiqian.font;
import org.tiqian.core.TextRange;

import org.tiqian.core.TiqianError;
import std.Result;
class CjkFontRoleClassifierTestSupport {
    public static function c(t:String, s:Int, e:Int):Result<FontRole, TiqianError>
        return Ok(new CjkFontRoleClassifier().classify(t, ResultTools.propagate(TextRange.create(s, e))));
}
