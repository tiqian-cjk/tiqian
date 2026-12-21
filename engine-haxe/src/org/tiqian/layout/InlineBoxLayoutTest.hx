package org.tiqian.layout;

import org.tiqian.core.*;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import org.tiqian.core.TiqianError;
import std.Result;
class InlineBoxLayoutTest {
    @:test public static function inlineEdgesReserveAdvanceAndMoveTheGlyphOrigin():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("InlineBoxLayoutTest");
        t.section("inlineEdgesReserveAdvanceAndMoveTheGlyphOrigin");
        final plain = ResultTools.propagate(InlineBoxLayoutTestSupport.plain());
        final boxed = ResultTools.propagate(InlineBoxLayoutTestSupport.boxedEdges());
        final p = plain.clusters[1];
        final b = boxed.clusters[1];
        final positioned = LayoutQueries.positionedClusters(boxed)[1];
        TracedAssertions.assertEqualsFloatTolerance(p.advance + 8, b.advance, 0.001);
        TracedAssertions.assertEqualsFloatTolerance(3, b.leadingLayoutAdvance, 0.001);
        TracedAssertions.assertEqualsFloatTolerance(positioned.left + 3, positioned.drawX, 0.001);
        TracedAssertions.assertEqualsInt(1, boxed.debug.inlineBoxDecisions.length);
        TracedAssertions.assertEqualsString("InlineBoxBoundaryAdvance", boxed.debug.inlineBoxDecisions[0].reason);
    
        return Ok(true);
    }

    @:test public static function everyNarrowInlineBoxGetsOuterAutospaceWithoutRoleSpecificCode():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("InlineBoxLayoutTest");
        t.section("everyNarrowInlineBoxGetsOuterAutospaceWithoutRoleSpecificCode");
        final boxed = ResultTools.propagate(InlineBoxLayoutTestSupport.layout(InlineBoxOuterSpacing.Narrow));
        final reasons = [];
        var roles = true;
        for (d in boxed.debug.autoSpaceDecisions) {
            reasons.push(d.reason);
            if (d.boundaryRole != "InlineBox.Narrow")
                roles = false;
        }
        TracedAssertions.assertEqualsStringArray(["InlineBoxOuterAutoSpace:leading-W-N", "InlineBoxOuterAutoSpace:trailing-N-W"], reasons);
        TracedAssertions.assertTrue(roles);
        TracedAssertions.assertEqualsString("Narrow", boxed.debug.inlineBoxDecisions[0].outerSpacing);
        final source = ResultTools.propagate(InlineBoxLayoutTestSupport.layout(InlineBoxOuterSpacing.Source));
        TracedAssertions.assertTrue(source.debug.autoSpaceDecisions.length == 0);
        TracedAssertions.assertEqualsString("Source", source.debug.inlineBoxDecisions[0].outerSpacing);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("InlineBoxLayoutTest");
    }
}
