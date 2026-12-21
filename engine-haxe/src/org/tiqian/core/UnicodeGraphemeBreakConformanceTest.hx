package org.tiqian.core;

import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import std.Result;
class UnicodeGraphemeBreakConformanceTest {
    @:test
    public static function sourceBoundariesMatchEveryGraphemeBreakTestCase():Result<Bool, TiqianError> {
        new TestTraceRecorder("UnicodeGraphemeBreakConformanceTest").section("sourceBoundariesMatchEveryGraphemeBreakTestCase");
        final units:Array<Int> = UnicodeGraphemeBreakTestSource.TEST_UNITS;
        final lines:Array<Int> = UnicodeGraphemeBreakConformanceTestHelpers.caseLines(units);
        final failures:Array<String> = [];
        var index:Int = 0;
        while (index < lines.length) {
            final failure:String = ResultTools.propagate(UnicodeGraphemeBreakConformanceTestHelpers.checkCase(units, lines[index], lines[index + 1]));
            if (failure.length > 0) {
                failures.push(failure);
            }
            index += 2;
        }
        TracedAssertions.assertEqualsInt(853, Std.int(lines.length / 2));
        TracedAssertions.assertEqualsRendered("", failures.join("\n"));
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("UnicodeGraphemeBreakConformanceTest");
    }
}

class UnicodeGraphemeBreakConformanceTestHelpers {
    private static final LINE_FEED:Int = 0x0A;
    private static final SPACE:Int = 0x20;
    private static final COMMENT:Int = 0x23;
    private static final BREAK_MARK:Int = 0xF7;
    private static final NO_BREAK_MARK:Int = 0xD7;

    /** Start and end offsets of every non-comment line, flattened in pairs. */
    public static function caseLines(units:Array<Int>):Array<Int> {
        final lines:Array<Int> = [];
        var lineStart:Int = 0;
        while (lineStart < units.length) {
            var lineEnd:Int = lineStart;
            while (lineEnd < units.length && units[lineEnd] != LINE_FEED) {
                lineEnd++;
            }
            if (lineEnd > lineStart && units[lineStart] != COMMENT) {
                lines.push(lineStart);
                lines.push(lineEnd);
            }
            lineStart = lineEnd + 1;
        }
        return lines;
    }

    /** Empty when the boundaries match; otherwise the case line with both boundary lists. */
    public static function checkCase(units:Array<Int>, start:Int, end:Int):Result<String, TiqianError> {
        final text = new StringBuf();
        final expected:Array<Int> = [];
        var offset:Int = 0;
        var index:Int = start;
        while (index < end) {
            final unit:Int = units[index];
            if (unit == BREAK_MARK) {
                expected.push(offset);
                index++;
            } else if (unit == NO_BREAK_MARK || unit == SPACE) {
                index++;
            } else {
                var codePoint:Int = 0;
                while (index < end && units[index] != SPACE) {
                    codePoint = codePoint * 16 + hexValue(units[index]);
                    index++;
                }
                text.add(String.fromCharCode(codePoint));
                offset += codePoint > 0xFFFF ? 2 : 1;
            }
        }
        final source:String = text.toString();
        final actual:Array<Int> = SourceInteractionBoundaries.interactionBoundaries(source, ResultTools.propagate(TextRange.create(0, source.length)));
        final expectedText:String = render(expected);
        final actualText:String = render(actual);
        if (expectedText == actualText) {
            return Ok("");
        }
        final line = new StringBuf();
        var lineIndex:Int = start;
        while (lineIndex < end) {
            line.add(String.fromCharCode(units[lineIndex]));
            lineIndex++;
        }
        return Ok(line.toString() + " expected " + expectedText + " actual " + actualText);
    }

    private static function hexValue(unit:Int):Int {
        if (unit >= 0x30 && unit <= 0x39) {
            return unit - 0x30;
        }
        if (unit >= 0x41 && unit <= 0x46) {
            return unit - 0x41 + 10;
        }
        return unit - 0x61 + 10;
    }

    private static function render(values:Array<Int>):String {
        final parts:Array<String> = [];
        var index:Int = 0;
        while (index < values.length) {
            parts.push(Std.string(values[index]));
            index++;
        }
        return "[" + parts.join(", ") + "]";
    }
}

/** The UAX #29 grapheme conformance cases (`engine-haxe/data/grapheme-break-test.txt`). */
@:build(DataTables.codeUnitsField("engine-haxe/data/grapheme-break-test.txt", "TEST_UNITS"))
class UnicodeGraphemeBreakTestSource {}
