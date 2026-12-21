package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.font.FontMetrics.FontMetricsRequest;
import org.tiqian.font.FontMetrics.FontMetricsResolver;
import org.tiqian.font.RawFontMetrics;
import org.tiqian.font.FontMetrics.StubFontMetricsResolver;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.font.FontRole;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
class FontInstanceMetricsRequestTest {
    @:test public static function perSpanWeightAndItalicReachTheMetricsResolver():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("FontInstanceMetricsRequestTest");
        t.section("perSpanWeightAndItalicReachTheMetricsResolver");
        final base = FontInstanceMetricsRequestTestSupport.baseStyle();
        FontInstanceMetricsRequestTestSupport.recordingEngine().layout(new LayoutInput(new TiqianTextContent("中A", [
            new TextSpan(ResultTools.propagate(TextRange.create(1, 2)), new TextStyle(["Fixture Sans"], 18.0, null, 700, true))
        ]), base, null, ResultTools.propagate(LayoutConstraints.create(180.0))));
        var cjk = false;
        var latin = false;
        var i = 0;
        while (i < FontInstanceMetricsRequestTestSupport.recorded.length) {
            final r = FontInstanceMetricsRequestTestSupport.recorded[i];
            if (r.role == FontRole.CjkText && r.fontWeight == 400 && !r.italic && r.faceSelectionText == "中")
                cjk = true;
            if (r.role == FontRole.WesternText && r.fontWeight == 700 && r.italic && r.faceSelectionText == "A")
                latin = true;
            i++;
        }
        TracedAssertions.assertTrue(cjk);
        TracedAssertions.assertTrue(latin);
    
        return Ok(true);
    }

    @:test public static function faceSelectionUsesTheDisplayTextThatWasActuallyShaped():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("FontInstanceMetricsRequestTest");
        t.section("faceSelectionUsesTheDisplayTextThatWasActuallyShaped");
        FontInstanceMetricsRequestTestSupport.recordingEngine()
            .layout(new LayoutInput(new TiqianTextContent("——"), new TextStyle(["Fixture Sans"], 18.0), null, ResultTools.propagate(LayoutConstraints.create(180.0))));
        var found = false;
        var i = 0;
        while (i < FontInstanceMetricsRequestTestSupport.recorded.length) {
            final r = FontInstanceMetricsRequestTestSupport.recorded[i];
            if (r.faceSelectionText == "⸺")
                found = true;
            i++;
        }
        TracedAssertions.assertTrue(found);
    
        return Ok(true);
    }

    @:test public static function rubyMetricsUseTheSameItalicInstanceAsRubyShaping():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("FontInstanceMetricsRequestTest");
        t.section("rubyMetricsUseTheSameItalicInstanceAsRubyShaping");
        FontInstanceMetricsRequestTestSupport.recordingEngine()
            .layout(new LayoutInput(new TiqianTextContent("中"), new TextStyle(["Fixture Sans"], 18.0, null, 400, true), null, ResultTools.propagate(LayoutConstraints.create(180.0)),
                null, null, [new RubySpan(ResultTools.propagate(TextRange.create(0, 1)), "zhōng")], null, null));
        var found = false;
        var i = 0;
        while (i < FontInstanceMetricsRequestTestSupport.recorded.length) {
            final r = FontInstanceMetricsRequestTestSupport.recorded[i];
            if (r.role == FontRole.WesternText && r.faceSelectionText == "zhōng" && r.italic)
                found = true;
            i++;
        }
        TracedAssertions.assertTrue(found);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("FontInstanceMetricsRequestTest");
    }
}
