package org.tiqian.core;

import std.Result;
import org.tiqian.test.TestHelpers;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

class EastAsianSpacingCoverageTest {
    @:test
    public static function testUnicodeWordCharacter():Result<Bool, TiqianError> {
        new TestTraceRecorder("EastAsianSpacingCoverageTest").section("testUnicodeWordCharacter");
        TracedAssertions.assertEqualsString("18.0.0", UnicodeWordCharacter.DATA_REVISION);
        TracedAssertions.assertTrue(UnicodeWordCharacter.DATA_SOURCE.length > 0);
        TracedAssertions.assertTrue(UnicodeWordCharacter.DATA_SHA256.length > 0);

        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeWordCharacter.contains(-1));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeWordCharacter.contains(0x110000));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeWordCharacter.contains(0xD800));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeWordCharacter.contains(0xDFFF));

        TracedAssertions.assertTrue(ResultTools.propagate(UnicodeWordCharacter.contains(0x41)));
        TracedAssertions.assertTrue(ResultTools.propagate(UnicodeWordCharacter.contains(0x4E2D)));
        TracedAssertions.assertFalse(ResultTools.propagate(UnicodeWordCharacter.contains(0x20)));
        TracedAssertions.assertFalse(ResultTools.propagate(UnicodeWordCharacter.contains(0x21)));
    
        return Ok(true);
    }

    @:test
    public static function testUnicodeScriptEvidence():Result<Bool, TiqianError> {
        new TestTraceRecorder("EastAsianSpacingCoverageTest").section("testUnicodeScriptEvidence");
        final values:Array<UnicodeScriptEvidence> = [
            UnicodeScriptEvidence.Neutral,
            UnicodeScriptEvidence.EastAsian,
            UnicodeScriptEvidence.Other
        ];
        var index:Int = 0;
        while (index < values.length) {
            final value = values[index];
            TracedAssertions.recordRenderedNotNull(value == null ? "-" : Std.string(value));
            index += 1;
        }

        TracedAssertions.assertEqualsString("18.0.0", UnicodeScriptEvidenceClassifier.DATA_REVISION);
        TracedAssertions.assertTrue(UnicodeScriptEvidenceClassifier.DATA_SOURCE.length > 0);
        TracedAssertions.assertTrue(UnicodeScriptEvidenceClassifier.DATA_SHA256.length > 0);

        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeScriptEvidenceClassifier.classify(-1));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeScriptEvidenceClassifier.classify(0x110000));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeScriptEvidenceClassifier.classify(0xD800));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeScriptEvidenceClassifier.classify(0xDFFF));

        final actualPropagated1 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x4E00));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(actualPropagated1));
        final actualPropagated2 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x0041));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.Other), Std.string(actualPropagated2));
        final actualPropagated3 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x0020));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.Neutral), Std.string(actualPropagated3));
        final actualPropagated4 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x17000));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(actualPropagated4));
        final actualPropagated5 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x1B170));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(actualPropagated5));
        final actualPropagated6 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x18B00));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(actualPropagated6));
        final actualPropagated7 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x18E00));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(actualPropagated7));
        final actualPropagated8 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x3D000));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(actualPropagated8));
    
        return Ok(true);
    }

    @:test
    public static function testEastAsianSpacingDataAndValues():Result<Bool, TiqianError> {
        new TestTraceRecorder("EastAsianSpacingCoverageTest").section("testEastAsianSpacingDataAndValues");
        final values:Array<EastAsianSpacingValue> = [
            EastAsianSpacingValue.Wide,
            EastAsianSpacingValue.Narrow,
            EastAsianSpacingValue.Other,
            EastAsianSpacingValue.Conditional
        ];
        var index:Int = 0;
        while (index < values.length) {
            final value = values[index];
            TracedAssertions.recordRenderedNotNull(value == null ? "-" : Std.string(value));
            index += 1;
        }

        final actualPropagated9 = ResultTools.propagate(EastAsianSpacingData.lookup(0x02C7));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(actualPropagated9));
        final actualPropagated10 = ResultTools.propagate(EastAsianSpacingData.lookup(0x0030));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(actualPropagated10));
        final actualPropagated11 = ResultTools.propagate(EastAsianSpacingData.lookup(0x0021));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Conditional), Std.string(actualPropagated11));
        final actualPropagated12 = ResultTools.propagate(EastAsianSpacingData.lookup(0x0000));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(actualPropagated12));
        final actualPropagated13 = ResultTools.propagate(EastAsianSpacingData.lookup(0x10FFFF));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(actualPropagated13));
    
        return Ok(true);
    }

    @:test
    public static function testEastAsianSpacingEdgesModel():Void {
        new TestTraceRecorder("EastAsianSpacingCoverageTest").section("testEastAsianSpacingEdgesModel");
        final edges:EastAsianSpacingEdges = new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Narrow, true);
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(edges.leading));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(edges.trailing));
        TracedAssertions.assertTrue(edges.containsWide);
        TracedAssertions.assertEqualsEastAsianSpacingEdges(new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Narrow, true), edges);
        TracedAssertions.assertTrue(edges.leading == new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Narrow, true).leading);
        TracedAssertions.assertTrue(edges.toString().indexOf("EastAsianSpacingEdges") >= 0);
    }

    @:test
    public static function testUnicodeEastAsianSpacing():Result<Bool, TiqianError> {
        new TestTraceRecorder("EastAsianSpacingCoverageTest").section("testUnicodeEastAsianSpacing");
        TracedAssertions.assertEqualsString("draft-2024-12-16", UnicodeEastAsianSpacing.DATA_REVISION);
        TracedAssertions.assertTrue(UnicodeEastAsianSpacing.DATA_SOURCE.length > 0);
        TracedAssertions.assertTrue(UnicodeEastAsianSpacing.DATA_SHA256.length > 0);
        TracedAssertions.assertEqualsString("2026-06-14", UnicodeEastAsianSpacing.LANGUAGE_REGISTRY_REVISION);
        TracedAssertions.assertTrue(UnicodeEastAsianSpacing.LANGUAGE_REGISTRY_SOURCE.length > 0);

        final chineseLocales:Array<String> = [
            "zh",
            "zh-Hans",
            "zh-Hant",
            "zh-CN",
            "zh_TW",
            "cdo",
            "cjy",
            "cmn",
            "cnp",
            "cpx",
            "csp",
            "czh",
            "czo",
            "gan",
            "hak",
            "hnm",
            "hsn",
            "luh",
            "lzh",
            "mnp",
            "nan",
            "sjc",
            "wuu",
            "yue",
            "yue-HK",
            "cmn-Hans-CN"
        ];
        var index:Int = 0;
        while (index < chineseLocales.length) {
            final locale:String = chineseLocales[index];
            TracedAssertions.assertTrue(UnicodeEastAsianSpacing.isChineseLanguageContext(locale), "Locale " + locale + " should be Chinese");
            index += 1;
        }

        final nonChineseLocales:Array<String> = ["en", "en-US", "ja", "ko", "fr", "de", "es"];
        index = 0;
        while (index < nonChineseLocales.length) {
            final locale:String = nonChineseLocales[index];
            TracedAssertions.assertFalse(UnicodeEastAsianSpacing.isChineseLanguageContext(locale), "Locale " + locale + " should not be Chinese");
            index += 1;
        }

        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeEastAsianSpacing.propertyOf(-1));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeEastAsianSpacing.propertyOf(0x110000));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeEastAsianSpacing.propertyOf(0xD800));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeEastAsianSpacing.propertyOf(0xDFFF));

final actualPropagated14 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("", "zh"));

        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(actualPropagated14));
        final actualPropagated15 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("A\u20DD", "zh"));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(actualPropagated15));
        final actualPropagated16 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("!", "zh-CN"));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow),
            Std.string(actualPropagated16));
        final actualPropagated17 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("!", "en-US"));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(actualPropagated17));
        final actualPropagated18 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("\u4E2D", "zh"));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide),
            Std.string(actualPropagated18));
        final actualPropagated19 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("A", "zh"));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow),
            Std.string(actualPropagated19));
        final actualPropagated20 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("\u0000", "zh"));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(actualPropagated20));

        final emptyEdges:EastAsianSpacingEdges = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedEdges("", "zh"));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(emptyEdges.leading));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(emptyEdges.trailing));
        TracedAssertions.assertFalse(emptyEdges.containsWide);

        final mixedEdges:EastAsianSpacingEdges = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedEdges("\u4E2Da\u6587", "zh"));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(mixedEdges.leading));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(mixedEdges.trailing));
        TracedAssertions.assertTrue(mixedEdges.containsWide);

        final westernEdges:EastAsianSpacingEdges = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedEdges("hello", "en"));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(westernEdges.leading));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(westernEdges.trailing));
        TracedAssertions.assertFalse(westernEdges.containsWide);

final actualPropagated21 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster(TestHelpers.surrogateText([0xD83D, 0xDE00]), "zh"));

        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(actualPropagated21));
    
        return Ok(true);
    }

    @:test(except = ["swift", "rust"])
    public static function testUnicodeEastAsianSpacingLoneHighSurrogates():Void {
        new TestTraceRecorder("EastAsianSpacingCoverageTest").section("testUnicodeEastAsianSpacingLoneHighSurrogates");
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeEastAsianSpacing.resolvedForGraphemeCluster(TestHelpers.surrogateText([0xD800]),
            "zh"));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() ->
            UnicodeEastAsianSpacing.resolvedForGraphemeCluster(TestHelpers.surrogateText([0xD800, 0x41]), "zh"));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() ->
            UnicodeEastAsianSpacing.resolvedForGraphemeCluster(TestHelpers.surrogateText([0xD800, 0xE000]), "zh"));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("EastAsianSpacingCoverageTest");
    }
}

class EastAsianSpacingCoverageTestHelpers {
    public static function expectArgumentFailure<T>(block:() -> Result<T, TiqianError>):Void {
        TracedAssertions.assertFailsWith(null, block);
    }
}
