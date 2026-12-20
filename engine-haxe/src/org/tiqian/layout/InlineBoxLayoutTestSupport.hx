package org.tiqian.layout;

import org.tiqian.core.CoreTestSupport;
import org.tiqian.core.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;

class InlineBoxLayoutTestSupport {
    public static function layout(outer:InlineBoxOuterSpacing):LayoutResult {
        return CoreTestSupport.expectOk(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent("中./中"), null,
            new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), CoreTestSupport.layoutConstraints(400.0), null, null, null,
            [new InlineBoxSpan(CoreTestSupport.textRange(1, 3), 3.0, 5.0, outer)])), "layout");
    }

    public static function plain():LayoutResult {
        return CoreTestSupport.expectOk(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent("中。"), null,
            new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), CoreTestSupport.layoutConstraints(400.0))), "layout");
    }

    public static function boxedEdges():LayoutResult {
        return CoreTestSupport.expectOk(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent("中。"), null,
            new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), CoreTestSupport.layoutConstraints(400.0), null, null, null,
            [new InlineBoxSpan(CoreTestSupport.textRange(1, 2), 3.0, 5.0, InlineBoxOuterSpacing.Source)])), "layout");
    }
}
