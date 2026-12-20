package org.tiqian.layout;

import org.tiqian.core.CoreTestSupport;

import org.tiqian.core.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;

class BilingualEmphasisTestSupport {
    public static function layout():LayoutResult {
        return CoreTestSupport.expectOk(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent("强调中A中"), null, null, CoreTestSupport.layoutConstraints(400.0),
            null, [new DecorationSpan(CoreTestSupport.textRange(2, 5), DecorationKind.Emphasis)])), "layout");
    }
}
