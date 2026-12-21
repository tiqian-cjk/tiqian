package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;

import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
class InlineBoxLayoutTestSupport {
    public static function layout(outer:InlineBoxOuterSpacing):Result<LayoutResult, TiqianError> {
        return Ok(ResultTools.propagate(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent("中./中"), null,
            new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), ResultTools.propagate(LayoutConstraints.create(400.0)), null, null, null,
            [new InlineBoxSpan(ResultTools.propagate(TextRange.create(1, 3)), 3.0, 5.0, outer)]))));
    }

    public static function plain():Result<LayoutResult, TiqianError> {
        return Ok(ResultTools.propagate(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent("中。"), null,
            new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), ResultTools.propagate(LayoutConstraints.create(400.0))))));
    }

    public static function boxedEdges():Result<LayoutResult, TiqianError> {
        return Ok(ResultTools.propagate(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent("中。"), null,
            new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), ResultTools.propagate(LayoutConstraints.create(400.0)), null, null, null,
            [new InlineBoxSpan(ResultTools.propagate(TextRange.create(1, 2)), 3.0, 5.0, InlineBoxOuterSpacing.Source)]))));
    }
}
