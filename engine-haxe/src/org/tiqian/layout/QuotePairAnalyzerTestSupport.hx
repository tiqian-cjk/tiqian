package org.tiqian.layout;

import std.Result;
import org.tiqian.core.TextRange;
import org.tiqian.font.CjkFontRoleClassifier;
import org.tiqian.font.FontRole;
import org.tiqian.font.FontRoleContext;
import org.tiqian.layout.QuotePairAnalyzer.QuotePair;
import org.tiqian.layout.QuotePairAnalyzer.QuoteType;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

class QuotePairAnalyzerTestSupport {
    public static function rec(name:String):Void
        new TestTraceRecorder("QuotePairAnalyzerTest").section(name);

    public static function a():QuotePairAnalyzer
        return new QuotePairAnalyzer();

    public static function sig(text:String, roles:std.SortedMap<Int, FontRole>):String {
        var out = "";
        var i = 0;
        while (i < text.length) {
            var c = text.charCodeAt(i);
            if (c == 0x2018 || c == 0x2019 || c == 0x201C || c == 0x201D) {
                var r = roles.get(i);
                out += r == FontRole.WesternText ? "L" : r == FontRole.CjkPunctuation ? "C" : "?";
            }
            i++;
        }
        return out;
    }

    public static function analyzeOk(text:String):Array<QuotePair> {
        switch (a().analyze(text)) {
            case Ok(pairs):
                return pairs;
            case Err(e):
                TracedAssertions.fail(Std.string(e));
                return [];
        }
    }

    public static function classifyPairsOk(text:String, pairs:Array<QuotePairAnalyzer.QuotePair>,
            ?context:Null<FontRoleContext>):std.SortedMap<Int, FontRole> {
        switch (a().classifyPairs(text, pairs, context)) {
            case Ok(m):
                return m;
            case Err(e):
                TracedAssertions.fail(Std.string(e));
                return std.SortedMap.builder().build();
        }
    }

    public static function classifyRolesOk(text:String, pairs:Array<QuotePairAnalyzer.QuotePair>,
            ?context:Null<FontRoleContext>):Array<QuotePairAnalyzer.QuoteRoleDecision> {
        switch (a().classifyQuoteRoles(text, pairs, context)) {
            case Ok(ds):
                return ds;
            case Err(e):
                TracedAssertions.fail(Std.string(e));
                return [];
        }
    }

    public static function role(label:String, text:String, expected:String):Void {
        TracedAssertions.assertEqualsString(expected, sig(text, classifyPairsOk(text, analyzeOk(text))), label);
    }

    public static function decisions(text:String):Array<QuotePairAnalyzer.QuoteRoleDecision>
        return classifyRolesOk(text, analyzeOk(text));

    public static function renderDecisions(values:Array<QuotePairAnalyzer.QuoteRoleDecision>):String {
        var out = "[";
        var i = 0;
        while (i < values.length) {
            if (i > 0)
                out += ", ";
            out += values[i].toString();
            i++;
        }
        return out + "]";
    }

    public static function pairRole(name:String, text:String, indexes:Array<Int>, expected:FontRole):Void {
        rec(name);
        var r = classifyPairsOk(text, analyzeOk(text));
        var i = 0;
        while (i < indexes.length) {
            TracedAssertions.assertEqualsFontRole(expected, r.get(indexes[i]));
            i++;
        }
    }
}
