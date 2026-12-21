package org.tiqian.layout;

import org.tiqian.core.*;
import org.tiqian.layout.PreparedParagraph.PreparedParagraphFns;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

import org.tiqian.core.TiqianError;
import std.Result;
class PreparedParagraphPlanConstructionTest {
    @:test public static function openTypeFeaturesAndRenderFontFamilyAttachPerCluster():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PreparedParagraphPlanConstructionTest");
        t.section("openTypeFeaturesAndRenderFontFamilyAttachPerCluster");
        final json = PreparedParagraphFns.toPreparedParagraphJson(ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.openTypeFeaturesAndRenderFontFamilyAttachPerCluster()),
            true);
        TracedAssertions.assertTrue(json.indexOf("\"openTypeFeatures\":[\"kern\",\"liga\"]") >= 0, json);
        TracedAssertions.assertTrue(json.indexOf("\"renderFontFamily\":\"Noto Serif CJK\"") >= 0, json);
        TracedAssertions.assertFalse(json.indexOf("shapingBoundary") >= 0, json);
    
        return Ok(true);
    }

    @:test public static function multiUnitClusterMarksShapingBoundary():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PreparedParagraphPlanConstructionTest");
        t.section("multiUnitClusterMarksShapingBoundary");
        final json = PreparedParagraphFns.toPreparedParagraphJson(ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.multiUnitClusterMarksShapingBoundary()));
        TracedAssertions.assertTrue(json.indexOf("\"shapingBoundary\":true") >= 0, json);
    
        return Ok(true);
    }

    @:test public static function inlineObjectCellEmitsAdvanceOverride():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PreparedParagraphPlanConstructionTest");
        t.section("inlineObjectCellEmitsAdvanceOverride");
        final r = ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.inlineObjectCellEmitsAdvanceOverride());
        final json = PreparedParagraphFns.toPreparedParagraphJson(r, true);
        TracedAssertions.assertTrue(json.indexOf("\"inlineObject\":24") >= 0, json);
        TracedAssertions.assertTrue(json.indexOf("\"advance\":10") >= 0, json);
        final emptyClusters = [];
        for (i in 0...r.clusters.length) {
            final c = r.clusters[i];
            emptyClusters.push(new Cluster(c.range, c.text, c.fontKey, c.advance, c.range.start == 1 ? "" : c.displayText));
        }
        final emptyDisplay = new LayoutResult(r.input, r.size, emptyClusters, r.glyphRuns, r.lines, r.debug, r.presentation);
        final plain = PreparedParagraphFns.toPreparedParagraphJson(emptyDisplay, false);
        TracedAssertions.assertFalse(plain.indexOf("\"inlineObject\"") >= 0, plain);
        TracedAssertions.assertFalse(plain.indexOf("\"rangeStart\":1") >= 0, plain);
        final evidence = PreparedParagraphFns.toPreparedParagraphJson(emptyDisplay, true);
        TracedAssertions.assertTrue(evidence.indexOf("\"inlineObject\":24") >= 0, evidence);
    
        return Ok(true);
    }

    @:test public static function styleDeltaListsOnlyPaintFields():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PreparedParagraphPlanConstructionTest");
        t.section("styleDeltaListsOnlyPaintFields");
        final json = PreparedParagraphFns.toPreparedParagraphJson(ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.styleDeltaListsOnlyPaintFields()), true);
        TracedAssertions.assertTrue(json.indexOf("\"style\":{\"fontSize\":20,\"fontWeight\":700,\"italic\":true}") >= 0, json);
        TracedAssertions.assertTrue(json.indexOf("\"style\":{}") >= 0, json);
        TracedAssertions.assertEquals(2, json.split("\"style\":").length - 1);
    
        return Ok(true);
    }

    @:test public static function dashClusterEmitsShapingEvidenceBlock():Result<Bool, TiqianError> {
        PreparedParagraphPlanConstructionTestSupport.runEvidence("dashClusterEmitsShapingEvidenceBlock",
            ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.dashClusterEmitsShapingEvidenceBlock()));
    
        return Ok(true);
    }

    @:test public static function punctuationInkFloorAndLatinRoleMarkCells():Result<Bool, TiqianError> {
        return Ok(ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.runPunctuation()));
    
        return Ok(true);
    }

    @:test public static function zeroWidthBreakClusterSurvivesEmptyDisplayText():Result<Bool, TiqianError> {
        return Ok(ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.runZeroWidth()));
    
        return Ok(true);
    }

    @:test public static function paragraphEvidenceEmitsEverySection():Result<Bool, TiqianError> {
        return Ok(ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.runParagraphEvidence()));
    
        return Ok(true);
    }

    @:test public static function negativeZeroAndExponentWidthsNormalize():Result<Bool, TiqianError> {
        return Ok(ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.runNegativeZero()));
    
        return Ok(true);
    }

    @:test public static function jsonStringEscapesQuotesBackslashesAndControlCharacters():Result<Bool, TiqianError> {
        return Ok(ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.runEscapes()));
    
        return Ok(true);
    }

    @:test public static function planWithDiagnosticsListsCapabilityIssuesAndAdvanceSuspects():Result<Bool, TiqianError> {
        return Ok(ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.runDiagnostics()));
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("PreparedParagraphPlanConstructionTest");
    }
}
