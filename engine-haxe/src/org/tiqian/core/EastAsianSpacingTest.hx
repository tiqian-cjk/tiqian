package org.tiqian.core;

import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.core.CoreTestSupport;
import org.tiqian.test.trace.TracedAssertions;

class EastAsianSpacingTest {
    @:test
    public static function chineseLanguageContextUsesPinnedMacrolanguageRegistry():Void {
        new TestTraceRecorder("EastAsianSpacingTest").section("chineseLanguageContextUsesPinnedMacrolanguageRegistry");
        TracedAssertions.assertTrue(UnicodeEastAsianSpacing.isChineseLanguageContext("zh-Hans"));
        TracedAssertions.assertTrue(UnicodeEastAsianSpacing.isChineseLanguageContext("yue-Hant-HK"));
        TracedAssertions.assertFalse(UnicodeEastAsianSpacing.isChineseLanguageContext("en"));
    }

    @:test
    public static function usesPinnedUnicodeDraftDataAcrossScripts():Void {
        new TestTraceRecorder("EastAsianSpacingTest").section("usesPinnedUnicodeDraftDataAcrossScripts");
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.propertyOf(0x63D0), "UnicodeEastAsianSpacing.propertyOf")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.propertyOf(0x17000), "UnicodeEastAsianSpacing.propertyOf")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.propertyOf(0x41), "UnicodeEastAsianSpacing.propertyOf")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.propertyOf(0x03B1), "UnicodeEastAsianSpacing.propertyOf")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.propertyOf(0x044F), "UnicodeEastAsianSpacing.propertyOf")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.propertyOf(0x39), "UnicodeEastAsianSpacing.propertyOf")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Conditional), Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.propertyOf(0x25), "UnicodeEastAsianSpacing.propertyOf")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.propertyOf(0xFF0F), "UnicodeEastAsianSpacing.propertyOf")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.propertyOf(0x1F600), "UnicodeEastAsianSpacing.propertyOf")));
    }

    @:test
    public static function resolvesConditionalValuesFromChineseLanguageContext():Void {
        new TestTraceRecorder("EastAsianSpacingTest").section("resolvesConditionalValuesFromChineseLanguageContext");
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow),
            Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("%", "zh-Hans"), "UnicodeEastAsianSpacing.resolvedForGraphemeCluster")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow),
            Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("%", "yue-Hant-HK"), "UnicodeEastAsianSpacing.resolvedForGraphemeCluster")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("%", "en"), "UnicodeEastAsianSpacing.resolvedForGraphemeCluster")));
    }

    @:test
    public static function enclosingMarkMakesTheWholeGraphemeClusterOther():Void {
        new TestTraceRecorder("EastAsianSpacingTest").section("enclosingMarkMakesTheWholeGraphemeClusterOther");
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("A\u20DD", "zh-Hans"), "UnicodeEastAsianSpacing.resolvedForGraphemeCluster")));
    }

    @:test
    public static function resolvesTheActualSourceUnitAtEachShapingClusterEdge():Void {
        new TestTraceRecorder("EastAsianSpacingTest").section("resolvesTheActualSourceUnitAtEachShapingClusterEdge");
        TracedAssertions.assertEqualsEastAsianSpacingEdges(new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Narrow, false),
            CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedEdges("/Hi", "zh-Hans"), "resolvedEdges /Hi"));
        TracedAssertions.assertEqualsEastAsianSpacingEdges(new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Other, false),
            CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedEdges("A\u20DD", "zh-Hans"), "resolvedEdges A+20DD"));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("EastAsianSpacingTest");
    }
}
