package org.tiqian.layout;

import org.tiqian.core.CoreTestSupport;
import org.tiqian.clreq.HangingPunctuationStyle;
import org.tiqian.clreq.KinsokuLevel;
import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.LineBreakPolicy;
import org.tiqian.core.LineBreakSpan;
import org.tiqian.linebreak.Hyphenator.SyllableHyphenator;
import org.tiqian.core.LayoutInput;
import org.tiqian.core.TiqianTextContent;
import org.tiqian.core.LayoutQueries;
import org.tiqian.font.FontRole;
import org.tiqian.shaping.UnicodeShapingScript;
import org.tiqian.core.LayoutResult;
import org.tiqian.core.SourceBoundaryBias;
import org.tiqian.core.TextRange;
import org.tiqian.test.TestHelpers;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

class GraphemeClusterLayoutTest {
    @:test public static function astralCombiningMarkStaysWithItsHanBaseWithoutAutospace():Void {
        final t = new TestTraceRecorder("GraphemeClusterLayoutTest");
        t.section("astralCombiningMarkStaysWithItsHanBaseWithoutAutospace");
        final r = GraphemeClusterLayoutTestHelpers.hanWithAstralCombiningMark();
        TracedAssertions.assertTrue(r.debug.autoSpaceDecisions.length == 0,
            AutoSpaceSingleGapTestSupport.renderAutoSpaceDecisions(r.debug.autoSpaceDecisions));
        TracedAssertions.assertEqualsRendered(CoreTestSupport.textRange(0, 3).toString(), r.clusters[0].range.toString());
    }

    @:test public static function selectionAndHitTestingNeverSplitAnAstralCombiningMark():Void {
        final t = new TestTraceRecorder("GraphemeClusterLayoutTest");
        t.section("selectionAndHitTestingNeverSplitAnAstralCombiningMark");
        final r = GraphemeClusterLayoutTestHelpers.hanWithAstralCombiningMark();
        TracedAssertions.assertEqualsInt(0, LayoutQueries.coerceSelectionOffset(r, 1, SourceBoundaryBias.Backward));
        TracedAssertions.assertEqualsInt(3, LayoutQueries.coerceSelectionOffset(r, 1, SourceBoundaryBias.Forward));
        TracedAssertions.assertEqualsInt(0, LayoutQueries.coerceSelectionOffset(r, 2, SourceBoundaryBias.Backward));
        TracedAssertions.assertEqualsInt(3, LayoutQueries.coerceSelectionOffset(r, 2, SourceBoundaryBias.Forward));
        final splits:Array<String> = [];
        var x = 0.0;
        while (x <= 64.0) {
            final offset = LayoutQueries.getSelectionOffsetForPosition(r, x, 1.0);
            if (offset == 1 || offset == 2)
                splits.push("x=" + Std.int(x) + " offset=" + offset);
            x += 1.0;
        }
        TracedAssertions.assertEqualsRendered("", splits.join(", "));
    }

    @:test public static function conjoiningJamoSequenceFormsOneCluster():Void {
        final t = new TestTraceRecorder("GraphemeClusterLayoutTest");
        t.section("conjoiningJamoSequenceFormsOneCluster");
        final r = AutoSpaceSingleGapTestSupport.layout("\u1100\u1161\u11A8", []);
        TracedAssertions.assertEqualsInt(1, r.clusters.length);
        TracedAssertions.assertEqualsRendered(CoreTestSupport.textRange(0, 3).toString(), r.clusters[0].range.toString());
    }

    @:test public static function unicodeWordsKeepTheirFontAndGraphemes():Void {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("unicodeWordsKeepTheirFontAndGraphemes");
        final words = ["Việt", "мир", "κόσμος", "नमस्ते"];
        for (i in 0...words.length) {
            final r = AutoSpaceSingleGapTestSupport.layout(words[i], []);
            TracedAssertions.assertEqualsInt(1, r.clusters.length);
            TracedAssertions.assertEqualsRendered("latin-primary", r.debug.fontDecisions[0].fontKey);
            TracedAssertions.assertEqualsRendered(words[i], r.clusters[0].text);
        }
        final russian = LineBreakRepairEngineTestSupport.layout("中文мир дома中文", 112);
        TracedAssertions.assertEqualsInt(2, russian.lines.length);
        TracedAssertions.assertTrue(LineBreakRepairEngineTestSupport.lineText(russian, 0).indexOf("мир") >= 0);
        TracedAssertions.assertTrue(LineBreakRepairEngineTestSupport.lineText(russian, 1).indexOf("дома") >= 0);
        final east = AutoSpaceSingleGapTestSupport.layout("𗀀𛅰𘬀𬺰𱍐丽あＡ", []);
        TracedAssertions.assertEqualsInt(8, east.clusters.length);
        for (i in 0...east.debug.fontDecisions.length)
            TracedAssertions.assertEqualsRendered("cjk-primary", east.debug.fontDecisions[i].fontKey);
        TracedAssertions.assertEqualsRendered(CoreTestSupport.textRange(0, 2).toString(), LayoutQueries.getSelectionWordBoundary(east, 0).toString());
        final rtl = AutoSpaceSingleGapTestSupport.layout("عبאב", []);
        TracedAssertions.assertEqualsInt(4, rtl.clusters.length);
        for (i in 0...rtl.debug.fontDecisions.length) {
            final d = rtl.debug.fontDecisions[i];
            TracedAssertions.assertEqualsRendered("symbol-fallback", d.fontKey);
            TracedAssertions.assertTrue(d.reason.indexOf("RightToLeftScriptPendingBidi") >= 0);
        }
    }

    @:test public static function punctuationKeepsUnicodeBreakConstraints():Void {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("punctuationKeepsUnicodeBreakConstraints");
        final strict = LineBreakRepairEngineTestSupport.fixed(KinsokuLevel.Strict, HangingPunctuationStyle.Disabled);
        final basic = LineBreakRepairEngineTestSupport.fixed(KinsokuLevel.Basic, HangingPunctuationStyle.Disabled);
        final marks = ["ゃ", "\u00A0", "\u2060", "\u202F"];
        for (i in 0...marks.length) {
            final text = "甲乙丙丁，" + marks[i] + "戊己";
            final input = new LayoutInput(new TiqianTextContent(text), null, null, CoreTestSupport.layoutConstraints(96));
            final result = CoreTestSupport.expectOk(strict.layout(input), "layout");
            TracedAssertions.assertTrue(result.lines[0].range.end < 5, text);
            final relaxed = CoreTestSupport.expectOk(basic.layout(input), "layout");
            if (i == 0)
                TracedAssertions.assertEqualsInt(5, relaxed.lines[0].range.end);
            else
                TracedAssertions.assertTrue(relaxed.lines[0].range.end < 5, text);
        }
    }

    @:test public static function mixedScriptsShapeSeparatelyWithoutWordBreaks():Void {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("mixedScriptsShapeSeparatelyWithoutWordBreaks");
        final words = ["abcनमस्ते", "नमस्तेabc", "abcΩ", "50%Привет"];
        for (i in 0...words.length) {
            final text = words[i];
            final r = LineBreakRepairEngineTestSupport.layout(text, 320);
            TracedAssertions.assertEqualsInt(i == 3 ? 1 : 2, r.clusters.length);
            final first = UnicodeShapingScript.forRange(text, r.clusters[0].range, FontRole.WesternText);
            TracedAssertions.assertEqualsRendered(i == 3 ? "Cyrl" : (i == 1 ? "Deva" : "Latn"), first);
            if (i < 3) {
                final second = UnicodeShapingScript.forRange(text, r.clusters[1].range, FontRole.WesternText);
                TracedAssertions.assertEqualsRendered(i == 2 ? "Grek" : (i == 1 ? "Latn" : "Deva"), second);
            }
        }
        final mixed = LineBreakRepairEngineTestSupport.layout("中文abcनमस्ते", 160);
        TracedAssertions.assertEqualsString("abcनमस्ते", LineBreakRepairEngineTestSupport.lineText(mixed, 1));
    }

    @:test public static function scriptChangesDoNotCreateWordBreaks():Void {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("scriptChangesDoNotCreateWordBreaks");
        final samples = ["abcΩ", "coffeeनमस्ते", "Ωcoffee"];
        for (i in 0...samples.length) {
            final text = samples[i];
            final span = new LineBreakSpan(CoreTestSupport.textRange(0, text.length), LineBreakPolicy.ProgressiveTechnical);
            final points = new SyllableHyphenator([3]);
            final results = [
                LineBreakRepairEngineTestSupport.layout(text, 600, null, points),
                LineBreakRepairEngineTestSupport.layout(text, 600, null, points, [span])
            ];
            for (j in 0...results.length) {
                final result = results[j];
                TracedAssertions.assertEqualsInt(2, result.clusters.length);
                final opportunities = result.debug.breakOpportunityDecisions;
                for (k in 0...opportunities.length) {
                    final offsets = opportunities[k].breakOffsets;
                    for (n in 0...offsets.length)
                        TracedAssertions.assertTrue(offsets[n] == 0 || offsets[n] == text.length, text);
                }
            }
        }
    }

    @:test public static function hangulUsesItsOwnShapingScript():Void {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("hangulUsesItsOwnShapingScript");
        final samples = ["각", "각", "漢", "Ａ", "１", "。"];
        for (i in 0...samples.length) {
            final text = samples[i];
            final role = i == 5 ? FontRole.CjkPunctuation : FontRole.CjkText;
            final tag = UnicodeShapingScript.forRange(text, CoreTestSupport.textRange(0, text.length), role);
            TracedAssertions.assertEqualsRendered(i < 2 ? "Hang" : "Hani", tag);
        }
    }

    @:test public static function longCyrillicWordsWrapAsWords():Void {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("longCyrillicWordsWrapAsWords");
        final word = "электроэнцефалографический";
        final result = LineBreakRepairEngineTestSupport.layout("测试中文" + word + "结束", 426);
        TracedAssertions.assertTrue(LineBreakRepairEngineTestSupport.hasText(result, word));
        TracedAssertions.assertEqualsString(word, LineBreakRepairEngineTestSupport.lineText(result, 1));
        TracedAssertions.assertTrue(LineBreakRepairEngineTestSupport.noHyphen(result));
        final narrow = LineBreakRepairEngineTestSupport.layout(word, 96);
        TracedAssertions.assertTrue(narrow.lines.length > 1);
        TracedAssertions.assertTrue(LineBreakRepairEngineTestSupport.noHyphen(narrow));
    }

    @:test public static function westernCutsRespectGraphemeBoundaries():Void {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("westernCutsRespectGraphemeBoundaries");
        final letter = TestHelpers.surrogateText([0xD837, 0xDF00]);
        final word = "a" + letter + "b";
        final narrow = LineBreakRepairEngineTestSupport.layout(word, 20);
        TracedAssertions.assertTrue(narrow.lines.length == 3);
        TracedAssertions.assertEqualsString(letter, LineBreakRepairEngineTestSupport.lineText(narrow, 1));
        final badPoints = new SyllableHyphenator([-1, 0, 2, 4, 5]);
        // All three inputs contain four UTF-16 units. Offset 2 is inside the middle grapheme.
        final samples = [word, "a-\u0301b", "a.\u0301b"];
        final span = new LineBreakSpan(CoreTestSupport.textRange(0, 4), LineBreakPolicy.ProgressiveTechnical);
        for (i in 0...samples.length) {
            final regular = LineBreakRepairEngineTestSupport.layout(samples[i], 20, null, badPoints);
            final technical = LineBreakRepairEngineTestSupport.layout(samples[i], 20, null, badPoints, [span]);
            final results = [regular, technical];
            for (j in 0...results.length) {
                final result = results[j];
                for (k in 0...result.clusters.length) {
                    final range = result.clusters[k].range;
                    TracedAssertions.assertTrue(range.start != 2 && range.end != 2);
                }
                final opportunities = result.debug.breakOpportunityDecisions;
                for (k in 0...opportunities.length) {
                    final offsets = opportunities[k].breakOffsets;
                    for (n in 0...offsets.length)
                        TracedAssertions.assertTrue(offsets[n] >= 0 && offsets[n] != 2 && offsets[n] < 4);
                }
            }
        }
    }

    @:test public static function onlyUppercaseLatinWordsAreAbbreviations():Void {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("onlyUppercaseLatinWordsAreAbbreviations");
        final letter = TestHelpers.surrogateText([0xD837, 0xDF00]);
        final lowercase = ["éééé", letter + letter + letter + letter];
        for (i in 0...lowercase.length)
            TracedAssertions.assertEqualsInt(4, LineBreakRepairEngineTestSupport.layout(lowercase[i], 20).lines.length);
        final uppercase = ["NASA", "ÉÉÉÉ"];
        for (i in 0...uppercase.length)
            TracedAssertions.assertEqualsInt(1, LineBreakRepairEngineTestSupport.layout(uppercase[i], 20).lines.length);
    }

    @:test public static function edgePunctuationKeepsCyrillicWordsIntact():Void {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("edgePunctuationKeepsCyrillicWordsIntact");
        final word = "электроэнцефалографический";
        final tokens = [word + ",", word + ".", word + "!", "(" + word + ")"];
        for (i in 0...tokens.length) {
            final token = tokens[i];
            final result = LineBreakRepairEngineTestSupport.layout("测试中文" + token + "结束", 448);
            TracedAssertions.assertTrue(LineBreakRepairEngineTestSupport.lineText(result, 1).indexOf(word) >= 0, token);
            TracedAssertions.assertTrue(LineBreakRepairEngineTestSupport.noHyphen(result));
        }
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("GraphemeClusterLayoutTest");
    }
}

class GraphemeClusterLayoutTestHelpers {
    public static function hanWithAstralCombiningMark():LayoutResult {
        return AutoSpaceSingleGapTestSupport.layout(TestHelpers.surrogateText([0x4E2D, 0xD834, 0xDD67, 0x6587]), []);
    }
}
