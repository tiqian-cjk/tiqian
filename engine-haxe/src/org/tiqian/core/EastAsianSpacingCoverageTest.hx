package org.tiqian.core;

import std.Result;
import org.tiqian.test.TestHelpers;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

class EastAsianSpacingCoverageTest {
    @:test
    public static function testUnicodeWordCharacter():Result<Bool, TiqianError> {
        new TestTraceRecorder("EastAsianSpacingCoverageTest").section("testUnicodeWordCharacter");
        Test.equals("18.0.0", UnicodeWordCharacter.DATA_REVISION);
        Test.ok(UnicodeWordCharacter.DATA_SOURCE.length > 0);
        Test.ok(UnicodeWordCharacter.DATA_SHA256.length > 0);

        Test.expectErr(UnicodeWordCharacter.contains(-1));
        Test.expectErr(UnicodeWordCharacter.contains(0x110000));
        Test.expectErr(UnicodeWordCharacter.contains(0xD800));
        Test.expectErr(UnicodeWordCharacter.contains(0xDFFF));

        Test.ok(ResultTools.propagate(UnicodeWordCharacter.contains(0x41)));
        Test.ok(ResultTools.propagate(UnicodeWordCharacter.contains(0x4E2D)));
        Test.ok(!(ResultTools.propagate(UnicodeWordCharacter.contains(0x20))));
        Test.ok(!(ResultTools.propagate(UnicodeWordCharacter.contains(0x21))));
    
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
            index += 1;
        }

        Test.equals("18.0.0", UnicodeScriptEvidenceClassifier.DATA_REVISION);
        Test.ok(UnicodeScriptEvidenceClassifier.DATA_SOURCE.length > 0);
        Test.ok(UnicodeScriptEvidenceClassifier.DATA_SHA256.length > 0);

        Test.expectErr(UnicodeScriptEvidenceClassifier.classify(-1));
        Test.expectErr(UnicodeScriptEvidenceClassifier.classify(0x110000));
        Test.expectErr(UnicodeScriptEvidenceClassifier.classify(0xD800));
        Test.expectErr(UnicodeScriptEvidenceClassifier.classify(0xDFFF));

        final actualPropagated1 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x4E00));
        Test.equals(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(actualPropagated1));
        final actualPropagated2 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x0041));
        Test.equals(Std.string(UnicodeScriptEvidence.Other), Std.string(actualPropagated2));
        final actualPropagated3 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x0020));
        Test.equals(Std.string(UnicodeScriptEvidence.Neutral), Std.string(actualPropagated3));
        final actualPropagated4 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x17000));
        Test.equals(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(actualPropagated4));
        final actualPropagated5 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x1B170));
        Test.equals(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(actualPropagated5));
        final actualPropagated6 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x18B00));
        Test.equals(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(actualPropagated6));
        final actualPropagated7 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x18E00));
        Test.equals(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(actualPropagated7));
        final actualPropagated8 = ResultTools.propagate(UnicodeScriptEvidenceClassifier.classify(0x3D000));
        Test.equals(Std.string(UnicodeScriptEvidence.EastAsian), Std.string(actualPropagated8));
    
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
            index += 1;
        }

        final actualPropagated9 = ResultTools.propagate(EastAsianSpacingData.lookup(0x02C7));
        Test.equals(Std.string(EastAsianSpacingValue.Wide), Std.string(actualPropagated9));
        final actualPropagated10 = ResultTools.propagate(EastAsianSpacingData.lookup(0x0030));
        Test.equals(Std.string(EastAsianSpacingValue.Narrow), Std.string(actualPropagated10));
        final actualPropagated11 = ResultTools.propagate(EastAsianSpacingData.lookup(0x0021));
        Test.equals(Std.string(EastAsianSpacingValue.Conditional), Std.string(actualPropagated11));
        final actualPropagated12 = ResultTools.propagate(EastAsianSpacingData.lookup(0x0000));
        Test.equals(Std.string(EastAsianSpacingValue.Other), Std.string(actualPropagated12));
        final actualPropagated13 = ResultTools.propagate(EastAsianSpacingData.lookup(0x10FFFF));
        Test.equals(Std.string(EastAsianSpacingValue.Other), Std.string(actualPropagated13));
    
        return Ok(true);
    }

    @:test
    public static function testEastAsianSpacingEdgesModel():Void {
        new TestTraceRecorder("EastAsianSpacingCoverageTest").section("testEastAsianSpacingEdgesModel");
        final edges:EastAsianSpacingEdges = new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Narrow, true);
        Test.equals(Std.string(EastAsianSpacingValue.Wide), Std.string(edges.leading));
        Test.equals(Std.string(EastAsianSpacingValue.Narrow), Std.string(edges.trailing));
        Test.ok(edges.containsWide);
        Test.equals((new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Narrow, true)).leading, edges.leading);
        Test.equals((new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Narrow, true)).trailing, edges.trailing);
        Test.equals((new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Narrow, true)).containsWide, edges.containsWide);
        Test.ok(edges.leading == new EastAsianSpacingEdges(EastAsianSpacingValue.Wide, EastAsianSpacingValue.Narrow, true).leading);
        Test.ok(edges.toString().indexOf("EastAsianSpacingEdges") >= 0);
    }

    @:test
    public static function testUnicodeEastAsianSpacing():Result<Bool, TiqianError> {
        new TestTraceRecorder("EastAsianSpacingCoverageTest").section("testUnicodeEastAsianSpacing");
        Test.equals("draft-2024-12-16", UnicodeEastAsianSpacing.DATA_REVISION);
        Test.ok(UnicodeEastAsianSpacing.DATA_SOURCE.length > 0);
        Test.ok(UnicodeEastAsianSpacing.DATA_SHA256.length > 0);
        Test.equals("2026-06-14", UnicodeEastAsianSpacing.LANGUAGE_REGISTRY_REVISION);
        Test.ok(UnicodeEastAsianSpacing.LANGUAGE_REGISTRY_SOURCE.length > 0);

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
            Test.ok(UnicodeEastAsianSpacing.isChineseLanguageContext(locale), "Locale " + locale + " should be Chinese");
            index += 1;
        }

        final nonChineseLocales:Array<String> = ["en", "en-US", "ja", "ko", "fr", "de", "es"];
        index = 0;
        while (index < nonChineseLocales.length) {
            final locale:String = nonChineseLocales[index];
            Test.ok(!(UnicodeEastAsianSpacing.isChineseLanguageContext(locale)), "Locale " + locale + " should not be Chinese");
            index += 1;
        }

        Test.expectErr(UnicodeEastAsianSpacing.propertyOf(-1));
        Test.expectErr(UnicodeEastAsianSpacing.propertyOf(0x110000));
        Test.expectErr(UnicodeEastAsianSpacing.propertyOf(0xD800));
        Test.expectErr(UnicodeEastAsianSpacing.propertyOf(0xDFFF));

final actualPropagated14 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("", "zh"));

        Test.equals(Std.string(EastAsianSpacingValue.Other), Std.string(actualPropagated14));
        final actualPropagated15 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("A\u20DD", "zh"));
        Test.equals(Std.string(EastAsianSpacingValue.Other), Std.string(actualPropagated15));
        final actualPropagated16 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("!", "zh-CN"));
        Test.equals(Std.string(EastAsianSpacingValue.Narrow), Std.string(actualPropagated16));
        final actualPropagated17 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("!", "en-US"));
        Test.equals(Std.string(EastAsianSpacingValue.Other), Std.string(actualPropagated17));
        final actualPropagated18 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("\u4E2D", "zh"));
        Test.equals(Std.string(EastAsianSpacingValue.Wide), Std.string(actualPropagated18));
        final actualPropagated19 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("A", "zh"));
        Test.equals(Std.string(EastAsianSpacingValue.Narrow), Std.string(actualPropagated19));
        final actualPropagated20 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster("\u0000", "zh"));
        Test.equals(Std.string(EastAsianSpacingValue.Other), Std.string(actualPropagated20));

        final emptyEdges:EastAsianSpacingEdges = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedEdges("", "zh"));
        Test.equals(Std.string(EastAsianSpacingValue.Other), Std.string(emptyEdges.leading));
        Test.equals(Std.string(EastAsianSpacingValue.Other), Std.string(emptyEdges.trailing));
        Test.ok(!(emptyEdges.containsWide));

        final mixedEdges:EastAsianSpacingEdges = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedEdges("\u4E2Da\u6587", "zh"));
        Test.equals(Std.string(EastAsianSpacingValue.Wide), Std.string(mixedEdges.leading));
        Test.equals(Std.string(EastAsianSpacingValue.Wide), Std.string(mixedEdges.trailing));
        Test.ok(mixedEdges.containsWide);

        final westernEdges:EastAsianSpacingEdges = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedEdges("hello", "en"));
        Test.equals(Std.string(EastAsianSpacingValue.Narrow), Std.string(westernEdges.leading));
        Test.equals(Std.string(EastAsianSpacingValue.Narrow), Std.string(westernEdges.trailing));
        Test.ok(!(westernEdges.containsWide));

final actualPropagated21 = ResultTools.propagate(UnicodeEastAsianSpacing.resolvedForGraphemeCluster(TestHelpers.surrogateText([0xD83D, 0xDE00]), "zh"));

        Test.equals(Std.string(EastAsianSpacingValue.Other), Std.string(actualPropagated21));
    
        return Ok(true);
    }

    @:test(except = ["swift", "rust"])
    public static function testUnicodeEastAsianSpacingLoneHighSurrogates():Void {
        new TestTraceRecorder("EastAsianSpacingCoverageTest").section("testUnicodeEastAsianSpacingLoneHighSurrogates");
        Test.expectErr(UnicodeEastAsianSpacing.resolvedForGraphemeCluster(TestHelpers.surrogateText([0xD800]),
            "zh"));
        Test.expectErr(UnicodeEastAsianSpacing.resolvedForGraphemeCluster(TestHelpers.surrogateText([0xD800, 0x41]), "zh"));
        Test.expectErr(UnicodeEastAsianSpacing.resolvedForGraphemeCluster(TestHelpers.surrogateText([0xD800, 0xE000]), "zh"));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("EastAsianSpacingCoverageTest");
    }
}

