package org.tiqian.layout;

import org.tiqian.core.CoreTestSupport;

import org.tiqian.core.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;

class BopomofoLayoutTestSupport {
    public static function layout(bopomofo:Array<RubySpan>, ?spans:Array<TextSpan>):LayoutResult {
        return CoreTestSupport.expectOk(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent("中文", spans), null,
            new ParagraphStyle(null, null, null, Ic.Zero), CoreTestSupport.layoutConstraints(4000.0), null, null, bopomofo)), "layout");
    }

    public static function plain():LayoutResult {
        return layout([]);
    }
}
