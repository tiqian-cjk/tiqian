package org.tiqian.core;

import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import std.Result;
class EastAsianSpacingTest {
    @:test
    public static function chineseLanguageContextUsesPinnedMacrolanguageRegistry():Void {
        new TestTraceRecorder("EastAsianSpacingTest").section("chineseLanguageContextUsesPinnedMacrolanguageRegistry");
        TracedAssertions.assertTrue(UnicodeEastAsianSpacing.isChineseLanguageContext("zh-Hans"));
        TracedAssertions.assertTrue(UnicodeEastAsianSpacing.isChineseLanguageContext("yue-Hant-HK"));
        TracedAssertions.assertFalse(UnicodeEastAsianSpacing.isChineseLanguageContext("en"));
    }

    @:test
    public static function usesPinnedUnicodeDraftDataAcrossScripts():Result<Bool, TiqianError> {
        new TestTraceRecorder("EastAsianSpacingTest").section("usesPinnedUnicodeDraftDataAcrossScripts");
        final actualPropagated1 = ResultTools.propagate(UnicodeEastAsianSpacing.propertyOf(0x63D0));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(actualPropagated1));
        final actualPropagated2 = ResultTools.propagate(UnicodeEastAsianSpacing.propertyOf(0x17000));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(actualPropagated2));
        final actualPropagated3 = ResultTools.propagate(UnicodeEastAsianSpacing.propertyOf(0x41));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(actualPropagated3));
        final actualPropagated4 = ResultTools.propagate(UnicodeEastAsianSpacing.propertyOf(0x03B1));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(actualPropagated4));
        final actualPropagated5 = ResultTools.propagate(UnicodeEastAsianSpacing.propertyOf(0x044F));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(actualPropagated5));
        final actualPropagated6 = ResultTools.propagate(UnicodeEastAsianSpacing.propertyOf(0x39));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(actualPropagated6));
        final actualPropagated7 = ResultTools.propagate(UnicodeEastAsianSpacing.propertyOf(0x25));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Conditional), Std.string(actualPropagated7));
        final actualPropagated8 = ResultTools.propagate(UnicodeEastAsianSpacing.propertyOf(0xFF0F));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(actualPropagated8));
        final actualPropagated9 = ResultTools.propagate(UnicodeEastAsianSpacing.propertyOf(0x1F600));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(actualPropagated9));
    
        return Ok(true);
    }

    @:test
    public static function resolvesConditionalValuesFromChineseLanguageContext():Result<Bool, TiqianError> {
        new TestTraceRecorder("EastAsianSpacingTest").section("resolvesConditionalValuesFromChineseLanguageContext");
        final actualPropagated10 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("%", "zh-Hans"));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow),
            Std.string(actualPropagated10));
        final actualPropagated11 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("%", "yue-Hant-HK"));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow),
            Std.string(actualPropagated11));
        final actualPropagated12 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("%", "en"));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(actualPropagated12));
    
        return Ok(true);
    }

    @:test
    public static function enclosingMarkMakesTheWholeGraphemeClusterOther():Result<Bool, TiqianError> {
        new TestTraceRecorder("EastAsianSpacingTest").section("enclosingMarkMakesTheWholeGraphemeClusterOther");
        final actualPropagated13 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("A\u20DD", "zh-Hans"));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(actualPropagated13));
    
        return Ok(true);
    }

    @:test
    public static function resolvesTheActualSourceUnitAtEachShapingClusterEdge():Result<Bool, TiqianError> {
        new TestTraceRecorder("EastAsianSpacingTest").section("resolvesTheActualSourceUnitAtEachShapingClusterEdge");
        TracedAssertions.assertEqualsEastAsianSpacingEdges(new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Narrow, false),
            ResultTools.propagate(UnicodeEastAsianSpacing.resolvedEdges("/Hi", "zh-Hans")));
        TracedAssertions.assertEqualsEastAsianSpacingEdges(new EastAsianSpacingEdges(EastAsianSpacingValue.Other, EastAsianSpacingValue.Other, false),
            ResultTools.propagate(UnicodeEastAsianSpacing.resolvedEdges("A\u20DD", "zh-Hans")));
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("EastAsianSpacingTest");
    }
}
