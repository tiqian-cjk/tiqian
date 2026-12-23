package org.tiqian.layout;
import org.tiqian.core.Ic;
import org.tiqian.core.InlineBoxSpan;
import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.LayoutInput;
import org.tiqian.core.LayoutResult;
import org.tiqian.core.ParagraphStyle;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianTextContent;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.layout.PreparedParagraph.PreparedParagraphFns;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

import org.tiqian.core.TiqianError;
import std.Result;
class PreparedParagraphInlineEdgesTest {
    @:test public static function contentWithoutInlineBoxesOmitsInlineEdgesArray():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PreparedParagraphInlineEdgesTest");
        t.section("contentWithoutInlineBoxesOmitsInlineEdgesArray");
        final result:LayoutResult = ResultTools.propagate(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent("中文正文"), null,
            new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(320)))));
        final json = PreparedParagraphFns.toPreparedParagraphJson(result, true);
        Test.ok(!(json.indexOf("\"inlineEdges\":") >= 0), "no boxes, no edges: " + json);
    
        return Ok(true);
    }

    @:test public static function endOnlyInlineBoxEmitsEdgeWithoutInlineStartField():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PreparedParagraphInlineEdgesTest");
        t.section("endOnlyInlineBoxEmitsEdgeWithoutInlineStartField");
        final result:LayoutResult = ResultTools.propagate(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent("中文正文"), null,
            new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(320)), null, null, null, [new InlineBoxSpan(ResultTools.propagate(TextRange.create(0, 2)), 0, 4)])));
        final json = PreparedParagraphFns.toPreparedParagraphJson(result, true);
        final edgesAt = json.indexOf("\"inlineEdges\":[");
        Test.ok(edgesAt >= 0, "inlineEdges array missing: " + json);
        final entry = json.substring(edgesAt);
        Test.ok(entry.indexOf("\"offset\":2") >= 0, "edge offset (box end) missing: " + entry);
        Test.ok(entry.indexOf("\"inlineEnd\":4") >= 0, "inlineEnd field missing: " + entry);
        Test.ok(!(entry.indexOf("\"inlineStart\":") >= 0), "inlineStart must be absent for an end-only box: " + entry);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("PreparedParagraphInlineEdgesTest");
    }

}
