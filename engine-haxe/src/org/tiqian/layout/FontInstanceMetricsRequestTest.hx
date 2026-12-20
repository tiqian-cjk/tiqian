package org.tiqian.layout;

import org.tiqian.core.CoreTestSupport;
import org.tiqian.core.*;
import org.tiqian.font.FontMetrics.FontMetricsRequest;
import org.tiqian.font.FontMetrics.FontMetricsResolver;
import org.tiqian.font.RawFontMetrics;
import org.tiqian.font.FontMetrics.StubFontMetricsResolver;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.font.FontRole;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

class FontInstanceMetricsRequestTest {
    @:test public static function perSpanWeightAndItalicReachTheMetricsResolver():Void {
        final t = new TestTraceRecorder("FontInstanceMetricsRequestTest");
        t.section("perSpanWeightAndItalicReachTheMetricsResolver");
        final base = FontInstanceMetricsRequestTestSupport.baseStyle();
        FontInstanceMetricsRequestTestSupport.recordingEngine().layout(new LayoutInput(new TiqianTextContent("中A", [
            new TextSpan(CoreTestSupport.textRange(1, 2), new TextStyle(["Fixture Sans"], 18.0, null, 700, true))
        ]), base, null, CoreTestSupport.layoutConstraints(180.0)));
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
    }

    @:test public static function faceSelectionUsesTheDisplayTextThatWasActuallyShaped():Void {
        final t = new TestTraceRecorder("FontInstanceMetricsRequestTest");
        t.section("faceSelectionUsesTheDisplayTextThatWasActuallyShaped");
        FontInstanceMetricsRequestTestSupport.recordingEngine()
            .layout(new LayoutInput(new TiqianTextContent("——"), new TextStyle(["Fixture Sans"], 18.0), null, CoreTestSupport.layoutConstraints(180.0)));
        var found = false;
        var i = 0;
        while (i < FontInstanceMetricsRequestTestSupport.recorded.length) {
            final r = FontInstanceMetricsRequestTestSupport.recorded[i];
            if (r.faceSelectionText == "⸺")
                found = true;
            i++;
        }
        TracedAssertions.assertTrue(found);
    }

    @:test public static function rubyMetricsUseTheSameItalicInstanceAsRubyShaping():Void {
        final t = new TestTraceRecorder("FontInstanceMetricsRequestTest");
        t.section("rubyMetricsUseTheSameItalicInstanceAsRubyShaping");
        FontInstanceMetricsRequestTestSupport.recordingEngine()
            .layout(new LayoutInput(new TiqianTextContent("中"), new TextStyle(["Fixture Sans"], 18.0, null, 400, true), null, CoreTestSupport.layoutConstraints(180.0),
                null, null, [new RubySpan(CoreTestSupport.textRange(0, 1), "zhōng")], null, null));
        var found = false;
        var i = 0;
        while (i < FontInstanceMetricsRequestTestSupport.recorded.length) {
            final r = FontInstanceMetricsRequestTestSupport.recorded[i];
            if (r.role == FontRole.WesternText && r.faceSelectionText == "zhōng" && r.italic)
                found = true;
            i++;
        }
        TracedAssertions.assertTrue(found);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("FontInstanceMetricsRequestTest");
    }
}
