package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
class R3GeometryTailCoverageTest {
    @:test public static function attachedReferenceAtSourceEndLaysOutWithoutVirtualBoundary():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("R3GeometryTailCoverageTest");
        t.section("attachedReferenceAtSourceEndLaysOutWithoutVirtualBoundary");
        final text = "正文：“内容·[1]";
        final a = 7;
        final r = ResultTools.propagate(R3GeometryTailCoverageTestSupport.layout(text, 320, null, [
            new TextSpan(ResultTools.propagate(TextRange.create(a, a + 3)), new TextStyle(null, null, null, null, null, null, InlineAttachment.Previous))
        ]));
        var no = true;
        for (i in 0...r.debug.spacingDecisions.length)
            if (StringTools.startsWith(r.debug.spacingDecisions[i].reason, "AttachedInlineVirtual"))
                no = false;
        TracedAssertions.assertTrue(no);
        var collapse = false;
        for (i in 0...r.debug.spacingDecisions.length)
            if (r.debug.spacingDecisions[i].leftChar == "："
                && r.debug.spacingDecisions[i].rightChar == "“"
                && r.debug.spacingDecisions[i].reduction > 0)
                collapse = true;
        TracedAssertions.assertTrue(collapse);
    
        return Ok(true);
    }

    @:test public static function centeredInkPunctuationKeepsPairedGlue():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("R3GeometryTailCoverageTest");
        t.section("centeredInkPunctuationKeepsPairedGlue");
        final wide = ResultTools.propagate(R3GeometryTailCoverageTestSupport.layout("中·文", 320, null, null, null, R3GeometryTailCoverageTestSupport.centeredInkShaper()));
        TracedAssertions.assertEqualsInt(1, wide.lines.length);
        final tight = ResultTools.propagate(R3GeometryTailCoverageTestSupport.layout("文·本，内容。", 60, null, null, null, R3GeometryTailCoverageTestSupport.centeredInkShaper()));
        TracedAssertions.assertTrue(tight.lines.length > 1);
    
        return Ok(true);
    }

    @:test public static function emptyTextProducesNoVisibleLines():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("R3GeometryTailCoverageTest");
        t.section("emptyTextProducesNoVisibleLines");
        final r = ResultTools.propagate(R3GeometryTailCoverageTestSupport.layout("", 100));
        TracedAssertions.assertTrue(r.lines.length == 0);
    
        return Ok(true);
    }

    @:test public static function maxLinesCapsVisibleLinesToOne():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("R3GeometryTailCoverageTest");
        t.section("maxLinesCapsVisibleLinesToOne");
        final text = "中文排版引擎测试文本，用于验证多行截断行为是否正确工作并继续延伸。";
        final u = ResultTools.propagate(R3GeometryTailCoverageTestSupport.layout(text, 64));
        TracedAssertions.assertTrue(u.lines.length > 1, "fixture must wrap without the cap");
        final c = ResultTools.propagate(R3GeometryTailCoverageTestSupport.layout(text, 64, 1));
        TracedAssertions.assertEqualsInt(1, c.lines.length);
    
        return Ok(true);
    }

    @:test public static function pureLatinParagraphStillProducesLines():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("R3GeometryTailCoverageTest");
        t.section("pureLatinParagraphStillProducesLines");
        final r = ResultTools.propagate(R3GeometryTailCoverageTestSupport.layout("hello justified world", 96));
        TracedAssertions.assertTrue(r.lines.length > 0);
        TracedAssertions.assertTrue(r.lines[0].naturalWidth > 0);
    
        return Ok(true);
    }

    @:test public static function rubyBaseRangeCrossingClusterBoundariesIsSkipped():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("R3GeometryTailCoverageTest");
        t.section("rubyBaseRangeCrossingClusterBoundariesIsSkipped");
        final r = ResultTools.propagate(R3GeometryTailCoverageTestSupport.layout("中文测试", 320, null, null, [
            new RubySpan(ResultTools.propagate(TextRange.create(0, 2)), "zhōng", [], RubyKind.Pinyin),
            new RubySpan(ResultTools.propagate(TextRange.create(1, 3)), "wén", [], RubyKind.Pinyin)
        ]));
        TracedAssertions.assertEqualsInt(2, r.debug.rubyDecisions.length);
    
        return Ok(true);
    }

    @:test public static function spaceRunsResolveBothWideNarrowOrders():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("R3GeometryTailCoverageTest");
        t.section("spaceRunsResolveBothWideNarrowOrders");
        final a = ResultTools.propagate(R3GeometryTailCoverageTestSupport.layout("中文 abc", 320));
        TracedAssertions.assertEqualsInt(1, a.lines.length);
        TracedAssertions.assertTrue(a.lines[0].naturalWidth > 0);
        final b = ResultTools.propagate(R3GeometryTailCoverageTestSupport.layout("abc 中文", 320));
        TracedAssertions.assertEqualsInt(1, b.lines.length);
        TracedAssertions.assertTrue(b.lines[0].naturalWidth > 0);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("R3GeometryTailCoverageTest");
    }
}
