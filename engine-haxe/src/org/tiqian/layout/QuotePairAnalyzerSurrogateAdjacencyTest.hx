package org.tiqian.layout;

import org.tiqian.layout.QuotePairAnalyzer.QuotePair;
import org.tiqian.layout.QuotePairAnalyzer.QuoteType;
import org.tiqian.test.TestHelpers;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.core.TiqianError;
import std.Test;
import std.Result;

class QuotePairAnalyzerSurrogateAdjacencyTest {
    @:test public static function lowQuoteCodePointsTakeTheSwitchDefaultWithoutPairing():Result<Bool, TiqianError> {
        QuotePairAnalyzerSurrogateAdjacencyTestSupport.rec("lowQuoteCodePointsTakeTheSwitchDefaultWithoutPairing");
        {
            final _exp = [new QuotePair(2, 3, QuoteType.Double)];
            final _act = ResultTools.propagate(new QuotePairAnalyzer().analyze("\u201A\u201B\u201C\u201D"));
            Test.equals(_exp.length, _act.length);
            var _i = 0;
            while (_i < _exp.length) {
                Test.equals(_exp[_i].openIndex, _act[_i].openIndex);
                Test.equals(_exp[_i].closeIndex, _act[_i].closeIndex);
                Test.equals(_exp[_i].quoteType, _act[_i].quoteType);
                _i += 1;
            }
        };
            return Ok(true);
    }

    @:test(except = ["swift", "rust"]) public static function apostropheAfterASurrogatePairWalksTheCombineArmBefore():Void {
        QuotePairAnalyzerSurrogateAdjacencyTestSupport.rec("apostropheAfterASurrogatePairWalksTheCombineArmBefore");
        switch (QuotePairAnalyzer.isNonCjkInWordApostrophe(TestHelpers.surrogateText([0xD83D, 0xDE00, 0x2019, 0x78]), 2)) {
            case Ok(v): Test.ok(!(v));
            case Err(e): Test.fail(Std.string(e));
        }
        Test.expectErr(QuotePairAnalyzer.isNonCjkInWordApostrophe(TestHelpers.surrogateText([0xDC00, 0x2019, 0x78]), 1));
        Test.expectErr(QuotePairAnalyzer.isNonCjkInWordApostrophe(TestHelpers.surrogateText([0x61, 0x62, 0xDC00, 0x2019, 0x78]), 3));
        switch (QuotePairAnalyzer.isNonCjkInWordApostrophe("\uE000\u2019b", 1)) {
            case Ok(v): Test.ok(!(v));
            case Err(e): Test.fail(Std.string(e));
        }
        Test.expectErr(QuotePairAnalyzer.isNonCjkInWordApostrophe(TestHelpers.surrogateText([0x78, 0xDC00, 0xDC00, 0x2019, 0x78]), 3));
    }

    @:test(except = ["swift", "rust"]) public static function apostropheBeforeASurrogateWalksBothLowCheckArms():Void {
        QuotePairAnalyzerSurrogateAdjacencyTestSupport.rec("apostropheBeforeASurrogateWalksBothLowCheckArms");
        switch (QuotePairAnalyzer.isNonCjkInWordApostrophe(TestHelpers.surrogateText([0x61, 0x2019, 0xD83D, 0xDE00]), 1)) {
            case Ok(v): Test.ok(!(v));
            case Err(e): Test.fail(Std.string(e));
        }
        Test.expectErr(QuotePairAnalyzer.isNonCjkInWordApostrophe(TestHelpers.surrogateText([0x61, 0x2019, 0xD83D, 0x62]), 1));
    }

    @:test(except = ["swift", "rust"]) public static function plainAndBoundaryNeighboursWalkTheNonSurrogateArms():Void {
        QuotePairAnalyzerSurrogateAdjacencyTestSupport.rec("plainAndBoundaryNeighboursWalkTheNonSurrogateArms");
        switch (QuotePairAnalyzer.isNonCjkInWordApostrophe("a\u2019b", 1)) {
            case Ok(v): Test.ok(v);
            case Err(e): Test.fail(Std.string(e));
        }
        switch (QuotePairAnalyzer.isNonCjkInWordApostrophe("\u2019a", 0)) {
            case Ok(v): Test.ok(!(v));
            case Err(e): Test.fail(Std.string(e));
        }
        switch (QuotePairAnalyzer.isNonCjkInWordApostrophe("a\u2019", 1)) {
            case Ok(v): Test.ok(!(v));
            case Err(e): Test.fail(Std.string(e));
        }
        Test.expectErr(QuotePairAnalyzer.isNonCjkInWordApostrophe(TestHelpers.surrogateText([0x61, 0x2019, 0xDC00]), 1));
        Test.expectErr(QuotePairAnalyzer.isNonCjkInWordApostrophe(TestHelpers.surrogateText([0x61, 0x2019, 0xD83D]), 1));
        Test.expectErr(QuotePairAnalyzer.isNonCjkInWordApostrophe(TestHelpers.surrogateText([0x61, 0x2019, 0xD83D, 0xE000]), 1));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("QuotePairAnalyzerSurrogateAdjacencyTest");
    }

}
