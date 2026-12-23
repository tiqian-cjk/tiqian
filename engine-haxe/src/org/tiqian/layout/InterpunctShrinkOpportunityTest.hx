package org.tiqian.layout;
import org.tiqian.core.Ic;
import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.LayoutInput;
import org.tiqian.core.ParagraphStyle;
import org.tiqian.core.TiqianTextContent;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

import org.tiqian.core.TiqianError;
import std.Result;
class InterpunctShrinkOpportunityTest {
    @:test public static function interpunctInkEvidenceFreesPairedGlueForTierThreeShrink():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("InterpunctShrinkOpportunityTest");
        t.section("interpunctInkEvidenceFreesPairedGlueForTierThreeShrink");
        final text = "正文·间隔号·后文…结尾";
        final result = ResultTools.propagate(new ExplainableStubParagraphLayoutEngine(null, null, null, null, null, null, null, null, null, null,
            InterpunctShrinkOpportunityTestSupport.haltInkShaper()).layout(new LayoutInput(new TiqianTextContent(text), null,
                new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(320.0)))));
        final dots = [];
        for (i in 0...result.debug.punctuationDecisions.length)
            if (result.debug.punctuationDecisions[i].char == "·")
                dots.push(result.debug.punctuationDecisions[i]);
        Test.equals(2, dots.length);
        for (dot in dots) {
            Test.ok(dot.leadingGlueNatural > 0.0, "leading glue: " + dot.leadingGlueNatural);
            Test.ok(dot.trailingGlueNatural > 0.0, "trailing glue: " + dot.trailingGlueNatural);
            Test.equals("Center", dot.anchor);
            Test.equals("FontHaltFittedBodyCompression", dot.geometrySource);
        }
        final ellipsis = result.debug.punctuationDecisions[result.debug.punctuationDecisions.length - 1];
        Test.equals(0.0, ellipsis.leadingGlueNatural);
        Test.ok(ellipsis.trailingGlueNatural > 0.0, "trailing glue: " + ellipsis.trailingGlueNatural);
        Test.ok(result.lines.length > 0);
    
        return Ok(true);
    }

    @:test public static function preservedInterpunctCodepointKeepsInterpunctClassForTierThreeShrink():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("InterpunctShrinkOpportunityTest");
        t.section("preservedInterpunctCodepointKeepsInterpunctClassForTierThreeShrink");
        final text = "正文・间隔・后文";
        final result = ResultTools.propagate(new ExplainableStubParagraphLayoutEngine(null, null, InterpunctShrinkOpportunityTestSupport.preserveResolver(), null, null, null, null,
            null, null, null,
            InterpunctShrinkOpportunityTestSupport.haltInkShaper()).layout(new LayoutInput(new TiqianTextContent(text), null,
                new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(320.0)))));
        final interpuncts = [];
        for (i in 0...result.debug.punctuationDecisions.length)
            if (result.debug.punctuationDecisions[i].punctuationClass == "Interpunct")
                interpuncts.push(result.debug.punctuationDecisions[i]);
        final chars = [];
        for (dot in interpuncts)
            chars.push(dot.char);
        Test.equals(["・", "・"], chars);
        for (dot in interpuncts) {
            Test.ok(dot.leadingGlueNatural > 0.0, "leading glue: " + dot.leadingGlueNatural);
            Test.ok(dot.trailingGlueNatural > 0.0, "trailing glue: " + dot.trailingGlueNatural);
            Test.equals("Center", dot.anchor);
        }
        Test.ok(result.lines.length > 0);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("InterpunctShrinkOpportunityTest");
    }
}
