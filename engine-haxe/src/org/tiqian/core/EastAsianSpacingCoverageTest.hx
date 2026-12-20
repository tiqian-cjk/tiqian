package org.tiqian.core;

import std.Result;
import org.tiqian.core.CoreTestSupport;

import org.tiqian.test.TestHelpers;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

class EastAsianSpacingCoverageTest {
    @:test
    public static function testUnicodeWordCharacter():Void {
        new TestTraceRecorder("EastAsianSpacingCoverageTest").section("testUnicodeWordCharacter");
        TracedAssertions.assertEqualsString("18.0.0", UnicodeWordCharacter.DATA_REVISION);
        TracedAssertions.assertTrue(UnicodeWordCharacter.DATA_SOURCE.length > 0);
        TracedAssertions.assertTrue(UnicodeWordCharacter.DATA_SHA256.length > 0);

        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeWordCharacter.contains(-1));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeWordCharacter.contains(0x110000));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeWordCharacter.contains(0xD800));
        EastAsianSpacingCoverageTestHelpers.expectArgumentFailure(() -> UnicodeWordCharacter.contains(0xDFFF));

        TracedAssertions.assertTrue(CoreTestSupport.expectOk(UnicodeWordCharacter.contains(0x41), "contains"));
        TracedAssertions.assertTrue(CoreTestSupport.expectOk(UnicodeWordCharacter.contains(0x4E2D), "contains"));
        TracedAssertions.assertFalse(CoreTestSupport.expectOk(UnicodeWordCharacter.contains(0x20), "contains"));
        TracedAssertions.assertFalse(CoreTestSupport.expectOk(UnicodeWordCharacter.contains(0x21), "contains"));
    }

    @:test
    public static function testUnicodeScriptEvidence():Void {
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

        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(CoreTestSupport.expectOk(UnicodeScriptEvidenceClassifier.classify(0x4E00), "UnicodeScriptEvidenceClassifier.classify")));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.Other), Std.string(CoreTestSupport.expectOk(UnicodeScriptEvidenceClassifier.classify(0x0041), "UnicodeScriptEvidenceClassifier.classify")));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.Neutral), Std.string(CoreTestSupport.expectOk(UnicodeScriptEvidenceClassifier.classify(0x0020), "UnicodeScriptEvidenceClassifier.classify")));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(CoreTestSupport.expectOk(UnicodeScriptEvidenceClassifier.classify(0x17000), "UnicodeScriptEvidenceClassifier.classify")));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(CoreTestSupport.expectOk(UnicodeScriptEvidenceClassifier.classify(0x1B170), "UnicodeScriptEvidenceClassifier.classify")));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(CoreTestSupport.expectOk(UnicodeScriptEvidenceClassifier.classify(0x18B00), "UnicodeScriptEvidenceClassifier.classify")));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(CoreTestSupport.expectOk(UnicodeScriptEvidenceClassifier.classify(0x18E00), "UnicodeScriptEvidenceClassifier.classify")));
        TracedAssertions.assertEqualsRendered(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(CoreTestSupport.expectOk(UnicodeScriptEvidenceClassifier.classify(0x3D000), "UnicodeScriptEvidenceClassifier.classify")));
    }

    @:test
    public static function testEastAsianSpacingDataAndValues():Void {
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

        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(CoreTestSupport.expectOk(EastAsianSpacingData.lookup(0x02C7), "EastAsianSpacingData.lookup")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(CoreTestSupport.expectOk(EastAsianSpacingData.lookup(0x0030), "EastAsianSpacingData.lookup")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Conditional), Std.string(CoreTestSupport.expectOk(EastAsianSpacingData.lookup(0x0021), "EastAsianSpacingData.lookup")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(CoreTestSupport.expectOk(EastAsianSpacingData.lookup(0x0000), "EastAsianSpacingData.lookup")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(CoreTestSupport.expectOk(EastAsianSpacingData.lookup(0x10FFFF), "EastAsianSpacingData.lookup")));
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
    public static function testUnicodeEastAsianSpacing():Void {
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

        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("", "zh"), "UnicodeEastAsianSpacing.resolvedForGraphemeCluster")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("A\u20DD", "zh"), "UnicodeEastAsianSpacing.resolvedForGraphemeCluster")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow),
            Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("!", "zh-CN"), "UnicodeEastAsianSpacing.resolvedForGraphemeCluster")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("!", "en-US"), "UnicodeEastAsianSpacing.resolvedForGraphemeCluster")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide),
            Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("\u4E2D", "zh"), "UnicodeEastAsianSpacing.resolvedForGraphemeCluster")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow),
            Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("A", "zh"), "UnicodeEastAsianSpacing.resolvedForGraphemeCluster")));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("\u0000", "zh"), "UnicodeEastAsianSpacing.resolvedForGraphemeCluster")));

        final emptyEdges:EastAsianSpacingEdges = CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedEdges("", "zh"), "emptyEdges");
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(emptyEdges.leading));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other), Std.string(emptyEdges.trailing));
        TracedAssertions.assertFalse(emptyEdges.containsWide);

        final mixedEdges:EastAsianSpacingEdges = CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedEdges("\u4E2Da\u6587", "zh"), "mixedEdges");
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(mixedEdges.leading));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Wide), Std.string(mixedEdges.trailing));
        TracedAssertions.assertTrue(mixedEdges.containsWide);

        final westernEdges:EastAsianSpacingEdges = CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedEdges("hello", "en"), "westernEdges");
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(westernEdges.leading));
        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Narrow), Std.string(westernEdges.trailing));
        TracedAssertions.assertFalse(westernEdges.containsWide);

        TracedAssertions.assertEqualsRendered(Std.string(EastAsianSpacingValue.Other),
            Std.string(CoreTestSupport.expectOk(UnicodeEastAsianSpacing.resolvedForGraphemeCluster(TestHelpers.surrogateText([0xD83D, 0xDE00]), "zh"), "UnicodeEastAsianSpacing.resolvedForGraphemeCluster")));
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
