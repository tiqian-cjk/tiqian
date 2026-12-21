package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TestTraceRender;
import org.tiqian.test.trace.TracedAssertions;

import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
class VerbatimRangeAutoSpaceTest {
    @:test public static function internalBoundariesAreSuppressedAndOuterEdgesKeepTheGap():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("VerbatimRangeAutoSpaceTest");
        t.section("internalBoundariesAreSuppressedAndOuterEdgesKeepTheGap");
        final text = "跑print你好print跑";
        final control = ResultTools.propagate(VerbatimRangeAutoSpaceTestSupport.layout(text, []));
        TracedAssertions.assertEqualsInt(4, VerbatimRangeAutoSpaceTestSupport.count(control, "TextAutoSpaceInsert:east-asian-spacing-W-N"),
            Std.string(control) + ".debug.autoSpaceDecisions");
        final result = ResultTools.propagate(VerbatimRangeAutoSpaceTestSupport.layout(text, [ResultTools.propagate(TextRange.create(1, 13))]));
        final decisions = result.debug.autoSpaceDecisions;
        // The reference interpolates the List into the message, so the operand
        // is the list printed with ", " between elements. Std.string of a
        // collection joins with "," on the Haxe/JS target, so the text is
        // built from the elements instead.
        final decisionParts:Array<String> = [];
        var di = 0;
        while (di < decisions.length) {
            decisionParts.push(Std.string(decisions[di]));
            di++;
        }
        final decisionsText = TestTraceRender.legacyListText(decisionParts);
        TracedAssertions.assertEqualsInt(2, VerbatimRangeAutoSpaceTestSupport.count(result, "TextAutoSpaceInsert:east-asian-spacing-W-N"),
            decisionsText);
        TracedAssertions.assertEqualsInt(2, VerbatimRangeAutoSpaceTestSupport.count(result, "VerbatimRangeAutoSpace:east-asian-spacing-W-N-suppressed"),
            decisionsText);
    
        return Ok(true);
    }

    @:test public static function typedSpaceInsideAVerbatimRangeIsNotNormalised():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("VerbatimRangeAutoSpaceTest");
        t.section("typedSpaceInsideAVerbatimRangeIsNotNormalised");
        final text = "跑a 你b跑";
        final control = ResultTools.propagate(VerbatimRangeAutoSpaceTestSupport.layout(text, []));
        TracedAssertions.assertEqualsInt(1, VerbatimRangeAutoSpaceTestSupport.count(control, "TextAutoSpaceReplace:east-asian-spacing-W-space-N"),
            Std.string(control) + ".debug.autoSpaceDecisions");
        final result = ResultTools.propagate(VerbatimRangeAutoSpaceTestSupport.layout(text, [ResultTools.propagate(TextRange.create(1, 5))]));
        TracedAssertions.assertEqualsInt(0, VerbatimRangeAutoSpaceTestSupport.count(result, "TextAutoSpaceReplace:east-asian-spacing-W-space-N"),
            Std.string(result) + ".debug.autoSpaceDecisions");
    
        return Ok(true);
    }

    @:test public static function oneEngineSuppressesAfterAPlainLayoutOfTheSameText():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("VerbatimRangeAutoSpaceTest");
        t.section("oneEngineSuppressesAfterAPlainLayoutOfTheSameText");
        final text = "跑print你好print跑";
        final engine = VerbatimRangeAutoSpaceTestSupport.newEngine();
        final plain = ResultTools.propagate(VerbatimRangeAutoSpaceTestSupport.layoutWith(engine, text, []));
        TracedAssertions.assertEqualsInt(4, VerbatimRangeAutoSpaceTestSupport.count(plain, "TextAutoSpaceInsert:east-asian-spacing-W-N"),
            Std.string(plain) + ".debug.autoSpaceDecisions");
        final result = ResultTools.propagate(VerbatimRangeAutoSpaceTestSupport.layoutWith(engine, text, [ResultTools.propagate(TextRange.create(1, 13))]));
        TracedAssertions.assertEqualsInt(2, VerbatimRangeAutoSpaceTestSupport.count(result, "TextAutoSpaceInsert:east-asian-spacing-W-N"),
            Std.string(result) + ".debug.autoSpaceDecisions");
        TracedAssertions.assertEqualsInt(2, VerbatimRangeAutoSpaceTestSupport.count(result, "VerbatimRangeAutoSpace:east-asian-spacing-W-N-suppressed"),
            Std.string(result) + ".debug.autoSpaceDecisions");
    
        return Ok(true);
    }

    @:test public static function oneEngineInsertsAfterASuppressedLayoutOfTheSameText():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("VerbatimRangeAutoSpaceTest");
        t.section("oneEngineInsertsAfterASuppressedLayoutOfTheSameText");
        final text = "跑print你好print跑";
        final engine = VerbatimRangeAutoSpaceTestSupport.newEngine();
        ResultTools.propagate(VerbatimRangeAutoSpaceTestSupport.layoutWith(engine, text, [ResultTools.propagate(TextRange.create(1, 13))]));
        final result = ResultTools.propagate(VerbatimRangeAutoSpaceTestSupport.layoutWith(engine, text, []));
        TracedAssertions.assertEqualsInt(4, VerbatimRangeAutoSpaceTestSupport.count(result, "TextAutoSpaceInsert:east-asian-spacing-W-N"),
            Std.string(result) + ".debug.autoSpaceDecisions");
        TracedAssertions.assertEqualsInt(0, VerbatimRangeAutoSpaceTestSupport.count(result, "VerbatimRangeAutoSpace:east-asian-spacing-W-N-suppressed"),
            Std.string(result) + ".debug.autoSpaceDecisions");
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("VerbatimRangeAutoSpaceTest");
    }
}
