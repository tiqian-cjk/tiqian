package org.tiqian.layout;

import org.tiqian.clreq.KinsokuLevel;
import org.tiqian.core.*;
import org.tiqian.font.FontRole;
import org.tiqian.layout.LineBreaker.GreedyLineBreaker;
import org.tiqian.test.trace.*;

import org.tiqian.core.TiqianError;
import std.Result;
import std.Test;
import org.tiqian.test.TestHelpers;
class UnicodePunctuationBoundaryTest {
    @:test public static function westernBracketsTouchingCjkExposeAllFourStretchBoundaries():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("UnicodePunctuationBoundaryTest");
        t.section("westernBracketsTouchingCjkExposeAllFourStretchBoundaries");
        final text = "育(中文)后";
        final c = ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.clusters(text));
        final roles = [
            FontRole.CjkText,
            FontRole.WesternText,
            FontRole.CjkText,
            FontRole.CjkText,
            FontRole.WesternText,
            FontRole.CjkText
        ];
        Test.equals(TestHelpers.intSetValues(UnicodePunctuationBoundaryTestSupport.setInts([0, 1, 3, 4])), TestHelpers.intSetValues(UnicodePunctuationBoundaryResolver.resolveWesternBracketCjkInterCharBoundaries(text, c, roles)));
        final w = "A(B)C";
        Test.equals(TestHelpers.intSetValues(UnicodePunctuationBoundaryTestSupport.setInts([])), TestHelpers.intSetValues(UnicodePunctuationBoundaryResolver.resolveWesternBracketCjkInterCharBoundaries(w, ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.clusters(w, true)),
                UnicodePunctuationBoundaryTestSupport.roles(w, true))));
    
        return Ok(true);
    }

    @:test public static function westernClosingPunctuationCannotBeginAnAutomaticLine():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("UnicodePunctuationBoundaryTest");
        t.section("westernClosingPunctuationCannotBeginAnAutomaticLine");
        for (mi in 0...9) {
            final mark = UnicodePunctuationBoundaryTestSupport.markClosing(mi);
            for (bi in 0...UnicodePunctuationBoundaryTestSupport.breakers().length) {
                final b = UnicodePunctuationBoundaryTestSupport.breakers()[bi];
                final text = "中文" + mark + "文";
                final r = ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.layout(text, 32, b.breaker, KinsokuLevel.None));
                final ls = UnicodePunctuationBoundaryTestSupport.lines(r, text);
                var ok = true;
                for (x in ls)
                    if (StringTools.startsWith(x, mark))
                        ok = false;
                Test.ok(ok, b.label + " placed '" + mark + "' at line start: [" + ls.join(", ") + "]");
                var d = false;
                for (xi in 0...r.debug.contextualKinsokuDecisions.length) {
                    final x = r.debug.contextualKinsokuDecisions[xi];
                    if (x.sourceText == mark
                        && x.forbiddenPosition == "LineStart"
                        && StringTools.startsWith(x.reason, "Uax14WesternPunctuationBoundary:"))
                        d = true;
                }
                Test.ok(d, b.label + " '" + mark + "' decisions=" + r.debug.contextualKinsokuDecisions);
            }
        }
    
        return Ok(true);
    }

    @:test public static function westernOpeningBracketsCannotEndAnAutomaticLine():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("UnicodePunctuationBoundaryTest");
        t.section("westernOpeningBracketsCannotEndAnAutomaticLine");
        for (mi in 0...3) {
            final mark = UnicodePunctuationBoundaryTestSupport.markOpening(mi);
            for (bi in 0...UnicodePunctuationBoundaryTestSupport.breakers().length) {
                final b = UnicodePunctuationBoundaryTestSupport.breakers()[bi];
                final text = "ABCD" + mark + "E";
                final r = ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.layout(text, 40, b.breaker));
                var ok = true;
                for (x in UnicodePunctuationBoundaryTestSupport.lines(r, text))
                    if (StringTools.endsWith(x, mark))
                        ok = false;
                Test.ok(ok, b.label
                    + " placed '"
                    + mark
                    + "' at line end: ["
                    + UnicodePunctuationBoundaryTestSupport.lines(r, text).join(", ")
                    + "]");
                var d = false;
                for (xi in 0...r.debug.contextualKinsokuDecisions.length) {
                    final x = r.debug.contextualKinsokuDecisions[xi];
                    if (x.sourceText == mark && x.forbiddenPosition == "LineEnd" && x.reason == "Uax14WesternPunctuationBoundary:LB14")
                        d = true;
                }
                Test.ok(d, b.label + " '" + mark + "' decisions=" + r.debug.contextualKinsokuDecisions);
            }
        }
    
        return Ok(true);
    }

    @:test public static function unmatchedWesternCurlyDoubleQuotesRetainTheirDirection():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("UnicodePunctuationBoundaryTest");
        t.section("unmatchedWesternCurlyDoubleQuotesRetainTheirDirection");
        for (bi in 0...UnicodePunctuationBoundaryTestSupport.breakers().length) {
            final b = UnicodePunctuationBoundaryTestSupport.breakers()[bi];
            final a = "ABCD”E";
            final r = ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.layout(a, 32, b.breaker));
            var ok = true;
            for (x in UnicodePunctuationBoundaryTestSupport.lines(r, a))
                if (StringTools.startsWith(x, "”"))
                    ok = false;
            Test.ok(ok, b.label + " closing lines=[" + UnicodePunctuationBoundaryTestSupport.lines(r, a).join(", ") + "]");
            Test.equals("Uax14WesternPunctuationBoundary:LB19", UnicodePunctuationBoundaryTestSupport.findReason(r, "”", "LineStart"));
            final q = "ABCD“E";
            final z = ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.layout(q, 40, b.breaker));
            ok = true;
            for (x in UnicodePunctuationBoundaryTestSupport.lines(z, q))
                if (StringTools.endsWith(x, "“"))
                    ok = false;
            Test.ok(ok, b.label + " opening lines=[" + UnicodePunctuationBoundaryTestSupport.lines(z, q).join(", ") + "]");
            Test.equals("Uax14WesternPunctuationBoundary:LB19", UnicodePunctuationBoundaryTestSupport.findReason(z, "“", "LineEnd"));
        }
    
        return Ok(true);
    }

    @:test public static function unmatchedElisionApostropheBindsForwardInsteadOfBeingGuessedAsACloser():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("UnicodePunctuationBoundaryTest");
        t.section("unmatchedElisionApostropheBindsForwardInsteadOfBeingGuessedAsACloser");
        final r = ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.layout("AB ’90s", 16, new GreedyLineBreaker()));
        var start = false;
        for (xi in 0...r.debug.contextualKinsokuDecisions.length) {
            final x = r.debug.contextualKinsokuDecisions[xi];
            if (x.sourceText == "’" && x.forbiddenPosition == "LineStart")
                start = true;
        }
        Test.ok(!start);
        Test.equals("Uax14WesternPunctuationBoundary:LB19", UnicodePunctuationBoundaryTestSupport.findReason(r, "’", "LineEnd"));
    
        return Ok(true);
    }

    @:test public static function westernBaselineSurvivesClreqKinsokuNone():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("UnicodePunctuationBoundaryTest");
        t.section("westernBaselineSurvivesClreqKinsokuNone");
        final r = ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.layout("ABCD)E", 32, new GreedyLineBreaker(), KinsokuLevel.None));
        Test.equals("Uax14WesternPunctuationBoundary:LB13", UnicodePunctuationBoundaryTestSupport.findReason(r, ")", "LineStart"));
    
        return Ok(true);
    }

    @:test public static function bracketBoundariesRemainProtectedAcrossWesternSpaces():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("UnicodePunctuationBoundaryTest");
        t.section("bracketBoundariesRemainProtectedAcrossWesternSpaces");
        for (bi in 0...UnicodePunctuationBoundaryTestSupport.breakers().length) {
            final b = UnicodePunctuationBoundaryTestSupport.breakers()[bi];
            for (wi in 0...9) {
                final width = 48 + wi * 4;
                {
                    final o = "ABCD(  EFGH";
                    var ok = true;
                    for (x in UnicodePunctuationBoundaryTestSupport.lines(ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.layout(o, width, b.breaker)), o))
                        if (StringTools.endsWith(x, "("))
                            ok = false;
                    Test.ok(ok, b.label
                        + " width="
                        + width
                        + " left an opener before trailing spaces: ["
                        + UnicodePunctuationBoundaryTestSupport.lines(ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.layout(o, width, b.breaker)), o).join(", ")
                        + "]");
                    final c = "ABCD  )EFGH";
                    ok = true;
                    for (x in UnicodePunctuationBoundaryTestSupport.lines(ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.layout(c, width, b.breaker)), c))
                        if (StringTools.startsWith(x, ")"))
                            ok = false;
                    Test.ok(ok, b.label
                        + " width="
                        + width
                        + " left a closer after leading spaces: ["
                        + UnicodePunctuationBoundaryTestSupport.lines(ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.layout(c, width, b.breaker)), c).join(", ")
                        + "]");
                }
            }
        }
    
        return Ok(true);
    }

    @:test public static function pairedLatinCurlyQuotesKeepTheirContentAcrossBothLineEdges():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("UnicodePunctuationBoundaryTest");
        t.section("pairedLatinCurlyQuotesKeepTheirContentAcrossBothLineEdges");
        for (bi in 0...UnicodePunctuationBoundaryTestSupport.breakers().length) {
            final b = UnicodePunctuationBoundaryTestSupport.breakers()[bi];
            final a = "“ABCD”E";
            final r = ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.layout(a, 40, b.breaker));
            var ok = true;
            for (x in UnicodePunctuationBoundaryTestSupport.lines(r, a))
                if (StringTools.startsWith(x, "”"))
                    ok = false;
            Test.ok(ok, b.label + " closing lines=[" + UnicodePunctuationBoundaryTestSupport.lines(r, a).join(", ") + "]");
            Test.equals("Uax14WesternPunctuationBoundary:PairedClosingQuote", UnicodePunctuationBoundaryTestSupport.findReason(r, "”", "LineStart"));
            final q = "ABCD“E”";
            final z = ResultTools.propagate(UnicodePunctuationBoundaryTestSupport.layout(q, 40, b.breaker));
            ok = true;
            for (x in UnicodePunctuationBoundaryTestSupport.lines(z, q))
                if (StringTools.endsWith(x, "“"))
                    ok = false;
            Test.ok(ok, b.label + " opening lines=[" + UnicodePunctuationBoundaryTestSupport.lines(z, q).join(", ") + "]");
            Test.equals("Uax14WesternPunctuationBoundary:PairedOpeningQuote", UnicodePunctuationBoundaryTestSupport.findReason(z, "“", "LineEnd"));
        }
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("UnicodePunctuationBoundaryTest");
    }
}
