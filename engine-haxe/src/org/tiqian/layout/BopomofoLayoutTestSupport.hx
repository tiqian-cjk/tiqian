package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;

import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TiqianError;
import std.Result;
class BopomofoLayoutTestSupport {
    public static function layout(bopomofo:Array<RubySpan>, ?spans:Array<TextSpan>):Result<LayoutResult, TiqianError> {
        return Ok(ResultTools.propagate(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent("中文", spans), null,
            new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(4000.0)), null, null, bopomofo))));
    }

    public static function plain():Result<LayoutResult, TiqianError> {
        return Ok(ResultTools.propagate(layout([])));
    }
}
