package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;

import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TiqianError;
import std.Result;
class VerbatimRangeAutoSpaceTestSupport {
    public static function layout(text:String, suppressed:Array<TextRange>):Result<LayoutResult, TiqianError> {
        return Ok(ResultTools.propagate(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent(text, null, null, null, suppressed), null,
            new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(640.0))))));
    }

    /** An engine a test lays out several inputs on, so later layouts can reuse its width-independent annotation cache. */
    public static function newEngine():ExplainableStubParagraphLayoutEngine
        return new ExplainableStubParagraphLayoutEngine();

    public static function layoutWith(engine:ExplainableStubParagraphLayoutEngine, text:String, suppressed:Array<TextRange>):Result<LayoutResult, TiqianError> {
        return Ok(ResultTools.propagate(engine.layout(new LayoutInput(new TiqianTextContent(text, null, null, null, suppressed), null,
            new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(640.0))))));
    }

    public static function count(result:LayoutResult, reason:String):Int {
        var n = 0;
        for (i in 0...result.debug.autoSpaceDecisions.length) {
            final d = result.debug.autoSpaceDecisions[i];
            if (d.reason == reason)
                n++;
        }
        return n;
    }
}
