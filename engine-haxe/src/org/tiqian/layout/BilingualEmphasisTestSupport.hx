package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;

import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
class BilingualEmphasisTestSupport {
    public static function layout():Result<LayoutResult, TiqianError> {
        return Ok(ResultTools.propagate(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent("强调中A中"), null, null, ResultTools.propagate(LayoutConstraints.create(400.0)),
            null, [new DecorationSpan(ResultTools.propagate(TextRange.create(2, 5)), DecorationKind.Emphasis)]))));
    }
}
