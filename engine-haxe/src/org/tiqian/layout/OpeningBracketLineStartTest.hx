package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TiqianError;
import std.Result;
class OpeningBracketLineStartTest {
    @:test public static function testOpeningBracketAtLineStartCompression():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("OpeningBracketLineStartTest");
        t.section("testOpeningBracketAtLineStartCompression");
        final text = "这是第一行测试文字这是第一行测试\n（Shaping & Font Metrics）这是第二行文字\n（GPOS / GSUB 特性表查询）这是第三行文字";
        final result = ResultTools.propagate(new ExplainableStubParagraphLayoutEngine().layout(new LayoutInput(new TiqianTextContent(text), null,
            new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(672.0)))));
        Test.equals(3, result.lines.length);
        final line1 = result.clusters[result.lines[1].clusterRange.start];
        final line2 = result.clusters[result.lines[2].clusterRange.start];
        Test.equals("（", line1.text);
        Test.equalsFloat(8.0, line1.advance, 0.01);
        Test.equals("（", line2.text);
        Test.equalsFloat(8.0, line2.advance, 0.01);
        var count = 0;
        var all = true;
        for (i in 0...result.debug.lineEdgeTrimDecisions.length) {
            final d = result.debug.lineEdgeTrimDecisions[i];
            if (d.reason == "LineStartHalfWidthPunctuation") {
                count++;
                if (!(d.side == "leading" && d.trimAmount == 8.0))
                    all = false;
            }
        }
        Test.equals(2, count);
        Test.ok(all);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("OpeningBracketLineStartTest");
    }
}
