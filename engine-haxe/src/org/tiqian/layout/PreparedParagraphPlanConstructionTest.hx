package org.tiqian.layout;

import org.tiqian.core.*;
import org.tiqian.layout.PreparedParagraph.PreparedParagraphFns;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

import org.tiqian.core.TiqianError;
import std.Result;
class PreparedParagraphPlanConstructionTest {
    @:test public static function openTypeFeaturesAndRenderFontFamilyAttachPerCluster():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PreparedParagraphPlanConstructionTest");
        t.section("openTypeFeaturesAndRenderFontFamilyAttachPerCluster");
        final json = PreparedParagraphFns.toPreparedParagraphJson(ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.openTypeFeaturesAndRenderFontFamilyAttachPerCluster()),
            true);
        Test.ok(json.indexOf("\"openTypeFeatures\":[\"kern\",\"liga\"]") >= 0, json);
        Test.ok(json.indexOf("\"renderFontFamily\":\"Noto Serif CJK\"") >= 0, json);
        Test.ok(!(json.indexOf("shapingBoundary") >= 0), json);
    
        return Ok(true);
    }

    @:test public static function multiUnitClusterMarksShapingBoundary():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PreparedParagraphPlanConstructionTest");
        t.section("multiUnitClusterMarksShapingBoundary");
        final json = PreparedParagraphFns.toPreparedParagraphJson(ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.multiUnitClusterMarksShapingBoundary()));
        Test.ok(json.indexOf("\"shapingBoundary\":true") >= 0, json);
    
        return Ok(true);
    }

    @:test public static function inlineObjectCellEmitsAdvanceOverride():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PreparedParagraphPlanConstructionTest");
        t.section("inlineObjectCellEmitsAdvanceOverride");
        final r = ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.inlineObjectCellEmitsAdvanceOverride());
        final json = PreparedParagraphFns.toPreparedParagraphJson(r, true);
        Test.ok(json.indexOf("\"inlineObject\":24") >= 0, json);
        Test.ok(json.indexOf("\"advance\":10") >= 0, json);
        final emptyClusters = [];
        for (i in 0...r.clusters.length) {
            final c = r.clusters[i];
            emptyClusters.push(new Cluster(c.range, c.text, c.fontKey, c.advance, c.range.start == 1 ? "" : c.displayText));
        }
        final emptyDisplay = new LayoutResult(r.input, r.size, emptyClusters, r.glyphRuns, r.lines, r.debug, r.presentation);
        final plain = PreparedParagraphFns.toPreparedParagraphJson(emptyDisplay, false);
        Test.ok(!(plain.indexOf("\"inlineObject\"") >= 0), plain);
        Test.ok(!(plain.indexOf("\"rangeStart\":1") >= 0), plain);
        final evidence = PreparedParagraphFns.toPreparedParagraphJson(emptyDisplay, true);
        Test.ok(evidence.indexOf("\"inlineObject\":24") >= 0, evidence);
    
        return Ok(true);
    }

    @:test public static function styleDeltaListsOnlyPaintFields():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("PreparedParagraphPlanConstructionTest");
        t.section("styleDeltaListsOnlyPaintFields");
        final json = PreparedParagraphFns.toPreparedParagraphJson(ResultTools.propagate(PreparedParagraphPlanConstructionTestSupport.styleDeltaListsOnlyPaintFields()), true);
        Test.ok(json.indexOf("\"style\":{\"fontSize\":20,\"fontWeight\":700,\"italic\":true}") >= 0, json);
        Test.ok(json.indexOf("\"style\":{}") >= 0, json);
        Test.equals(2, json.split("\"style\":").length - 1);
    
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
