package org.tiqian.clreq;

import org.tiqian.core.BuiltInLayoutProfiles;
import org.tiqian.core.LayoutProfileId;
import org.tiqian.clreq.ClreqProfileResolver.BuiltInClreqProfileResolver;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;
import std.ReadOnlyArray;
import org.tiqian.clreq.ClreqProfile;

class ClreqProfileCoverageTest {
    @:test
    public static function testBopomofoModelsAndParser():Void {
        new TestTraceRecorder("ClreqProfileCoverageTest").section("testBopomofoModelsAndParser");
        final tones:Array<BopomofoTone> = [
            BopomofoTone.Yinping,
            BopomofoTone.Yangping,
            BopomofoTone.Shang,
            BopomofoTone.Qu,
            BopomofoTone.Neutral,
            BopomofoTone.Ru
        ];
        var toneIndex:Int = 0;
        while (toneIndex < tones.length) {
            final tone = tones[toneIndex];
            toneIndex += 1;
        }

        final reading = new BopomofoReading(["ㄅ", "ㄚ"], BopomofoTone.Yangping);
        Test.equals((["ㄅ", "ㄚ"] : std.ReadOnlyArray<String>), reading.symbols);
        Test.equals(BopomofoTone.Yangping, reading.tone);
        Test.equals(reading.symbols, reading.copy().symbols);
        Test.equals(reading.tone, reading.copy().tone);
        Test.ok(reading.hashCode() == reading.copy().hashCode());
        Test.ok(reading.toString().indexOf("BopomofoReading") >= 0);

        // BopomofoParser
        final emptyReading = BopomofoParser.parse("");
        Test.equals(([] : std.ReadOnlyArray<String>), emptyReading.symbols);
        Test.equals(BopomofoTone.Yinping, emptyReading.tone);

        final neutralReading = BopomofoParser.parse("˙ㄇㄚ");
        Test.equals((["ㄇ", "ㄚ"] : std.ReadOnlyArray<String>), neutralReading.symbols);
        Test.equals(BopomofoTone.Neutral, neutralReading.tone);

        final yangpingReading = BopomofoParser.parse("ㄇㄚˊ");
        Test.equals((["ㄇ", "ㄚ"] : std.ReadOnlyArray<String>), yangpingReading.symbols);
        Test.equals(BopomofoTone.Yangping, yangpingReading.tone);

        final shangReading = BopomofoParser.parse("ㄇㄚˇ");
        Test.equals((["ㄇ", "ㄚ"] : std.ReadOnlyArray<String>), shangReading.symbols);
        Test.equals(BopomofoTone.Shang, shangReading.tone);

        final quReading = BopomofoParser.parse("ㄇㄚˋ");
        Test.equals((["ㄇ", "ㄚ"] : std.ReadOnlyArray<String>), quReading.symbols);
        Test.equals(BopomofoTone.Qu, quReading.tone);

        final explicitYinping = BopomofoParser.parse("ㄇㄚˉ");
        Test.equals((["ㄇ", "ㄚ"] : std.ReadOnlyArray<String>), explicitYinping.symbols);
        Test.equals(BopomofoTone.Yinping, explicitYinping.tone);

        final defaultYinping = BopomofoParser.parse("ㄇㄚ");
        Test.equals((["ㄇ", "ㄚ"] : std.ReadOnlyArray<String>), defaultYinping.symbols);
        Test.equals(BopomofoTone.Yinping, defaultYinping.tone);
    }

    @:test
    public static function testClreqProfileAndResolver():Void {
        new TestTraceRecorder("ClreqProfileCoverageTest").section("testClreqProfileAndResolver");
        final strictnesses:Array<ClreqStrictness> = [ClreqStrictness.Loose, ClreqStrictness.Normal, ClreqStrictness.Strict];
        var strictnessIndex:Int = 0;
        while (strictnessIndex < strictnesses.length) {
            final strictness = strictnesses[strictnessIndex];
            strictnessIndex += 1;
        }
        final regions:Array<ClreqRegion> = [
            ClreqRegion.Mainland,
            ClreqRegion.Taiwan,
            ClreqRegion.HongKong,
            ClreqRegion.Custom
        ];
        var regionIndex:Int = 0;
        while (regionIndex < regions.length) {
            final region = regions[regionIndex];
            regionIndex += 1;
        }
        final glyphPolicies:Array<CjkPunctuationGlyphPolicy> = [
            CjkPunctuationGlyphPolicy.PreserveInput,
            CjkPunctuationGlyphPolicy.PreferClreqRecommendedCodepoints,
            CjkPunctuationGlyphPolicy.ForceClreqRecommendedCodepoints
        ];
        var policyIndex:Int = 0;
        while (policyIndex < glyphPolicies.length) {
            final policy = glyphPolicies[policyIndex];
            policyIndex += 1;
        }
        final classes:Array<PunctuationClass> = [
            PunctuationClass.Opening,
            PunctuationClass.Closing,
            PunctuationClass.PauseOrStop,
            PunctuationClass.MiddleDot,
            PunctuationClass.Interpunct,
            PunctuationClass.Connector,
            PunctuationClass.Solidus,
            PunctuationClass.Ellipsis,
            PunctuationClass.Dash,
            PunctuationClass.Other
        ];
        var classIndex:Int = 0;
        while (classIndex < classes.length) {
            final cls = classes[classIndex];
            classIndex += 1;
        }

        Test.ok(ClreqProfileCoverageTestHelpers.containsInt(ClreqProfile.DefaultCoalesceRepeatablePunctuation, 0x2014));
        Test.equals("clreq-mainland-horizontal", ClreqProfile.MainlandHorizontal.id);
        Test.equals("clreq-taiwan-horizontal", ClreqProfile.TaiwanHorizontal.id);
        Test.equals("clreq-hongkong-horizontal", ClreqProfile.HongKongHorizontal.id);

        Test.equals(PunctuationGluePlacement.MainlandSimplified, PunctuationGluePlacements.forRegion(ClreqRegion.Mainland));
        Test.equals(PunctuationGluePlacement.Traditional, PunctuationGluePlacements.forRegion(ClreqRegion.Taiwan));
        Test.equals(PunctuationGluePlacement.Traditional, PunctuationGluePlacements.forRegion(ClreqRegion.HongKong));
        Test.equals(PunctuationGluePlacement.MainlandSimplified, PunctuationGluePlacements.forRegion(ClreqRegion.Custom));

        final resolver = new BuiltInClreqProfileResolver();
        final resolvedBuiltIn = resolver.resolve(BuiltInLayoutProfiles.ClreqHorizontal);
        Test.ok(ClreqProfile.sameProfile(ClreqProfile.MainlandHorizontal, resolvedBuiltIn));

        final resolvedMainlandId = resolver.resolve(new LayoutProfileId("clreq-mainland-horizontal"));
        Test.ok(ClreqProfile.sameProfile(ClreqProfile.MainlandHorizontal, resolvedMainlandId));

        final resolvedOtherId = resolver.resolve(new LayoutProfileId("other-profile"));
        Test.ok(ClreqProfile.sameProfile(ClreqProfile.MainlandHorizontal, resolvedOtherId));
    }

    @:test
    public static function testClreqPunctuationPoliciesAndClassification():Void {
        new TestTraceRecorder("ClreqProfileCoverageTest").section("testClreqPunctuationPoliciesAndClassification");
        final pointMarks:Array<String> = [",", ".", ":", ";", "!", "?"];
        var pointIndex:Int = 0;
        while (pointIndex < pointMarks.length) {
            Test.ok(ClreqPunctuationPolicies.isAsciiPointMark(pointMarks[pointIndex]));
            pointIndex += 1;
        }
        Test.ok(!(ClreqPunctuationPolicies.isAsciiPointMark("a")));
        Test.ok(!(ClreqPunctuationPolicies.isAsciiPointMark("，")));

        // Test every branch in classify
        final openingChars:Array<String> = ["“", "‘", "（", "《", "〈", "「", "『", "【", "〔", "〖", "〘", "〚"];
        var index:Int = 0;
        while (index < openingChars.length) {
            Test.equals(PunctuationClass.Opening, ClreqPunctuationPolicies.classify(openingChars[index]));
            index += 1;
        }

        final closingChars:Array<String> = ["”", "’", "）", "》", "〉", "」", "』", "】", "〕", "〗", "〙", "〛"];
        index = 0;
        while (index < closingChars.length) {
            Test.equals(PunctuationClass.Closing, ClreqPunctuationPolicies.classify(closingChars[index]));
            index += 1;
        }

        final pauseOrStopChars:Array<String> = ["，", "、", "。", "；", "：", "！", "？"];
        index = 0;
        while (index < pauseOrStopChars.length) {
            Test.equals(PunctuationClass.PauseOrStop, ClreqPunctuationPolicies.classify(pauseOrStopChars[index]));
            index += 1;
        }

        Test.equals(PunctuationClass.MiddleDot, ClreqPunctuationPolicies.classify("·"));
        final interpuncts:Array<String> = ["・", "‧", "•"];
        index = 0;
        while (index < interpuncts.length) {
            Test.equals(PunctuationClass.Interpunct, ClreqPunctuationPolicies.classify(interpuncts[index]));
            index += 1;
        }
        final connectors:Array<String> = ["～", "~", "-", "–"];
        index = 0;
        while (index < connectors.length) {
            Test.equals(PunctuationClass.Connector, ClreqPunctuationPolicies.classify(connectors[index]));
            index += 1;
        }
        final solidi:Array<String> = ["/", "／"];
        index = 0;
        while (index < solidi.length) {
            Test.equals(PunctuationClass.Solidus, ClreqPunctuationPolicies.classify(solidi[index]));
            index += 1;
        }
        final ellipses:Array<String> = ["…", "⋯"];
        index = 0;
        while (index < ellipses.length) {
            Test.equals(PunctuationClass.Ellipsis, ClreqPunctuationPolicies.classify(ellipses[index]));
            index += 1;
        }
        final dashes:Array<String> = ["—", "⸺"];
        index = 0;
        while (index < dashes.length) {
            Test.equals(PunctuationClass.Dash, ClreqPunctuationPolicies.classify(dashes[index]));
            index += 1;
        }
        Test.equals(PunctuationClass.Other, ClreqPunctuationPolicies.classify("中"));
    }

    @:test
    public static function testForcedHalfWidthAndPolicyFor():Void {
        new TestTraceRecorder("ClreqProfileCoverageTest").section("testForcedHalfWidthAndPolicyFor");
        // Hyphens are always forced half width
        Test.ok(ClreqPunctuationPolicies.forcedHalfWidth("-", new PunctuationWidthPolicy(null, null)));
        Test.ok(ClreqPunctuationPolicies.forcedHalfWidth("–", new PunctuationWidthPolicy(null, null)));

        // gbFixedSeparators
        final gbPolicy = new PunctuationWidthPolicy(null, true);
        Test.ok(ClreqPunctuationPolicies.forcedHalfWidth("～", gbPolicy));
        Test.ok(ClreqPunctuationPolicies.forcedHalfWidth("·", gbPolicy));
        Test.ok(ClreqPunctuationPolicies.forcedHalfWidth("•", gbPolicy));
        Test.ok(ClreqPunctuationPolicies.forcedHalfWidth("/", gbPolicy));
        Test.ok(!(ClreqPunctuationPolicies.forcedHalfWidth("，", gbPolicy)));

        // Kaiming interior style
        final kaimingPolicy = new PunctuationWidthPolicy(InteriorPunctuationStyle.Kaiming, false);
        Test.ok(ClreqPunctuationPolicies.forcedHalfWidth("（", kaimingPolicy)); // Opening
        Test.ok(ClreqPunctuationPolicies.forcedHalfWidth("）", kaimingPolicy)); // Closing
        Test.ok(ClreqPunctuationPolicies.forcedHalfWidth("，", kaimingPolicy)); // Pause not sentence end
        Test.ok(ClreqPunctuationPolicies.forcedHalfWidth("；", kaimingPolicy)); // Pause not sentence end
        Test.ok(!(ClreqPunctuationPolicies.forcedHalfWidth("。", kaimingPolicy))); // Sentence end stop (full width)
        Test.ok(!(ClreqPunctuationPolicies.forcedHalfWidth("！", kaimingPolicy))); // Sentence end stop
        Test.ok(!(ClreqPunctuationPolicies.forcedHalfWidth("？", kaimingPolicy))); // Sentence end stop
        Test.ok(!(ClreqPunctuationPolicies.forcedHalfWidth("．", kaimingPolicy))); // Sentence end stop
        Test.ok(!(ClreqPunctuationPolicies.forcedHalfWidth("中", kaimingPolicy))); // Other

        // policyFor
        final dash2Policy = ClreqPunctuationPolicies.policyFor("⸺");
        Test.equals(2.0, dash2Policy.defaultBodyEm);
        Test.equals(2.0, dash2Policy.defaultAdvanceEm);

        final hyphenPolicy = ClreqPunctuationPolicies.policyFor("-");
        Test.equals(0.5, hyphenPolicy.defaultBodyEm);
        Test.equals(0.5, hyphenPolicy.defaultAdvanceEm);

        final commaPolicy = ClreqPunctuationPolicies.policyFor("，");
        Test.equals(0.5, commaPolicy.defaultBodyEm);
        Test.equals(1.0, commaPolicy.defaultAdvanceEm);

        final openPolicy = ClreqPunctuationPolicies.policyFor("（");
        Test.equals(0.5, openPolicy.defaultBodyEm);
        Test.equals(1.0, openPolicy.defaultAdvanceEm);

        final closePolicy = ClreqPunctuationPolicies.policyFor("）");
        Test.equals(0.5, closePolicy.defaultBodyEm);
        Test.equals(1.0, closePolicy.defaultAdvanceEm);

        final hanPolicy = ClreqPunctuationPolicies.policyFor("字");
        Test.equals(1.0, hanPolicy.defaultBodyEm);
        Test.equals(1.0, hanPolicy.defaultAdvanceEm);
    }

    @:test
    public static function testForbiddenAtLineStartAndEnd():Void {
        new TestTraceRecorder("ClreqProfileCoverageTest").section("testForbiddenAtLineStartAndEnd");
        // None level allows everywhere
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineStart("，", KinsokuLevel.None)));
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineEnd("（", KinsokuLevel.None)));

        // forbiddenAtLineStart
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("，", KinsokuLevel.Basic));
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("）", KinsokuLevel.Basic));
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("～", KinsokuLevel.Basic));
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("·", KinsokuLevel.Basic));
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("•", KinsokuLevel.Basic));
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("/", KinsokuLevel.Basic));

        // Dash & Ellipsis only forbidden at line start in Strict level
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineStart("—", KinsokuLevel.Basic)));
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("—", KinsokuLevel.Strict));
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineStart("…", KinsokuLevel.Basic)));
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("…", KinsokuLevel.Strict));

        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineStart("（", KinsokuLevel.Strict)));
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineStart("字", KinsokuLevel.Strict)));

        // forbiddenAtLineEnd
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineEnd("（", KinsokuLevel.Basic));
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineEnd("/", KinsokuLevel.Basic)));
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineEnd("/", KinsokuLevel.Strict));
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineEnd("）", KinsokuLevel.Strict)));
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineEnd("字", KinsokuLevel.Strict)));
    }

    @:test
    public static function testPunctuationAdvanceAndSubstitutor():Void {
        new TestTraceRecorder("ClreqProfileCoverageTest").section("testPunctuationAdvanceAndSubstitutor");
        Test.equals(2.0, ClreqPunctuationAdvancePolicy.advanceEm("⸺", "⸺"));
        Test.equals(2.0, ClreqPunctuationAdvancePolicy.advanceEm("—", "⸺"));
        Test.equals(2.0, ClreqPunctuationAdvancePolicy.advanceEm("⸺", "——"));
        Test.equals(3.0, ClreqPunctuationAdvancePolicy.advanceEm("abc", "abc"));

        // String with surrogate pair
        Test.equals(1.0, ClreqPunctuationAdvancePolicy.advanceEm("😀", "dummy"));
        // Lone surrogates and non-surrogate combinations. A lone surrogate
        // written inside a string literal is replaced with '?' when the JS
        // test bundle re-serializes its sources, so these inputs are built
        // from code units at runtime to keep each unit intact everywhere.
        Test.equals(1.0, ClreqPunctuationAdvancePolicy.advanceEm(ClreqProfileCoverageTestHelpers.surrogateText([0xD800]), "dummy"));
        Test.equals(2.0, ClreqPunctuationAdvancePolicy.advanceEm(ClreqProfileCoverageTestHelpers.surrogateText([0xD800, 0x41]), "dummy")); // low < 0xDC00
        Test.equals(2.0, ClreqPunctuationAdvancePolicy.advanceEm(ClreqProfileCoverageTestHelpers.surrogateText([0xD800, 0xE000]), "dummy")); // low > 0xDFFF

        // Substitutors
        final preserveSubstitutor = new ClreqPunctuationGlyphSubstitutor(CjkPunctuationGlyphPolicy.PreserveInput);
        final preserveRes = preserveSubstitutor.substitute("……");
        Test.equals("……", preserveRes.displayText);
        Test.ok(preserveRes.reason.indexOf("preserve") >= 0);

        final preferSubstitutor = new ClreqPunctuationGlyphSubstitutor(CjkPunctuationGlyphPolicy.PreferClreqRecommendedCodepoints);
        final preferRes = preferSubstitutor.substitute("——");
        Test.equals("——", preferRes.sourceText);

        final forceSubstitutor = new ClreqPunctuationGlyphSubstitutor(CjkPunctuationGlyphPolicy.ForceClreqRecommendedCodepoints);
        final forceRes = forceSubstitutor.substitute("abc");
        Test.equals("abc", forceRes.displayText);
        Test.ok(forceRes.reason.indexOf("preserve") >= 0);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ClreqProfileCoverageTest");
    }
}

class ClreqProfileCoverageTestHelpers {
    public static function surrogateText(codes:Array<Int>):String {
        var output = "";
        var index:Int = 0;
        while (index < codes.length) {
            // Runtime code unit, not a literal: lone surrogates must survive
            // every re-serialization of the sources.
            output += String.fromCharCode(codes[index]);
            index += 1;
        }
        return output;
    }

    public static function containsInt(values:ReadOnlyArray<Int>, value:Int):Bool {
        var index:Int = 0;
        while (index < values.length) {
            if (values[index] == value) {
                return true;
            }
            index += 1;
        }
        return false;
    }
}
