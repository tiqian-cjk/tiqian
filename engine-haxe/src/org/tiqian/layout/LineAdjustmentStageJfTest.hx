package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.clreq.*;
import org.tiqian.test.trace.*;
import org.tiqian.layout.LineAdjustmentStageJfTestSupport.DashBoundsShaper;
import org.tiqian.shaping.TextShaper;

import org.tiqian.core.InlineObjectBoundaryAdjustment;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
import std.Test;
class LineAdjustmentStageJfTest {
    @:test public static function dashInkCenteringWithShapedBounds():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageJfTest");
        t.section("dashInkCenteringWithShapedBounds");
        final r = ResultTools.propagate(LineAdjustmentStageJfTestSupport.layout("中——中", 200, null, false, new DashBoundsShaper(false)));
        final x = r.glyphRuns[0].glyphs.length > 1 ? r.glyphRuns[0].glyphs[1].x : r.glyphRuns[0].glyphs[0].x;
        Test.equals(1.0, x);
    
        return Ok(true);
    }

    @:test public static function dashInkCenteringWithWideBoundsReturnsSameGlyph():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageJfTest");
        t.section("dashInkCenteringWithWideBoundsReturnsSameGlyph");
        final r = ResultTools.propagate(LineAdjustmentStageJfTestSupport.layout("中——中", 200, null, false, new DashBoundsShaper(true)));
        final x = r.glyphRuns[0].glyphs.length > 1 ? r.glyphRuns[0].glyphs[1].x : r.glyphRuns[0].glyphs[0].x;
        Test.equals(0.0, x);
    
        return Ok(true);
    }

    @:test public static function hyphenSqueezeConsumesPairedLeadingAndTrailingGlueUnderTaiwanProfile():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageJfTest");
        t.section("hyphenSqueezeConsumesPairedLeadingAndTrailingGlueUnderTaiwanProfile");
        final r = ResultTools.propagate(LineAdjustmentStageJfTestSupport.layout("中文，文internationalization", 112, null, true, null, ClreqProfile.TaiwanHorizontal));
        var a = 0.0;
        for (i in 0...r.clusters.length)
            if (r.clusters[i].text == "，") {
                a = r.clusters[i].advance;
                break;
            }
        Test.ok(a < 16, "Comma advance should have shrunk: " + a);
    
        return Ok(true);
    }

    @:test public static function inlineObjectSeparatorSpaceTrimEdge():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageJfTest");
        t.section("inlineObjectSeparatorSpaceTrimEdge");
        final o = [new InlineObjectSpan(ResultTools.propagate(TextRange.create(1, 2)), 16, 12, 12)];
        final r = ResultTools.propagate(LineAdjustmentStageJfTestSupport.layout("中\uFFFC ，文文", 34, o));
        Test.ok(r.lines.length > 1);
    
        return Ok(true);
    }

    @:test public static function inlineObjectWithZeroDiscardableAdvance():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("LineAdjustmentStageJfTest");
        t.section("inlineObjectWithZeroDiscardableAdvance");
        final o = [
            new InlineObjectSpan(ResultTools.propagate(TextRange.create(1, 2)), 24, 12, 12, null, ResultTools.propagate(InlineObjectBoundaryAdjustment.create(null, null, null, 0, null)))
        ];
        final r = ResultTools.propagate(LineAdjustmentStageJfTestSupport.layout("甲\uFFFC乙丙丁戊", 48, o));
        Test.equals((new IntRange(0, 1)).start, (r.lines[0].clusterRange).start);
        Test.equals((new IntRange(0, 1)).end, (r.lines[0].clusterRange).end);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("LineAdjustmentStageJfTest");
    }
}
