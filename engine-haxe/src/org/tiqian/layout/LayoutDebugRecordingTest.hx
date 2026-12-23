package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.test.trace.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;

import org.tiqian.core.InlineObjectBoundaryAdjustment;
import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
import std.Test;
/**
 * `ExplainableStubParagraphLayoutEngine.recordsDebugInfo`: an engine that does not record debug
 * information returns `LayoutDebugInfo.Default` and otherwise the same result, including the
 * presentation records; an engine that records it shares the presentation lists with the debug
 * record.
 */
class LayoutDebugRecordingTest {
    @:test public static function disabledDebugRecordingKeepsEveryOtherField():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutDebugRecordingTest").section("disabledDebugRecordingKeepsEveryOtherField");
        final recorded = ResultTools.propagate(LayoutDebugRecordingTestSupport.layout(true));
        final skipped = ResultTools.propagate(LayoutDebugRecordingTestSupport.layout(false));
        Test.equals(LayoutDebugInfo.Default.toString(), skipped.debug.toString());
        Test.equals(LayoutDebugRecordingTestSupport.withoutDebug(recorded).toString(), LayoutDebugRecordingTestSupport.withoutDebug(skipped).toString());
        Test.ok(recorded.presentation.fontDecisions.length > 0);
        Test.ok(recorded.debug.lineDecisions.length > 0);
    
        return Ok(true);
    }

    @:test public static function recordedDebugRepeatsThePresentationLists():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutDebugRecordingTest").section("recordedDebugRepeatsThePresentationLists");
        final result = ResultTools.propagate(LayoutDebugRecordingTestSupport.layout(true));
        final p = result.presentation;
        final d = result.debug;
        Test.equals(LayoutDebugRecordingTestSupport.joinFontDecisions(p.fontDecisions), LayoutDebugRecordingTestSupport.joinFontDecisions(d.fontDecisions));
        Test.equals(LayoutDebugRecordingTestSupport.joinMetricDecisions(p.metricDecisions), LayoutDebugRecordingTestSupport.joinMetricDecisions(d.metricDecisions));
        Test.equals(LayoutDebugRecordingTestSupport.joinPunctuationDecisions(p.punctuationDecisions), LayoutDebugRecordingTestSupport.joinPunctuationDecisions(d.punctuationDecisions));
        Test.equals(LayoutDebugRecordingTestSupport.joinGeometryDecisions(p.geometryDecisions), LayoutDebugRecordingTestSupport.joinGeometryDecisions(d.geometryDecisions));
        Test.equals(LayoutDebugRecordingTestSupport.joinShapingDecisions(p.shapingDecisions), LayoutDebugRecordingTestSupport.joinShapingDecisions(d.shapingDecisions));
        Test.equals(LayoutDebugRecordingTestSupport.lineSpacingText(p.lineSpacingDecision), LayoutDebugRecordingTestSupport.lineSpacingText(d.lineSpacingDecision));
    
        return Ok(true);
    }

    @:test public static function sharedCacheRebuildsKinsokuDebugDecisionsAfterNoDebugLayout():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutDebugRecordingTest").section("sharedCacheRebuildsKinsokuDebugDecisionsAfterNoDebugLayout");
        final sharedCache = new WidthIndependentAnnotationCache.LruWidthIndependentAnnotationCache();
        final text = "\u524Dx \uFF0C\u540E\u6587";
        final input = new LayoutInput(new TiqianTextContent(text), new TextStyle(16), null, ResultTools.propagate(LayoutConstraints.create(120.0)), null, null, null, null, [
            new InlineObjectSpan(ResultTools.propagate(TextRange.create(1, 2)), 24, 16, 4, ResultTools.propagate(InlineObjectBoundaryAdjustment.create(true)), ResultTools.propagate(InlineObjectBoundaryAdjustment.create(true)))
        ]);
        final noDebugEngine = new ExplainableStubParagraphLayoutEngine(null, null, null, null, null, null, null, null, null, null, null, null,
            sharedCache, null, false);
        final skipped = ResultTools.propagate(noDebugEngine.layout(input));
        Test.equals(LayoutDebugInfo.Default.toString(), skipped.debug.toString());

        final debugEngine = new ExplainableStubParagraphLayoutEngine(null, null, null, null, null, null, null, null, null, null, null, null,
            sharedCache, null, true);
        final afterNoDebug = ResultTools.propagate(debugEngine.layout(input));

        final freshDebugEngine = new ExplainableStubParagraphLayoutEngine(null, null, null, null, null, null, null, null, null, null, null, null,
            null, null, true);
        final freshDebug = ResultTools.propagate(freshDebugEngine.layout(input));

        Test.ok(freshDebug.debug.inlineObjectPunctuationAttachmentDecisions.length > 0);
        Test.equals(freshDebug.debug.toString(), afterNoDebug.debug.toString());
        Test.equals(freshDebug.toString(), afterNoDebug.toString());
    
        return Ok(true);
    }
}
