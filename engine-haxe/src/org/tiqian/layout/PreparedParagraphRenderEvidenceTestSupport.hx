package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.test.trace.TracedAssertions;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.layout.LineBreaker.LookaheadLineBreaker;
import org.tiqian.layout.PreparedParagraph.PreparedParagraphFns;

import org.tiqian.core.TiqianError;
import std.Result;
class PreparedParagraphRenderEvidenceTestSupport {
    public static function layout(input:LayoutInput):Result<LayoutResult, TiqianError>
        return Ok(ResultTools.propagate(new ExplainableStubParagraphLayoutEngine(new LookaheadLineBreaker()).layout(input)));

    public static function layoutWithSpacingCarrierProbe(input:LayoutInput):Result<LayoutResult, TiqianError>
        return Ok(ResultTools.propagate(new ExplainableStubParagraphLayoutEngine(null, null, null, null, null, null, null, null, new LookaheadLineBreaker(), null, null, null,
            null, true).layout(input)));

    public static function evidence(r:LayoutResult):String
        return PreparedParagraphFns.toPreparedParagraphJson(r, true);

    public static function plain(r:LayoutResult):String
        return PreparedParagraphFns.toPreparedParagraphJson(r, false);

    public static function contains(s:String, x:String, msg:String):Void
        if (s.indexOf(x) < 0)
            TracedAssertions.fail(msg);
}
