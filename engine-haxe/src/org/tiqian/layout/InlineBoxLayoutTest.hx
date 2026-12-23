package org.tiqian.layout;

import org.tiqian.core.*;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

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
        Test.equalsFloat(p.advance + 8, b.advance, 0.001);
        Test.equalsFloat(3, b.leadingLayoutAdvance, 0.001);
        Test.equalsFloat(positioned.left + 3, positioned.drawX, 0.001);
        Test.equals(1, boxed.debug.inlineBoxDecisions.length);
        Test.equals("InlineBoxBoundaryAdvance", boxed.debug.inlineBoxDecisions[0].reason);
    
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
        Test.equals(["InlineBoxOuterAutoSpace:leading-W-N", "InlineBoxOuterAutoSpace:trailing-N-W"], reasons);
        Test.ok(roles);
        Test.equals("Narrow", boxed.debug.inlineBoxDecisions[0].outerSpacing);
        final source = ResultTools.propagate(InlineBoxLayoutTestSupport.layout(InlineBoxOuterSpacing.Source));
        Test.ok(source.debug.autoSpaceDecisions.length == 0);
        Test.equals("Source", source.debug.inlineBoxDecisions[0].outerSpacing);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("InlineBoxLayoutTest");
    }
}
