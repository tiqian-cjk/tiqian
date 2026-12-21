package org.tiqian.font;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
class FontRoleTailCoverageTest {
    @:test public static function supplementarySymbolIsUnknownBecauseItHasNoBmpCategory():Result<Bool, TiqianError> {
        new TestTraceRecorder("FontRoleTailCoverageTest").section("supplementarySymbolIsUnknownBecauseItHasNoBmpCategory");
        TracedAssertions.assertEqualsRendered("Unknown", Std.string(new CjkFontRoleClassifier().classify("𝐀", ResultTools.propagate(TextRange.create(0, 2)))));
    
        return Ok(true);
    }

    @:test public static function bmpMathAndCurrencySymbolsResolveToSymbolRole():Result<Bool, TiqianError> {
        new TestTraceRecorder("FontRoleTailCoverageTest").section("bmpMathAndCurrencySymbolsResolveToSymbolRole");
        var xs = ["±", "€"];
        var xi = 0;
        while (xi < xs.length) {
            var x = xs[xi];
            TracedAssertions.assertEqualsRendered("Symbol", Std.string(new CjkFontRoleClassifier().classify(x, ResultTools.propagate(TextRange.create(0, 1)))));
            xi++;
        }
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("FontRoleTailCoverageTest");
    }
}
