package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.font.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.test.TestHelpers;
import std.Test;

import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TiqianError;
import std.Result;
class ContextualDashEllipsisRoleResolverTestSupport {
    public static function role(r:FontRole):String
        return Type.enumConstructor(r);

    public static function fail(m:String):Void
        Test.fail(m);

    public static function one(r:ContextualDashEllipsisRoleResolver, s:String,
            c:Null<FontRoleContext> = null):Result<ContextualDashEllipsisRoleResolver.DashEllipsisRoleDecision, TiqianError> {
        var d = ResultTools.propagate(r.resolve(s, c));
        if (d.length != 1)
            ContextualDashEllipsisRoleResolverTestSupport.fail("expected one decision for " + s);
        return Ok(d[0]);
    }

    public static function allRole(d:Array<ContextualDashEllipsisRoleResolver.DashEllipsisRoleDecision>, r:FontRole):Bool {
        for (i in 0...d.length)
            if (d[i].role != r)
                return false;
        return true;
    }

    public static function allSource(d:Array<ContextualDashEllipsisRoleResolver.DashEllipsisRoleDecision>, s:String):Bool {
        for (i in 0...d.length)
            if (d[i].source != s)
                return false;
        return true;
    }

    public static function allReason(d:Array<ContextualDashEllipsisRoleResolver.DashEllipsisRoleDecision>, p:String):Bool {
        for (i in 0...d.length)
            if (!StringTools.startsWith(d[i].reason, p))
                return false;
        return true;
    }

    public static function render(d:Array<ContextualDashEllipsisRoleResolver.DashEllipsisRoleDecision>):String {
        var a:Array<String> = [];
        for (i in 0...d.length)
            a.push(Type.enumConstructor(d[i].role) + ":" + d[i].source + ":" + d[i].reason);
        return "[" + a.join(", ") + "]";
    }

    public static function layout(text:String, ?locale:String, ?spans:Array<TextSpan>):Result<LayoutResult, TiqianError> {
        return Ok(ResultTools.propagate(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent(text, spans == null ? [] : spans),
            new TextStyle(null, null, locale == null ? "zh-Hans" : locale), new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(1000.0))))));
    }

    public static function fontAt(r:LayoutResult, index:Int):Null<FontDecisionInfo> {
        for (i in 0...r.debug.fontDecisions.length) {
            var d = r.debug.fontDecisions[i];
            if (index >= d.range.start && index < d.range.end)
                return d;
        }
        Test.fail("no font decision at index " + index);
        return null;
    }
}

class ContextualDashEllipsisRoleResolverTest {
    @:test public static function resolvesBySurroundingScriptRatherThanMarkCount():Result<Bool, TiqianError> {
        var r = new ContextualDashEllipsisRoleResolver();
        var cases = [
            ["English \u2014 next", "WesternText"],
            ["\u2014 English", "WesternText"],
            ["A\u2014\u2014B", "WesternText"],
            ["Wait\u2026what", "WesternText"],
            ["Wait\u2026\u2026what", "WesternText"],
            ["\u4E2D\u6587\u2014\u4E0B\u53E5", "CjkPunctuation"],
            ["\u4E2D\u6587\u2014\u2014\u4E0B\u53E5", "CjkPunctuation"],
            ["\u4E2D\u6587\u2014123", "CjkPunctuation"],
            ["123\u2014English", "WesternText"],
            ["\u4E2D\u6587\u2026\u2026", "CjkPunctuation"],
            ["\u7B49\u7B49\u2026\u771F\u7684", "CjkPunctuation"],
            ["\u7B49\u7B49\u2026\u2026\u771F\u7684", "CjkPunctuation"]
        ];
        for (x in cases) {
            var d = ResultTools.propagate(ContextualDashEllipsisRoleResolverTestSupport.one(r, x[0]));
            if (ContextualDashEllipsisRoleResolverTestSupport.role(d.role) != x[1] || d.source != "DashEllipsisSurroundingScriptContext")
                ContextualDashEllipsisRoleResolverTestSupport.fail("wrong role/source for " + x[0]);
        }
            return Ok(true);
    }

    @:test public static function conflictingOrAbsentScriptFallsBackToParagraphLanguage():Result<Bool, TiqianError> {
        var r = new ContextualDashEllipsisRoleResolver();
        for (x in [["zh-Hans", "CjkPunctuation"], ["en-US", "WesternText"]]) {
            var c = new FontRoleContext(x[0]);
            for (s in ["\u4E2D\u6587\u2014English", "\u2026"]) {
                var d = ResultTools.propagate(ContextualDashEllipsisRoleResolverTestSupport.one(r, s, c));
                if (ContextualDashEllipsisRoleResolverTestSupport.role(d.role) != x[1]
                    || d.source != "ParagraphLanguageDashEllipsisContext")
                    ContextualDashEllipsisRoleResolverTestSupport.fail("fallback " + x[0]);
            }
        }
            return Ok(true);
    }

    @:test public static function decisionReasonNamesTheEvidenceShape():Result<Bool, TiqianError> {
        var r = new ContextualDashEllipsisRoleResolver();
        if (!StringTools.startsWith(ResultTools.propagate(ContextualDashEllipsisRoleResolverTestSupport.one(r, "A\u2014B")).reason, "matching-surrounding-script")
            || !StringTools.startsWith(ResultTools.propagate(ContextualDashEllipsisRoleResolverTestSupport.one(r, "\u4E2D\u6587\u2026\u2026")).reason, "only-left-strong-script")
            || !StringTools.startsWith(ResultTools.propagate(ContextualDashEllipsisRoleResolverTestSupport.one(r, "\u2014 English")).reason, "only-right-strong-script"))
            ContextualDashEllipsisRoleResolverTestSupport.fail("wrong evidence reason");
            return Ok(true);
    }

    @:test public static function mandatoryBreakStopsContextSearch():Result<Bool, TiqianError> {
        var d = ResultTools.propagate(ContextualDashEllipsisRoleResolverTestSupport.one(new ContextualDashEllipsisRoleResolver(), "\u2014\nEnglish", new FontRoleContext("zh-Hans")));
        if (d.role != CjkPunctuation
            || d.source != "ParagraphLanguageDashEllipsisContext"
            || !StringTools.startsWith(d.reason, "no-strong-script-context"))
            ContextualDashEllipsisRoleResolverTestSupport.fail("mandatory break did not stop search");
            return Ok(true);
    }

    @:test public static function linearContextIndexPreservesSupplementaryScriptEvidence():Result<Bool, TiqianError> {
        var a = TestHelpers.surrogateText([0xD840, 0xDC00]) + "\u2014123";
        var b = "123\u2014" + TestHelpers.surrogateText([0xD801, 0xDC00]);
        if (ResultTools.propagate(ContextualDashEllipsisRoleResolverTestSupport.one(new ContextualDashEllipsisRoleResolver(), a)).role != CjkPunctuation
            || ResultTools.propagate(ContextualDashEllipsisRoleResolverTestSupport.one(new ContextualDashEllipsisRoleResolver(), b)).role != WesternText)
            ContextualDashEllipsisRoleResolverTestSupport.fail("supplementary evidence");
            return Ok(true);
    }

    @:test public static function resolvesManyNeutralSeparatedRunsFromOneParagraphIndex():Result<Bool, TiqianError> {
        var s = "A";
        for (i in 0...2048)
            s += " \u2014 ";
        s += "B";
        var d = ResultTools.propagate(new ContextualDashEllipsisRoleResolver().resolve(s, new FontRoleContext("zh-Hans")));
        if (d.length != 2048 || !ContextualDashEllipsisRoleResolverTestSupport.allRole(d, WesternText))
            ContextualDashEllipsisRoleResolverTestSupport.fail("many runs");
            return Ok(true);
    }

    @:test public static function pairsParentheticalDashesAcrossInsertedContent():Result<Bool, TiqianError> {
        var d = ResultTools.propagate(new ContextualDashEllipsisRoleResolver().resolve("\u4ED6\u5F7B\u591C\u60F3Jessica\u2014\u2014Jessica\u662F\u4ED6\u7684\u524D\u5973\u53CB\u2014\u2014\u7761\u4E0D\u7740\u89C9", new FontRoleContext("zh-Hans")));
        if (d.length != 2
            || !ContextualDashEllipsisRoleResolverTestSupport.allRole(d, CjkPunctuation)
            || !ContextualDashEllipsisRoleResolverTestSupport.allSource(d, "ParagraphLanguageDashEllipsisContext")
            || !ContextualDashEllipsisRoleResolverTestSupport.allReason(d, "parenthetical-pair-conflicting-outer-script"))
            ContextualDashEllipsisRoleResolverTestSupport.fail("parenthetical conflict: " + ContextualDashEllipsisRoleResolverTestSupport.render(d));
            return Ok(true);
    }

    @:test public static function matchingOuterScriptResolvesTheParentheticalPairDirectly():Result<Bool, TiqianError> {
        var d = ResultTools.propagate(new ContextualDashEllipsisRoleResolver().resolve("word\u2014\u2014and stuff\u2014\u2014word"));
        if (d.length != 2
            || !ContextualDashEllipsisRoleResolverTestSupport.allRole(d, WesternText)
            || !ContextualDashEllipsisRoleResolverTestSupport.allSource(d, "ParentheticalDashPairContext"))
            ContextualDashEllipsisRoleResolverTestSupport.fail("matching pair");
            return Ok(true);
    }

    @:test public static function punctuationBetweenRunsKeepsThemIndependent():Result<Bool, TiqianError> {
        var d = ResultTools.propagate(new ContextualDashEllipsisRoleResolver().resolve("\u5730\u70B9\u2014\u2014\u5317\u4EAC\uFF0C\u65F6\u95F4\u2014\u2014\u660E\u5929", new FontRoleContext("zh-Hans")));
        if (d.length != 2
            || !ContextualDashEllipsisRoleResolverTestSupport.allRole(d, CjkPunctuation)
            || !ContextualDashEllipsisRoleResolverTestSupport.allSource(d, "DashEllipsisSurroundingScriptContext"))
            ContextualDashEllipsisRoleResolverTestSupport.fail("punctuation separation");
            return Ok(true);
    }

    @:test public static function symbolBetweenRunsKeepsThemIndependent():Result<Bool, TiqianError> {
        var d = ResultTools.propagate(new ContextualDashEllipsisRoleResolver().resolve("\u65F6\u4EF7\u2014\u2014$100\u2014\u2014\u5F88\u8D35", new FontRoleContext("zh-Hans")));
        if (d.length != 2 || !ContextualDashEllipsisRoleResolverTestSupport.allSource(d, "DashEllipsisSurroundingScriptContext"))
            ContextualDashEllipsisRoleResolverTestSupport.fail("symbol separation");
            return Ok(true);
    }

    @:test public static function unequalRunLengthsDoNotPair():Result<Bool, TiqianError> {
        var d = ResultTools.propagate(new ContextualDashEllipsisRoleResolver().resolve("\u60F3Jessica\u2014\u2014Jessica\u662F\u524D\u5973\u53CB\u2014\u7761\u4E0D\u7740", new FontRoleContext("zh-Hans")));
        if (d.length != 2 || d[0].role != WesternText || d[1].role != CjkPunctuation)
            ContextualDashEllipsisRoleResolverTestSupport.fail("unequal runs");
            return Ok(true);
    }

    @:test public static function ellipsisRunsNeverPair():Result<Bool, TiqianError> {
        var d = ResultTools.propagate(new ContextualDashEllipsisRoleResolver().resolve("\u60F3Jessica\u2026\u2026Jessica\u662F\u4ED6\u7684\u524D\u5973\u53CB\u2026\u2026\u7761\u4E0D\u7740", new FontRoleContext("zh-Hans")));
        if (d.length != 2 || d[0].role != WesternText || d[1].role != CjkPunctuation)
            ContextualDashEllipsisRoleResolverTestSupport.fail("ellipsis pair");
            return Ok(true);
    }

    @:test public static function mandatoryBreakBetweenRunsKeepsThemIndependent():Result<Bool, TiqianError> {
        var d = ResultTools.propagate(new ContextualDashEllipsisRoleResolver().resolve("\u60F3Jessica\u2014\u2014Jessica\n\u662F\u524D\u5973\u53CB\u2014\u2014\u7761\u4E0D\u7740", new FontRoleContext("zh-Hans")));
        if (d.length != 2 || d[0].role != WesternText || d[1].role != CjkPunctuation)
            ContextualDashEllipsisRoleResolverTestSupport.fail("break pair");
            return Ok(true);
    }
}
