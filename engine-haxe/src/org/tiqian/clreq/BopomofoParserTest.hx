package org.tiqian.clreq;

import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

class BopomofoParserTest {
    @:test
    public static function yinpingHasNoMark():Void {
        new TestTraceRecorder("BopomofoParserTest").section("yinpingHasNoMark");
        final reading = BopomofoParser.parse("ㄓㄨㄥ");
        Test.equals((["ㄓ", "ㄨ", "ㄥ"] : std.ReadOnlyArray<String>), reading.symbols);
        Test.equals(BopomofoTone.Yinping, reading.tone);
    }

    @:test
    public static function suffixMarksAreToneAndStripped():Void {
        new TestTraceRecorder("BopomofoParserTest").section("suffixMarksAreToneAndStripped");
        Test.equals((new BopomofoReading(["ㄔ", "ㄤ"], BopomofoTone.Yangping)).symbols, BopomofoParser.parse("ㄔㄤˊ").symbols);
        Test.equals((new BopomofoReading(["ㄔ", "ㄤ"], BopomofoTone.Yangping)).tone, BopomofoParser.parse("ㄔㄤˊ").tone);
        Test.equals((new BopomofoReading(["ㄋ", "ㄧ"], BopomofoTone.Shang)).symbols, BopomofoParser.parse("ㄋㄧˇ").symbols);
        Test.equals((new BopomofoReading(["ㄋ", "ㄧ"], BopomofoTone.Shang)).tone, BopomofoParser.parse("ㄋㄧˇ").tone);
        Test.equals((new BopomofoReading(["ㄑ", "ㄩ"], BopomofoTone.Qu)).symbols, BopomofoParser.parse("ㄑㄩˋ").symbols);
        Test.equals((new BopomofoReading(["ㄑ", "ㄩ"], BopomofoTone.Qu)).tone, BopomofoParser.parse("ㄑㄩˋ").tone);
        Test.equals((new BopomofoReading(["ㄇ", "ㄚ"], BopomofoTone.Yinping)).symbols, BopomofoParser.parse("ㄇㄚˉ").symbols);
        Test.equals((new BopomofoReading(["ㄇ", "ㄚ"], BopomofoTone.Yinping)).tone, BopomofoParser.parse("ㄇㄚˉ").tone);
    }

    @:test
    public static function neutralToneIsPrefixed():Void {
        new TestTraceRecorder("BopomofoParserTest").section("neutralToneIsPrefixed");
        final reading = BopomofoParser.parse("˙ㄉㄜ");
        Test.equals((["ㄉ", "ㄜ"] : std.ReadOnlyArray<String>), reading.symbols);
        Test.equals(BopomofoTone.Neutral, reading.tone);
    }

    @:test
    public static function singleSymbol():Void {
        new TestTraceRecorder("BopomofoParserTest").section("singleSymbol");
        Test.equals((new BopomofoReading(["ㄦ"], BopomofoTone.Yangping)).symbols, BopomofoParser.parse("ㄦˊ").symbols);
        Test.equals((new BopomofoReading(["ㄦ"], BopomofoTone.Yangping)).tone, BopomofoParser.parse("ㄦˊ").tone);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("BopomofoParserTest");
    }
}
