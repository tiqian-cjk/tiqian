package org.tiqian.layout;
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
import std.Test;

import org.tiqian.core.TiqianError;
import std.Result;
class GraphemeClusterLayoutTest {
    @:test public static function astralCombiningMarkStaysWithItsHanBaseWithoutAutospace():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("GraphemeClusterLayoutTest");
        t.section("astralCombiningMarkStaysWithItsHanBaseWithoutAutospace");
        final r = ResultTools.propagate(GraphemeClusterLayoutTestHelpers.hanWithAstralCombiningMark());
        Test.ok(r.debug.autoSpaceDecisions.length == 0, AutoSpaceSingleGapTestSupport.renderAutoSpaceDecisions(r.debug.autoSpaceDecisions));
        Test.equals(ResultTools.propagate(TextRange.create(0, 3)).toString(), r.clusters[0].range.toString());
    
        return Ok(true);
    }

    @:test public static function selectionAndHitTestingNeverSplitAnAstralCombiningMark():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("GraphemeClusterLayoutTest");
        t.section("selectionAndHitTestingNeverSplitAnAstralCombiningMark");
        final r = ResultTools.propagate(GraphemeClusterLayoutTestHelpers.hanWithAstralCombiningMark());
        Test.equals(0, LayoutQueries.coerceSelectionOffset(r, 1, SourceBoundaryBias.Backward));
        Test.equals(3, LayoutQueries.coerceSelectionOffset(r, 1, SourceBoundaryBias.Forward));
        Test.equals(0, LayoutQueries.coerceSelectionOffset(r, 2, SourceBoundaryBias.Backward));
        Test.equals(3, LayoutQueries.coerceSelectionOffset(r, 2, SourceBoundaryBias.Forward));
        final splits:Array<String> = [];
        var x = 0.0;
        while (x <= 64.0) {
            final offset = LayoutQueries.getSelectionOffsetForPosition(r, x, 1.0);
            if (offset == 1 || offset == 2)
                splits.push("x=" + Std.int(x) + " offset=" + offset);
            x += 1.0;
        }
        Test.equals("", splits.join(", "));
    
        return Ok(true);
    }

    @:test public static function conjoiningJamoSequenceFormsOneCluster():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("GraphemeClusterLayoutTest");
        t.section("conjoiningJamoSequenceFormsOneCluster");
        final r = ResultTools.propagate(AutoSpaceSingleGapTestSupport.layout("\u1100\u1161\u11A8", []));
        Test.equals(1, r.clusters.length);
        Test.equals(ResultTools.propagate(TextRange.create(0, 3)).toString(), r.clusters[0].range.toString());
    
        return Ok(true);
    }

    @:test public static function unicodeWordsKeepTheirFontAndGraphemes():Result<Bool, TiqianError> {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("unicodeWordsKeepTheirFontAndGraphemes");
        final words = ["Việt", "мир", "κόσμος", "नमस्ते"];
        for (i in 0...words.length) {
            final r = ResultTools.propagate(AutoSpaceSingleGapTestSupport.layout(words[i], []));
            Test.equals(1, r.clusters.length);
            Test.equals("latin-primary", r.debug.fontDecisions[0].fontKey);
            Test.equals(words[i], r.clusters[0].text);
        }
        final russian = ResultTools.propagate(LineBreakRepairEngineTestSupport.layout("中文мир дома中文", 112));
        Test.equals(2, russian.lines.length);
        Test.ok(LineBreakRepairEngineTestSupport.lineText(russian, 0).indexOf("мир") >= 0);
        Test.ok(LineBreakRepairEngineTestSupport.lineText(russian, 1).indexOf("дома") >= 0);
        final east = ResultTools.propagate(AutoSpaceSingleGapTestSupport.layout("𗀀𛅰𘬀𬺰𱍐丽あＡ", []));
        Test.equals(8, east.clusters.length);
        for (i in 0...east.debug.fontDecisions.length)
            Test.equals("cjk-primary", east.debug.fontDecisions[i].fontKey);
        Test.equals(ResultTools.propagate(TextRange.create(0, 2)).toString(), LayoutQueries.getSelectionWordBoundary(east, 0).toString());
        final rtl = ResultTools.propagate(AutoSpaceSingleGapTestSupport.layout("عبאב", []));
        Test.equals(4, rtl.clusters.length);
        for (i in 0...rtl.debug.fontDecisions.length) {
            final d = rtl.debug.fontDecisions[i];
            Test.equals("symbol-fallback", d.fontKey);
            Test.ok(d.reason.indexOf("RightToLeftScriptPendingBidi") >= 0);
        }
    
        return Ok(true);
    }

    @:test public static function punctuationKeepsUnicodeBreakConstraints():Result<Bool, TiqianError> {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("punctuationKeepsUnicodeBreakConstraints");
        final strict = LineBreakRepairEngineTestSupport.fixed(KinsokuLevel.Strict, HangingPunctuationStyle.Disabled);
        final basic = LineBreakRepairEngineTestSupport.fixed(KinsokuLevel.Basic, HangingPunctuationStyle.Disabled);
        final marks = ["ゃ", "\u00A0", "\u2060", "\u202F"];
        for (i in 0...marks.length) {
            final text = "甲乙丙丁，" + marks[i] + "戊己";
            final input = new LayoutInput(new TiqianTextContent(text), null, null, ResultTools.propagate(LayoutConstraints.create(96)));
            final result = ResultTools.propagate(strict.layout(input));
            Test.ok(result.lines[0].range.end < 5, text);
            final relaxed = ResultTools.propagate(basic.layout(input));
            if (i == 0)
                Test.equals(5, relaxed.lines[0].range.end);
            else
                Test.ok(relaxed.lines[0].range.end < 5, text);
        }
    
        return Ok(true);
    }

    @:test public static function mixedScriptsShapeSeparatelyWithoutWordBreaks():Result<Bool, TiqianError> {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("mixedScriptsShapeSeparatelyWithoutWordBreaks");
        final words = ["abcनमस्ते", "नमस्तेabc", "abcΩ", "50%Привет"];
        for (i in 0...words.length) {
            final text = words[i];
            final r = ResultTools.propagate(LineBreakRepairEngineTestSupport.layout(text, 320));
            Test.equals(i == 3 ? 1 : 2, r.clusters.length);
            final first = UnicodeShapingScript.forRange(text, r.clusters[0].range, FontRole.WesternText);
            Test.equals(i == 3 ? "Cyrl" : (i == 1 ? "Deva" : "Latn"), first);
            if (i < 3) {
                final second = UnicodeShapingScript.forRange(text, r.clusters[1].range, FontRole.WesternText);
                Test.equals(i == 2 ? "Grek" : (i == 1 ? "Latn" : "Deva"), second);
            }
        }
        final mixed = ResultTools.propagate(LineBreakRepairEngineTestSupport.layout("中文abcनमस्ते", 160));
        Test.equals("abcनमस्ते", LineBreakRepairEngineTestSupport.lineText(mixed, 1));
    
        return Ok(true);
    }

    @:test public static function scriptChangesDoNotCreateWordBreaks():Result<Bool, TiqianError> {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("scriptChangesDoNotCreateWordBreaks");
        final samples = ["abcΩ", "coffeeनमस्ते", "Ωcoffee"];
        for (i in 0...samples.length) {
            final text = samples[i];
            final span = new LineBreakSpan(ResultTools.propagate(TextRange.create(0, text.length)), LineBreakPolicy.ProgressiveTechnical);
            final points = new SyllableHyphenator([3]);
            final results = [
                ResultTools.propagate(LineBreakRepairEngineTestSupport.layout(text, 600, null, points)),
                ResultTools.propagate(LineBreakRepairEngineTestSupport.layout(text, 600, null, points, [span]))
            ];
            for (j in 0...results.length) {
                final result = results[j];
                Test.equals(2, result.clusters.length);
                final opportunities = result.debug.breakOpportunityDecisions;
                for (k in 0...opportunities.length) {
                    final offsets = opportunities[k].breakOffsets;
                    for (n in 0...offsets.length)
                        Test.ok(offsets[n] == 0 || offsets[n] == text.length, text);
                }
            }
        }
    
        return Ok(true);
    }

    @:test public static function hangulUsesItsOwnShapingScript():Result<Bool, TiqianError> {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("hangulUsesItsOwnShapingScript");
        final samples = ["각", "각", "漢", "Ａ", "１", "。"];
        for (i in 0...samples.length) {
            final text = samples[i];
            final role = i == 5 ? FontRole.CjkPunctuation : FontRole.CjkText;
            final tag = UnicodeShapingScript.forRange(text, ResultTools.propagate(TextRange.create(0, text.length)), role);
            Test.equals(i < 2 ? "Hang" : "Hani", tag);
        }
    
        return Ok(true);
    }

    @:test public static function longCyrillicWordsWrapAsWords():Result<Bool, TiqianError> {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("longCyrillicWordsWrapAsWords");
        final word = "электроэнцефалографический";
        final result = ResultTools.propagate(LineBreakRepairEngineTestSupport.layout("测试中文" + word + "结束", 426));
        Test.ok(LineBreakRepairEngineTestSupport.hasText(result, word));
        Test.equals(word, LineBreakRepairEngineTestSupport.lineText(result, 1));
        Test.ok(LineBreakRepairEngineTestSupport.noHyphen(result));
        final narrow = ResultTools.propagate(LineBreakRepairEngineTestSupport.layout(word, 96));
        Test.ok(narrow.lines.length > 1);
        Test.ok(LineBreakRepairEngineTestSupport.noHyphen(narrow));
    
        return Ok(true);
    }

    @:test public static function westernCutsRespectGraphemeBoundaries():Result<Bool, TiqianError> {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("westernCutsRespectGraphemeBoundaries");
        final letter = TestHelpers.surrogateText([0xD837, 0xDF00]);
        final word = "a" + letter + "b";
        final narrow = ResultTools.propagate(LineBreakRepairEngineTestSupport.layout(word, 20));
        Test.ok(narrow.lines.length == 3);
        Test.equals(letter, LineBreakRepairEngineTestSupport.lineText(narrow, 1));
        final badPoints = new SyllableHyphenator([-1, 0, 2, 4, 5]);
        // All three inputs contain four UTF-16 units. Offset 2 is inside the middle grapheme.
        final samples = [word, "a-\u0301b", "a.\u0301b"];
        final span = new LineBreakSpan(ResultTools.propagate(TextRange.create(0, 4)), LineBreakPolicy.ProgressiveTechnical);
        for (i in 0...samples.length) {
            final regular = ResultTools.propagate(LineBreakRepairEngineTestSupport.layout(samples[i], 20, null, badPoints));
            final technical = ResultTools.propagate(LineBreakRepairEngineTestSupport.layout(samples[i], 20, null, badPoints, [span]));
            final results = [regular, technical];
            for (j in 0...results.length) {
                final result = results[j];
                for (k in 0...result.clusters.length) {
                    final range = result.clusters[k].range;
                    Test.ok(range.start != 2 && range.end != 2);
                }
                final opportunities = result.debug.breakOpportunityDecisions;
                for (k in 0...opportunities.length) {
                    final offsets = opportunities[k].breakOffsets;
                    for (n in 0...offsets.length)
                        Test.ok(offsets[n] >= 0 && offsets[n] != 2 && offsets[n] < 4);
                }
            }
        }
    
        return Ok(true);
    }

    @:test public static function onlyUppercaseLatinWordsAreAbbreviations():Result<Bool, TiqianError> {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("onlyUppercaseLatinWordsAreAbbreviations");
        final letter = TestHelpers.surrogateText([0xD837, 0xDF00]);
        final lowercase = ["éééé", letter + letter + letter + letter];
        for (i in 0...lowercase.length)
            Test.equals(4, ResultTools.propagate(LineBreakRepairEngineTestSupport.layout(lowercase[i], 20)).lines.length);
        final uppercase = ["NASA", "ÉÉÉÉ"];
        for (i in 0...uppercase.length)
            Test.equals(1, ResultTools.propagate(LineBreakRepairEngineTestSupport.layout(uppercase[i], 20)).lines.length);
    
        return Ok(true);
    }

    @:test public static function edgePunctuationKeepsCyrillicWordsIntact():Result<Bool, TiqianError> {
        new TestTraceRecorder("GraphemeClusterLayoutTest").section("edgePunctuationKeepsCyrillicWordsIntact");
        final word = "электроэнцефалографический";
        final tokens = [word + ",", word + ".", word + "!", "(" + word + ")"];
        for (i in 0...tokens.length) {
            final token = tokens[i];
            final result = ResultTools.propagate(LineBreakRepairEngineTestSupport.layout("测试中文" + token + "结束", 448));
            Test.ok(LineBreakRepairEngineTestSupport.lineText(result, 1).indexOf(word) >= 0, token);
            Test.ok(LineBreakRepairEngineTestSupport.noHyphen(result));
        }
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("GraphemeClusterLayoutTest");
    }
}

class GraphemeClusterLayoutTestHelpers {
    public static function hanWithAstralCombiningMark():Result<LayoutResult, TiqianError> {
        return Ok(ResultTools.propagate(AutoSpaceSingleGapTestSupport.layout(TestHelpers.surrogateText([0x4E2D, 0xD834, 0xDD67, 0x6587]), [])));
    }
}
