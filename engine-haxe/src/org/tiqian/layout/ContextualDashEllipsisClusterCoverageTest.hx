package org.tiqian.layout;

import org.tiqian.core.CoreTestSupport;

import org.tiqian.core.*;
import org.tiqian.font.FontRole;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;
import std.Test;

class ContextualDashEllipsisClusterCoverageTestSupport {
    public static function singleMark(d:std.ReadOnlyArray<FontDecisionInfo>):Null<FontDecisionInfo> {
        for (i in 0...d.length)
            if (d[i].sourceText.indexOf("\u2014") >= 0)
                return d[i];
        Test.fail("no fontDecision with sourceText containing dash");
        return null;
    }

    public static function dashSingles(d:std.ReadOnlyArray<FontDecisionInfo>):Array<FontDecisionInfo> {
        var a:Array<FontDecisionInfo> = [];
        for (i in 0...d.length)
            if (d[i].sourceText == "\u2014")
                a.push(d[i]);
        return a;
    }

    public static function layout(text:String, ?spans:Array<TextSpan>):LayoutResult {
        return CoreTestSupport.expectOk(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent(text, spans == null ? [] : spans), new TextStyle(),
            new ParagraphStyle(null, null, null, Ic.Zero), CoreTestSupport.layoutConstraints(1000.0))), "layout");
    }
}

class ContextualDashEllipsisClusterCoverageTest {
    @:test public static function latinDashRunAtParagraphEndStaysOneCluster():Void {
        var t = new TestTraceRecorder("ContextualDashEllipsisClusterCoverageTest");
        t.section("latinDashRunAtParagraphEndStaysOneCluster");
        var d = ContextualDashEllipsisClusterCoverageTestSupport.singleMark(ContextualDashEllipsisClusterCoverageTestSupport.layout("End\u2014\u2014")
            .debug.fontDecisions);
        if (d == null || d.sourceText != "\u2014\u2014" || d.role != Type.enumConstructor(FontRole.WesternText))
            Test.fail("latin dash cluster");
    }

    @:test public static function styleSpanInsideLatinDashRunSplitsTheCluster():Void {
        var t = new TestTraceRecorder("ContextualDashEllipsisClusterCoverageTest");
        t.section("styleSpanInsideLatinDashRunSplitsTheCluster");
        var r = ContextualDashEllipsisClusterCoverageTestSupport.layout("A\u2014\u2014B",
            [new TextSpan(CoreTestSupport.textRange(2, 3), new TextStyle(null, null, null, 700))]);
        var ds = ContextualDashEllipsisClusterCoverageTestSupport.dashSingles(r.debug.fontDecisions);
        if (ds.length != 2)
            Test.fail("dash split count");
        for (i in 0...ds.length)
            if (ds[i].role != Type.enumConstructor(FontRole.WesternText))
                Test.fail("dash split role");
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ContextualDashEllipsisClusterCoverageTest");
    }
}
