package org.tiqian.core;

import org.tiqian.test.TestHelpers;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import std.Result;
class SourceInteractionBoundariesCoverageTest {
    @:test
    public static function crlfStaysOneUnit():Result<Bool, TiqianError> {
        new TestTraceRecorder("SourceInteractionBoundariesCoverageTest").section("crlfStaysOneUnit");
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2]", "\r\n"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 1]", "\r"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 1, 2]", "a\n"));
    
        return Ok(true);
    }

    @:test
    public static function regionalIndicatorsPairUp():Result<Bool, TiqianError> {
        new TestTraceRecorder("SourceInteractionBoundariesCoverageTest").section("regionalIndicatorsPairUp");
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 4]", TestHelpers.surrogateText([0xD83C, 0xDDE6, 0xD83C, 0xDDE8])));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 4, 6]",
            TestHelpers.surrogateText([0xD83C, 0xDDE6, 0xD83C, 0xDDE6, 0xD83C, 0xDDE6])));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2, 3]", TestHelpers.surrogateText([0xD83C, 0xDDE6]) + "A"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2]", TestHelpers.surrogateText([0xD83C, 0xDDE6])));
    
        return Ok(true);
    }

    @:test
    public static function hangulJamoRunsMergeIntoSyllableBlocks():Result<Bool, TiqianError> {
        new TestTraceRecorder("SourceInteractionBoundariesCoverageTest").section("hangulJamoRunsMergeIntoSyllableBlocks");
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 3]", "\u1100\u1100\u1161"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 3]", "\u1100\u1161\u11A8"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 4]", "\u1100\u1161\u11A8\u11A8"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 1, 2]", "\u1100A"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2, 3]", "\u1100\u1161A"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2]", "\uA960\u1161"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2]", "\u1100\uD7B0"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 3]", "\u1100\u1161\uD7CB"));
    
        return Ok(true);
    }

    @:test
    public static function precomposedHangulSyllablesAbsorbJamo():Result<Bool, TiqianError> {
        new TestTraceRecorder("SourceInteractionBoundariesCoverageTest").section("precomposedHangulSyllablesAbsorbJamo");
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 3]", "\uAC00\u1161\u11A8"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2]", "\uAC01\u11A8"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 1, 2]", "\uAC01A"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2]", "\uAC00\u11A8"));
    
        return Ok(true);
    }

    @:test
    public static function extendersAttachToThePrecedingUnit():Result<Bool, TiqianError> {
        new TestTraceRecorder("SourceInteractionBoundariesCoverageTest").section("extendersAttachToThePrecedingUnit");
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2]", "a\u0301"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2]", "a\uFE0F"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 3]", "a" + TestHelpers.surrogateText([0xDB40, 0xDD00])));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 3]", "a" + TestHelpers.surrogateText([0xD834, 0xDD67])));
        final scotland:String = TestHelpers.surrogateText([
            0xD83C, 0xDFF4, 0xDB40, 0xDC67, 0xDB40, 0xDC62,
            0xDB40, 0xDC65, 0xDB40, 0xDC6E, 0xDB40, 0xDC67
        ]);
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 12]", scotland));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2]", "\uAC00\u200C"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 1, 2]", "aA"));
    
        return Ok(true);
    }

    @:test
    public static function bandEdgesAndGapsExerciseEveryRangeArm():Result<Bool, TiqianError> {
        new TestTraceRecorder("SourceInteractionBoundariesCoverageTest").section("bandEdgesAndGapsExerciseEveryRangeArm");
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 1, 2]", "\rA"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 1, 2]", "a\u1100"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2, 3]", "\u1100\u1161\uE000"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 1, 2]", TestHelpers.surrogateText([0xD800, 0xE000])));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 1, 3]", "a" + TestHelpers.surrogateText([0xDB40, 0xDDF0])));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 1, 3]", "a" + TestHelpers.surrogateText([0xDB40, 0xDCA0])));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2, 3]", TestHelpers.surrogateText([0xD83D, 0xDC4D]) + "\u7532"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2, 4]", TestHelpers.surrogateText([0xD83D, 0xDC4D, 0xD83D, 0xDE00])));
    
        return Ok(true);
    }

    @:test
    public static function emojiModifiersExtendAnyPrecedingUnit():Result<Bool, TiqianError> {
        new TestTraceRecorder("SourceInteractionBoundariesCoverageTest").section("emojiModifiersExtendAnyPrecedingUnit");
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 4]", TestHelpers.surrogateText([0xD83D, 0xDC4D, 0xD83C, 0xDFFB])));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 5]", TestHelpers.surrogateText([0xD83D, 0xDC4D, 0xD83C, 0xDFFB]) + "\uFE0F"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 3]", "a" + TestHelpers.surrogateText([0xD83C, 0xDFFB])));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2]", TestHelpers.surrogateText([0xD83D, 0xDC4D])));
    
        return Ok(true);
    }

    @:test
    public static function zwjChainsJoinOnlyExtendedPictographic():Result<Bool, TiqianError> {
        new TestTraceRecorder("SourceInteractionBoundariesCoverageTest").section("zwjChainsJoinOnlyExtendedPictographic");
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 8]",
            TestHelpers.surrogateText([0xD83D, 0xDC69, 0x200D, 0xD83D, 0xDC69, 0x200D, 0xD83D, 0xDC66])));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2]", "a\u200D"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 3, 4]", TestHelpers.surrogateText([0xD83D, 0xDC69]) + "\u200Da"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2, 3]", "a\u200Da"));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 7]",
            TestHelpers.surrogateText([0xD83D, 0xDC4D, 0x200D, 0xD83D, 0xDC4D, 0xD83C, 0xDFFB])));
    
        return Ok(true);
    }

    @:test
    public static function unpairedSurrogatesFallBackToSingleUnits():Result<Bool, TiqianError> {
        new TestTraceRecorder("SourceInteractionBoundariesCoverageTest").section("unpairedSurrogatesFallBackToSingleUnits");
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 1, 2]", TestHelpers.surrogateText([0x61, 0xD800])));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 1, 2, 3]", TestHelpers.surrogateText([0x61, 0xD800, 0x41])));
        ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.assertBoundaries("[0, 2, 3]", TestHelpers.surrogateText([0xD83D, 0xDE00]) + "A"));
    
        return Ok(true);
    }

    @:test(except = ["swift", "rust"])
    public static function codePointAtCompatCoversEverySurrogateCase():Void {
        new TestTraceRecorder("SourceInteractionBoundariesCoverageTest").section("codePointAtCompatCoversEverySurrogateCase");
        TracedAssertions.assertEqualsInt(97, SourceInteractionBoundaries.codePointAtCompat("a", 0, 1));
        TracedAssertions.assertEqualsInt(0x1F600, SourceInteractionBoundaries.codePointAtCompat(TestHelpers.surrogateText([0xD83D, 0xDE00]), 0, 2));
        TracedAssertions.assertEqualsInt(0xD800, SourceInteractionBoundaries.codePointAtCompat(TestHelpers.surrogateText([0x61, 0xD800]), 1, 2));
        TracedAssertions.assertEqualsInt(0xD800, SourceInteractionBoundaries.codePointAtCompat(TestHelpers.surrogateText([0x61, 0xD800, 0x41]), 1, 3));
    }

    @:test
    public static function rangeBoundariesRespectTheRequestedWindow():Result<Bool, TiqianError> {
        new TestTraceRecorder("SourceInteractionBoundariesCoverageTest").section("rangeBoundariesRespectTheRequestedWindow");
        TracedAssertions.assertEqualsRendered("[1, 2, 3]",
            SourceInteractionBoundariesCoverageTestHelpers.renderInts(SourceInteractionBoundaries.interactionBoundaries("abcd", ResultTools.propagate(TextRange.create(1, 3)))));
        TracedAssertions.assertEqualsRendered("[2]",
            SourceInteractionBoundariesCoverageTestHelpers.renderInts(SourceInteractionBoundaries.interactionBoundaries("ab", ResultTools.propagate(TextRange.create(5, 9)))));
        final emojiB:String = TestHelpers.surrogateText([0xD83D, 0xDE00]) + "b";
        TracedAssertions.assertEqualsRendered("[0, 2, 3]",
            SourceInteractionBoundariesCoverageTestHelpers.renderInts(SourceInteractionBoundaries.sourceGraphemeBoundaries(emojiB, ResultTools.propagate(TextRange.create(0, 3)))));
    
        return Ok(true);
    }

    @:test
    public static function coercionHonoursEveryBiasAndEdgeCase():Result<Bool, TiqianError> {
        new TestTraceRecorder("SourceInteractionBoundariesCoverageTest").section("coercionHonoursEveryBiasAndEdgeCase");
        final family:String = TestHelpers.surrogateText([
            0xD83D, 0xDC68, 0x200D, 0xD83D, 0xDC69, 0x200D, 0xD83D, 0xDC67, 0x200D, 0xD83D, 0xDC67
        ]);
        TracedAssertions.assertEqualsInt(11, family.length);
        final familyRange:TextRange = ResultTools.propagate(TextRange.create(0, 11));
        TracedAssertions.assertEqualsInt(0, SourceInteractionBoundaries.coerceToInteractionBoundary(family, 2, familyRange, SourceBoundaryBias.Nearest));
        TracedAssertions.assertEqualsInt(0, SourceInteractionBoundaries.coerceToInteractionBoundary(family, 2, familyRange, SourceBoundaryBias.Backward));
        TracedAssertions.assertEqualsInt(11, SourceInteractionBoundaries.coerceToInteractionBoundary(family, 2, familyRange, SourceBoundaryBias.Forward));
        final emojiB:String = TestHelpers.surrogateText([0xD83D, 0xDE00]) + "b";
        final emojiRange:TextRange = ResultTools.propagate(TextRange.create(0, 3));
        TracedAssertions.assertEqualsInt(2, SourceInteractionBoundaries.coerceToInteractionBoundary(emojiB, 2, emojiRange, SourceBoundaryBias.Nearest));
        TracedAssertions.assertEqualsInt(3, SourceInteractionBoundaries.coerceToInteractionBoundary(emojiB, 9, emojiRange, SourceBoundaryBias.Backward));
        TracedAssertions.assertEqualsInt(0, SourceInteractionBoundaries.coerceToInteractionBoundary(emojiB, -1, emojiRange, SourceBoundaryBias.Forward));
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("SourceInteractionBoundariesCoverageTest");
    }
}

class SourceInteractionBoundariesCoverageTestHelpers {
    public static function boundaries(text:String):Result<Array<Int>, TiqianError> {
        return Ok(SourceInteractionBoundaries.interactionBoundaries(text, ResultTools.propagate(TextRange.create(0, text.length))));
    }

    public static function assertBoundaries(expected:String, text:String):Result<Bool, TiqianError> {
        TracedAssertions.assertEqualsRendered(expected,
            SourceInteractionBoundariesCoverageTestHelpers.renderInts(ResultTools.propagate(SourceInteractionBoundariesCoverageTestHelpers.boundaries(text))));
    
        return Ok(true);
    }

    public static function renderInts(values:Array<Int>):String {
        var output:String = "[";
        var index:Int = 0;
        while (index < values.length) {
            if (index > 0) {
                output += ", ";
            }
            output += Std.string(values[index]);
            index += 1;
        }
        return output + "]";
    }
}
