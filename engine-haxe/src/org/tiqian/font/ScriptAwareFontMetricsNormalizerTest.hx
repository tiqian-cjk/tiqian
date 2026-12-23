package org.tiqian.font;

import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;
import org.tiqian.font.FontMetrics.FontMetricsRequest;
import org.tiqian.font.FontMetrics.StubFontMetricsResolver;
import org.tiqian.font.FontMetrics.ScriptAwareFontMetricsNormalizer;
import org.tiqian.font.FontMetrics.FontMetricsNormalizationInput;

class ScriptAwareFontMetricsNormalizerTest {
    @:test public static function cjkTextUsesFontDeclaredTypoBoxInsteadOfSynthesizedSquare():Void {
        new TestTraceRecorder("ScriptAwareFontMetricsNormalizerTest").section("cjkTextUsesFontDeclaredTypoBoxInsteadOfSynthesizedSquare");
        var r = ScriptAwareFontMetricsNormalizerTestSupport.req("cjk-primary", CjkText);
        var raw = new StubFontMetricsResolver().resolve(r);
        var l = new ScriptAwareFontMetricsNormalizer().normalize(new FontMetricsNormalizationInput(r, raw));
        Test.equals(14.08, raw.typoAscent);
        Test.equals(1.92, raw.typoDescent);
        Test.equals(14.08, l.ascent);
        Test.equals(1.92, l.descent);
        Test.equals("IdeographicLow", Std.string(l.baselineClass));
        Test.equals("IdeographicEmBox", Std.string(l.metricBox));
        Test.equals("RawTables", Std.string(l.source));
    }

    @:test public static function cjkTextFallsBackToHheaWhenFontHasNoTypoMetrics():Void {
        new TestTraceRecorder("ScriptAwareFontMetricsNormalizerTest").section("cjkTextFallsBackToHheaWhenFontHasNoTypoMetrics");
        var r = ScriptAwareFontMetricsNormalizerTestSupport.req("cjk-bad", CjkText);
        var l = new ScriptAwareFontMetricsNormalizer().normalize(new FontMetricsNormalizationInput(r, new RawFontMetrics(18.4, 4)));
        Test.equals(18.4, l.ascent);
        Test.equals(4.0, l.descent);
        Test.equals("Raw", Std.string(l.policy));
    }

    @:test public static function westernTextKeepsRomanRawMetrics():Void {
        new TestTraceRecorder("ScriptAwareFontMetricsNormalizerTest").section("westernTextKeepsRomanRawMetrics");
        var r = ScriptAwareFontMetricsNormalizerTestSupport.req("latin-primary", WesternText);
        var raw = new StubFontMetricsResolver().resolve(r);
        var l = new ScriptAwareFontMetricsNormalizer().normalize(new FontMetricsNormalizationInput(r, raw));
        Test.equals(raw.ascent, l.ascent);
        Test.equals(raw.descent, l.descent);
        Test.equals("Roman", Std.string(l.baselineClass));
        Test.equals("RawFontBox", Std.string(l.metricBox));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ScriptAwareFontMetricsNormalizerTest");
    }
}
