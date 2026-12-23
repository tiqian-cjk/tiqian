package org.tiqian.layout;

import std.Result;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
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

    public static function role(label:String, text:String, expected:String):Result<Bool, TiqianError> {
        final pairs = ResultTools.propagate(a().analyze(text));
        final roles = ResultTools.propagate(a().classifyPairs(text, pairs));
        TracedAssertions.assertEqualsString(expected, sig(text, roles), label);
        return Ok(true);
    }

    public static function decisions(text:String):Result<Array<QuotePairAnalyzer.QuoteRoleDecision>, TiqianError> {
        final pairs = ResultTools.propagate(a().analyze(text));
        return a().classifyQuoteRoles(text, pairs);
    }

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

    public static function pairRole(name:String, text:String, indexes:Array<Int>, expected:FontRole):Result<Bool, TiqianError> {
        rec(name);
        final pairs = ResultTools.propagate(a().analyze(text));
        final r = ResultTools.propagate(a().classifyPairs(text, pairs));
        var i = 0;
        while (i < indexes.length) {
            TracedAssertions.assertEqualsFontRole(expected, r.get(indexes[i]));
            i++;
        }
        return Ok(true);
    }
}
