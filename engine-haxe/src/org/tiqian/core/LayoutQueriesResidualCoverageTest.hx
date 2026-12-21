package org.tiqian.core;
import org.tiqian.core.TiqianError;
import std.ReadOnlyArray;

import org.tiqian.core.RichTextRole.Background;
import org.tiqian.core.RichTextRole.Underline;
import org.tiqian.core.RichTextRole.LineThrough;
import org.tiqian.core.RichTextRole.Link;
import org.tiqian.core.RichTextRole.TechnicalInline;
import org.tiqian.core.RichTextRole.InlineCode;
import org.tiqian.core.RichTextLinePattern.Solid;
import org.tiqian.core.RichTextBackgroundDrawStyle.Fill;
import org.tiqian.test.TestHelpers;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;
import org.tiqian.test.trace.TestTraceRender;
import std.StringBuf;

import std.Result;
class LayoutQueriesResidualCoverageTest {
    @:test
    public static function cornerRadiiPredicatesCoverEveryComparison():Void {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("cornerRadiiPredicatesCoverEveryComparison");
        TracedAssertions.assertTrue(new RichTextCornerRadii(0.0, 0.0, 0.0, 0.0).isSquare);
        TracedAssertions.assertTrue(!new RichTextCornerRadii(1.0, 0.0, 0.0, 0.0).isSquare);
        TracedAssertions.assertTrue(!new RichTextCornerRadii(0.0, 1.0, 0.0, 0.0).isSquare);
        TracedAssertions.assertTrue(!new RichTextCornerRadii(0.0, 0.0, 1.0, 0.0).isSquare);
        TracedAssertions.assertTrue(!new RichTextCornerRadii(0.0, 0.0, 0.0, 1.0).isSquare);
        TracedAssertions.assertTrue(new RichTextCornerRadii(2.0, 2.0, 2.0, 2.0).isUniform);
        TracedAssertions.assertTrue(!new RichTextCornerRadii(1.0, 2.0, 2.0, 2.0).isUniform);
        TracedAssertions.assertTrue(!new RichTextCornerRadii(2.0, 1.0, 2.0, 2.0).isUniform);
        TracedAssertions.assertTrue(!new RichTextCornerRadii(2.0, 2.0, 1.0, 2.0).isUniform);
        TracedAssertions.assertTrue(!new RichTextCornerRadii(2.0, 2.0, 2.0, 1.0).isUniform);
    }

    @:test
    public static function resolvedCornerRadiiRejectsInvalidInsetsAndResolvesContinuations():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("resolvedCornerRadiiRejectsInvalidInsetsAndResolvesContinuations");
        final continuing:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(1, 2)), Background.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 6.0, 2.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
            0, ResultTools.propagate(TextRange.create(0, 3)), 0.0, 0.0, 30.0, 10.0, 15.0);
        TracedAssertions.assertFailsWith(null, () -> LayoutQueries.resolvedBackgroundCornerRadii(continuing, -1.0));
        TracedAssertions.assertFailsWith(null, () -> LayoutQueries.resolvedBackgroundCornerRadii(continuing, LayoutQueriesResidualCoverageTestHelpers.nan()));
        final resolved:RichTextCornerRadii = ResultTools.propagate(LayoutQueries.resolvedBackgroundCornerRadii(continuing, 0.0));
        TracedAssertions.assertEqualsFloat(2.0, resolved.topLeft);
        TracedAssertions.assertEqualsFloat(2.0, resolved.topRight);
        TracedAssertions.assertEqualsFloat(2.0, resolved.bottomRight);
        TracedAssertions.assertEqualsFloat(2.0, resolved.bottomLeft);
    
        return Ok(true);
    }

    @:test
    public static function copyProjectionAppendsFullySelectedAnnotationsOnly():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("copyProjectionAppendsFullySelectedAnnotationsOnly");
        final presentation:LayoutPresentationDecisions = new LayoutPresentationDecisions([], [], [], [
            new RubyDecisionInfo(ResultTools.propagate(TextRange.create(0, 2)), "zhù", 0, 10.0, 12.0, 6.0, 0.0, 0.0, 0.0, 12.0, [], 400, "zh-Hans", [])
        ],
            [new BopomofoDecisionInfo(ResultTools.propagate(TextRange.create(2, 4)), "ㄋㄧˇ", 0, [], [], 400, "zh-Hans")]);
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abcd", [], [], [], [], [], presentation,
            LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsString("", LayoutQueries.getTextForCopy(content, ResultTools.propagate(TextRange.create(1, 1))));
        TracedAssertions.assertEqualsString("ab（zhù）c", LayoutQueries.getTextForCopy(content, ResultTools.propagate(TextRange.create(0, 3))));
        TracedAssertions.assertEqualsString("ab（zhù）cd（ㄋㄧˇ）", LayoutQueries.getTextForCopy(content, ResultTools.propagate(TextRange.create(0, 4))));
        TracedAssertions.assertEqualsString("d", LayoutQueries.getTextForCopy(content, ResultTools.propagate(TextRange.create(3, 4))));
    
        return Ok(true);
    }

    @:test
    public static function positionedClustersByLineRejectsForeignLines():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("positionedClustersByLineRejectsForeignLines");
        final owned:LineBox = LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 10.0);
        final foreign:LineBox = LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 99.0, 119.0, 114.0, 0.0, 10.0);
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), "ab", 20.0)
        ], [owned], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsInt(1, ResultTools.propagate(LayoutQueries.positionedClustersForLine(content, owned)).length);
        final error:Null<TiqianError> = TracedAssertions.assertFailsWith(null, function() {
            return LayoutQueries.positionedClustersForLine(content, foreign);
        });
        var errorMsg = "";
        if (error != null)
            errorMsg = TiqianErrors.message(error);
        TracedAssertions.assertTrue(errorMsg.indexOf("must belong") >= 0, errorMsg);
    
        return Ok(true);
    }

    @:test
    public static function glyphInkBoundsSkipsUnmatchedGlyphsAndReturnsNullWithoutInk():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("glyphInkBoundsSkipsUnmatchedGlyphsAndReturnsNullWithoutInk");
        final clusters:Array<Cluster> = [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ];
        final runs:Array<GlyphRun> = [
            new GlyphRun(ResultTools.propagate(TextRange.create(0, 2)), "test", [
                ResultTools.propagate(Glyph.create(1, ResultTools.propagate(TextRange.create(0, 1)), 10.0, 0.0, 0.0, null, new Rect(0.0, 2.0, 8.0, 12.0), null, null)),
                ResultTools.propagate(Glyph.create(2, ResultTools.propagate(TextRange.create(0, 1)), 10.0, 0.0, 0.0, null, null, null, null)),
                ResultTools.propagate(Glyph.create(3, ResultTools.propagate(TextRange.create(5, 6)), 10.0, 0.0, 0.0, null, new Rect(0.0, 0.0, 1.0, 1.0), null, null))
            ], 20.0, [])
        ];
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", clusters, [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], runs, [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(new Rect(0.0, 17.0, 8.0, 27.0).toString(), LayoutQueries.glyphInkBounds(content).toString());
        final noInk:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", clusters, [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final noInkBounds = LayoutQueries.glyphInkBounds(noInk);
        TracedAssertions.assertNullRendered(noInkBounds == null, noInkBounds == null ? "-" : noInkBounds.toString());
    
        return Ok(true);
    }

    @:test
    public static function emptyLineResultsShortCircuitEveryQuery():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("emptyLineResultsShortCircuitEveryQuery");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [], [], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsInt(-1, LayoutQueries.getLineForOffset(content, 0));
        TracedAssertions.assertEqualsRendered(new Rect(0.0, 0.0, 0.0, 0.0).toString(), ResultTools.propagate(LayoutQueries.getBoundingBox(content, 0)).toString());
        TracedAssertions.assertEqualsRendered(new Rect(0.0, 0.0, 0.0, 0.0).toString(), ResultTools.propagate(LayoutQueries.getCursorRect(content, 0)).toString());
        TracedAssertions.assertEqualsInt(0, LayoutQueries.getOffsetForPosition(content, 5.0, 5.0));
        TracedAssertions.assertEqualsInt(0, LayoutQueries.getSelectionOffsetForPosition(content, 5.0, 5.0));
        TracedAssertions.assertEqualsRendered("[]",
            LayoutQueriesResidualCoverageTestHelpers.renderRects(LayoutQueries.getBoundingBoxes(content, ResultTools.propagate(TextRange.create(0, 2)))));
        final noWordBoundary = LayoutQueries.getSelectionWordBoundaryForPosition(content, 5.0, 5.0);
        TracedAssertions.assertNullRendered(noWordBoundary == null, noWordBoundary == null ? "-" : noWordBoundary.toString());
        TracedAssertions.assertEqualsRendered("[]", LayoutQueriesResidualCoverageTestHelpers.renderSegments(LayoutQueries.positionedRichTextSegments(content, [
            new RichTextSpan(ResultTools.propagate(TextRange.create(0, 1)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)))
        ])));
        TracedAssertions.assertEqualsRendered("[]",
            LayoutQueriesResidualCoverageTestHelpers.renderSegments(LayoutQueries.trimmedRichTextDecorationSegments(content, [])));
        TracedAssertions.assertEqualsRendered("[]",
            LayoutQueriesResidualCoverageTestHelpers.renderSegments(LayoutQueries.richTextBackgroundSegments(content, [])));
    
        return Ok(true);
    }

    @:test
    public static function boundingBoxFallsBackToTheCursorRectAtClusterGaps():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("boundingBoxFallsBackToTheCursorRectAtClusterGaps");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 1, 0.0, 20.0, 15.0, 0.0, 10.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(new Rect(10.0, 0.0, 11.0, 20.0).toString(), ResultTools.propagate(LayoutQueries.getBoundingBox(content, 1)).toString());
        TracedAssertions.assertEqualsRendered(new Rect(20.0, 0.0, 21.0, 20.0).toString(), ResultTools.propagate(LayoutQueries.getBoundingBox(content, 3)).toString());
        TracedAssertions.assertEqualsRendered("[]",
            LayoutQueriesResidualCoverageTestHelpers.renderRects(LayoutQueries.getBoundingBoxes(content, ResultTools.propagate(TextRange.create(3, 5)))));
    
        return Ok(true);
    }

    @:test
    public static function richTextSegmentsSplitOnLineBreaksAndClusterGaps():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("richTextSegmentsSplitOnLineBreaksAndClusterGaps");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abcd", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(3, 4)), "d", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0),
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(3, 4)), 2, 2, 20.0, 40.0, 35.0, 0.0, 10.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final span:RichTextSpan = new RichTextSpan(ResultTools.propagate(TextRange.create(0, 4)), Underline.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)));
        final split:Array<RichTextLineSegment> = LayoutQueries.positionedRichTextSegments(content, [span]);
        TracedAssertions.assertEqualsInt(3, split.length);
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 1)).toString(), split[0].range.toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(2, 3)).toString(), split[1].range.toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(3, 4)).toString(), split[2].range.toString());
        TracedAssertions.assertEqualsInt(0, split[0].lineIndex);
        TracedAssertions.assertEqualsInt(0, split[1].lineIndex);
        TracedAssertions.assertEqualsInt(1, split[2].lineIndex);
        TracedAssertions.assertTrue(LayoutQueries.positionedRichTextSegments(content, [
            new RichTextSpan(ResultTools.propagate(TextRange.create(5, 8)), Underline.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)))
        ]).length == 0);
    
        return Ok(true);
    }

    @:test
    public static function richTextSegmentsSkipZeroLengthClustersBetweenSlices():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("richTextSegmentsSkipZeroLengthClustersBetweenSlices");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 1)), "", 0.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 2, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final segments:Array<RichTextLineSegment> = LayoutQueries.positionedRichTextSegments(content, [
            new RichTextSpan(ResultTools.propagate(TextRange.create(0, 2)), Underline.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)))
        ]);
        TracedAssertions.assertEqualsInt(1, segments.length);
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 2)).toString(), segments[0].range.toString());
        TracedAssertions.assertEqualsFloat(0.0, segments[0].left);
        TracedAssertions.assertEqualsFloat(20.0, segments[0].right);
    
        return Ok(true);
    }

    @:test
    public static function trimmedDecorationSegmentsKeepOnlyDecorationRoles():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("trimmedDecorationSegmentsKeepOnlyDecorationRoles");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [], [], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final decoration:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 2)), Underline.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
            0, ResultTools.propagate(TextRange.create(0, 2)), 0.0, 0.0, 20.0, 20.0, 15.0);
        TracedAssertions.assertEqualsRendered(LayoutQueriesResidualCoverageTestHelpers.renderSegments([decoration]),
            LayoutQueriesResidualCoverageTestHelpers.renderSegments(LayoutQueries.trimmedRichTextDecorationSegments(content, [decoration])));
        TracedAssertions.assertTrue(LayoutQueries.trimmedRichTextDecorationSegments(content,
            [ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.plainSegment(ResultTools.propagate(TextRange.create(0, 2))))])
            .length == 0);
    
        return Ok(true);
    }

    @:test
    public static function backgroundSegmentsPassThroughUnmatchableSegments():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("backgroundSegmentsPassThroughUnmatchableSegments");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab",
            [LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0)], [
                LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 10.0)
            ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final far:RichTextLineSegment = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.plainSegment(ResultTools.propagate(TextRange.create(10, 12))));
        TracedAssertions.assertEqualsRendered(LayoutQueriesResidualCoverageTestHelpers.renderSegments([far]),
            LayoutQueriesResidualCoverageTestHelpers.renderSegments(LayoutQueries.richTextBackgroundSegments(content, [far])));
        final orphan:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Background.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
            5, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 20.0, 20.0, 15.0);
        TracedAssertions.assertEqualsRendered(LayoutQueriesResidualCoverageTestHelpers.renderSegments([orphan]),
            LayoutQueriesResidualCoverageTestHelpers.renderSegments(LayoutQueries.richTextBackgroundSegments(content, [orphan])));
        final underline:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Underline.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
            0, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 20.0, 20.0, 15.0);
        TracedAssertions.assertTrue(LayoutQueries.richTextBackgroundSegments(content, [underline]).length == 0);
    
        return Ok(true);
    }

    @:test
    public static function backgroundSegmentsTrimGlueApplyPaddingAndUseGlyphAdvances():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("backgroundSegmentsTrimGlueApplyPaddingAndUseGlyphAdvances");
        final clusters:Array<Cluster> = [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "，", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "字", 10.0)
        ];
        final glue:ClusterGeometryDecisionInfo = new ClusterGeometryDecisionInfo(ResultTools.propagate(TextRange.create(0, 1)), "，", "，", 10.0, 5.0, 4.0, 1.0, 4.0, 1.0, 0.0, 10.0,
            "test", "test", 0.0, 0.0, null);
        final runs:Array<GlyphRun> = [
            new GlyphRun(ResultTools.propagate(TextRange.create(1, 2)), "test", [ResultTools.propagate(Glyph.create(9, ResultTools.propagate(TextRange.create(1, 2)), 9.0, 1.0, 0.0, null, null, null, null))], 10.0, [])
        ];
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("，字", clusters, [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], runs, [], [],
            new LayoutPresentationDecisions([], [glue], [], [], []), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final full:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 2)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(0, 2)), 0.0, 0.0, 20.0, 20.0, 15.0)
        ]);
        TracedAssertions.assertEqualsFloat(3.0, full[0].left);
        TracedAssertions.assertEqualsFloat(20.0, full[0].right);
        TracedAssertions.assertEqualsFloat(15.0 - 10.0 * 0.88, full[0].top);
        TracedAssertions.assertEqualsFloat(15.0 + 10.0 * 0.12, full[0].bottom);
        final headPaint:RichTextPaint = ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(5.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0));
        final head:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 2)), Background.instance, headPaint, 0, ResultTools.propagate(TextRange.create(0, 3)), 0.0, 0.0, 20.0,
                20.0, 15.0)
        ]);
        TracedAssertions.assertEqualsFloat(3.0, head[0].left);
        TracedAssertions.assertEqualsFloat(20.0, head[0].right);
        final continuation:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(1, 2)), Background.instance, headPaint, 0, ResultTools.propagate(TextRange.create(0, 3)), 10.0, 0.0, 20.0,
                20.0, 15.0)
        ]);
        TracedAssertions.assertEqualsFloat(10.0, continuation[0].left);
        TracedAssertions.assertEqualsFloat(20.0, continuation[0].right);
    
        return Ok(true);
    }

    @:test
    public static function markedFacesUseMetricDecisionsWhenTheyCoverTheCluster():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("markedFacesUseMetricDecisionsWhenTheyCoverTheCluster");
        final decision:MetricDecisionInfo = LayoutQueriesResidualCoverageTestHelpers.metric(ResultTools.propagate(TextRange.create(0, 2)), "IdeographicEmBox", 7.0, 3.0, "ideographic");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            new LayoutPresentationDecisions([decision], [], [], [], []), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final box:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 2)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(0, 2)), 0.0, 0.0, 20.0, 20.0, 15.0)
        ]);
        TracedAssertions.assertEqualsFloat(8.0, box[0].top);
        TracedAssertions.assertEqualsFloat(18.0, box[0].bottom);
    
        return Ok(true);
    }

    @:test
    public static function uniformTextStyleFallsBackWhenEveryMetricFieldDiffers():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("uniformTextStyleFallsBackWhenEveryMetricFieldDiffers");
        final base:TextStyle = LayoutQueriesResidualCoverageTestHelpers.style(10.0);
        final variants:Array<TextStyle> = [
            new TextStyle(["other"], 10.0, "zh-Hans", 400, false, 0.0, InlineAttachment.None),
            new TextStyle([], 11.0, "zh-Hans", 400, false, 0.0, InlineAttachment.None),
            new TextStyle([], 10.0, "ja-JP", 400, false, 0.0, InlineAttachment.None),
            new TextStyle([], 10.0, "zh-Hans", 700, false, 0.0, InlineAttachment.None),
            new TextStyle([], 10.0, "zh-Hans", 400, true, 0.0, InlineAttachment.None),
            new TextStyle([], 10.0, "zh-Hans", 400, false, 2.0, InlineAttachment.None)
        ];
        final clusters:Array<Cluster> = [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ];
        final decision:MetricDecisionInfo = LayoutQueriesResidualCoverageTestHelpers.metric(ResultTools.propagate(TextRange.create(1, 2)), "LatinBox", 9.0, 1.0, "latin");
        final paint:RichTextPaint = ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.UniformTextStyle, Fill.instance)), 0.0));
        var index:Int = 0;
        while (index < variants.length) {
            final variant:TextStyle = variants[index];
            final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", clusters, [
                LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
            ], [],
                [new TextSpan(ResultTools.propagate(TextRange.create(0, 1)), variant)], [], new LayoutPresentationDecisions([decision], [], [], [], []), base));
            final box:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
                LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 2)), Background.instance, paint, 0, ResultTools.propagate(TextRange.create(0, 2)), 0.0, 0.0, 20.0,
                    20.0, 15.0)
            ]);
            final message:String = "variant=" + variant.toString();
            TracedAssertions.assertEqualsFloat(15.0 - variant.fontSize * 0.88, box[0].top, message);
            TracedAssertions.assertEqualsFloat(15.0 + variant.fontSize * 0.12, box[0].bottom, message);
            index += 1;
        }
    
        return Ok(true);
    }

    @:test
    public static function uniformTextStylePrefersIdeographicMetricsThenAnyMatchingFace():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("uniformTextStylePrefersIdeographicMetricsThenAnyMatchingFace");
        final paint:RichTextPaint = ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.UniformTextStyle, Fill.instance)), 0.0));
        final clusters:Array<Cluster> = [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ];
        final lineValue:LineBox = LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0);
        final latin:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", clusters, [lineValue], [], [], [], new LayoutPresentationDecisions([
            LayoutQueriesResidualCoverageTestHelpers.metric(ResultTools.propagate(TextRange.create(0, 2)), "LatinBox", 9.0, 1.0, "latin")
        ], [], [], [], []), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final latinBox:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(latin, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 2)), Background.instance, paint, 0, ResultTools.propagate(TextRange.create(0, 2)), 0.0, 0.0, 20.0, 20.0,
                15.0)
        ]);
        TracedAssertions.assertEqualsFloat(6.0, latinBox[0].top);
        TracedAssertions.assertEqualsFloat(16.0, latinBox[0].bottom);
        final bothMetrics:Array<MetricDecisionInfo> = [
            LayoutQueriesResidualCoverageTestHelpers.metric(ResultTools.propagate(TextRange.create(0, 1)), "LatinBox", 9.0, 1.0, "latin"),
            LayoutQueriesResidualCoverageTestHelpers.metric(ResultTools.propagate(TextRange.create(0, 2)), "IdeographicEmBox", 8.0, 2.0, "ideographic")
        ];
        final both:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", clusters, [lineValue], [], [], [],
            new LayoutPresentationDecisions(bothMetrics, [], [], [], []), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final ideographicBox:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(both, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 2)), Background.instance, paint, 0, ResultTools.propagate(TextRange.create(0, 2)), 0.0, 0.0, 20.0, 20.0,
                15.0)
        ]);
        TracedAssertions.assertEqualsFloat(7.0, ideographicBox[0].top);
        TracedAssertions.assertEqualsFloat(17.0, ideographicBox[0].bottom);
    
        return Ok(true);
    }

    @:test
    public static function adjacentSameStyleSegmentsShareClearance():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("adjacentSameStyleSegmentsShareClearance");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final paint:RichTextPaint = ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 4.0));
        final first:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Background.instance, paint, 0,
            ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 10.0, 20.0, 15.0);
        final second:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(1, 2)), Background.instance, paint, 0,
            ResultTools.propagate(TextRange.create(1, 2)), 10.0, 0.0, 20.0, 20.0, 15.0);
        final cleared:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [first, second]);
        TracedAssertions.assertEqualsInt(2, cleared.length);
        TracedAssertions.assertEqualsFloat(8.0, cleared[0].right);
        TracedAssertions.assertEqualsFloat(12.0, cleared[1].left);
        final other:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(1, 2)), Background.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 3.0, 3.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
            0, ResultTools.propagate(TextRange.create(1, 2)), 10.0, 0.0, 20.0, 20.0, 15.0);
        final untouched:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [first, other]);
        TracedAssertions.assertEqualsInt(2, untouched.length);
        TracedAssertions.assertEqualsFloat(10.0, untouched[0].right);
        TracedAssertions.assertEqualsFloat(10.0, untouched[1].left);
    
        return Ok(true);
    }

    @:test
    public static function decorationLineYRequiresValidStrokeAndDecorationRoles():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("decorationLineYRequiresValidStrokeAndDecorationRoles");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 10.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final underline:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Underline.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
            0, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 20.0, 20.0, 15.0);
        TracedAssertions.assertFailsWith(null, function() {
            return LayoutQueries.richTextDecorationLineY(content, underline, -1.0);
        });
        TracedAssertions.assertFailsWith(null, function() {
            return LayoutQueries.richTextDecorationLineY(content, underline, LayoutQueriesResidualCoverageTestHelpers.nan());
        });
        final error:Null<TiqianError> = TracedAssertions.assertFailsWith(null, function() {
            return LayoutQueries.richTextDecorationLineY(content, ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.plainSegment(ResultTools.propagate(TextRange.create(0, 1)))), 1.0);
        });
        var errorMsg = "";
        if (error != null)
            errorMsg = TiqianErrors.message(error);
        TracedAssertions.assertTrue(errorMsg.indexOf("underline and line-through") >= 0, errorMsg);
        final withSpanStyle:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab",
            [LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0)], [
                LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 10.0)
            ], [], [
                new TextSpan(ResultTools.propagate(TextRange.create(0, 1)), LayoutQueriesResidualCoverageTestHelpers.style(10.0))
            ], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final y:Float = ResultTools.propagate(LayoutQueries.richTextDecorationLineY(withSpanStyle, underline, 1.0));
        TracedAssertions.assertTrue(y >= underline.top && y <= underline.bottom, Std.string(y));
        final lineThrough:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), LineThrough.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
            0, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 20.0, 20.0, 15.0);
        final strike:Float = ResultTools.propagate(LayoutQueries.richTextDecorationLineY(withSpanStyle, lineThrough, 1.0));
        TracedAssertions.assertEqualsFloatTolerance(11.2, strike, 0.001);
    
        return Ok(true);
    }

    @:test
    public static function cursorRectCoversEmptyLinesEmptyClustersAndMultiUnitClusters():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("cursorRectCoversEmptyLinesEmptyClustersAndMultiUnitClusters");
        final emptyClusterLine:LineBox = LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 0)), 0, -1, 0.0, 20.0, 15.0, 6.0, 10.0);
        final withEmptyLine:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("a", [], [emptyClusterLine], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(new Rect(6.0, 0.0, 7.0, 20.0).toString(), ResultTools.propagate(LayoutQueries.getCursorRect(withEmptyLine, 0)).toString());
        final linear:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), "ab", 20.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsFloat(10.0, ResultTools.propagate(LayoutQueries.getCursorRect(linear, 1)).left);
        final stops:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), "ab", 20.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [
            new GlyphRun(ResultTools.propagate(TextRange.create(0, 2)), "test", [
                ResultTools.propagate(Glyph.create(1, ResultTools.propagate(TextRange.create(0, 2)), 10.0, 0.0, 0.0, null, null, null, null)),
                ResultTools.propagate(Glyph.create(2, ResultTools.propagate(TextRange.create(0, 2)), 10.0, 12.0, 0.0, null, null, null, null))
            ], 20.0, [])
        ], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsFloat(12.0, ResultTools.propagate(LayoutQueries.getCursorRect(stops, 1)).left);
    
        return Ok(true);
    }

    @:test
    public static function offsetForPositionCoversVerticalDistancesAndNaNPoints():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("offsetForPositionCoversVerticalDistancesAndNaNPoints");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0),
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(2, 2)), 2, -1, 20.0, 40.0, 35.0, 0.0, 0.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsInt(0, LayoutQueries.getOffsetForPosition(content, 2.0, -50.0));
        TracedAssertions.assertEqualsInt(2, LayoutQueries.getOffsetForPosition(content, 5.0, 90.0));
        TracedAssertions.assertEqualsInt(2, LayoutQueries.getOffsetForPosition(content, 5.0, 30.0));
        TracedAssertions.assertEqualsInt(0, LayoutQueries.getSelectionOffsetForPosition(content, 2.0, -50.0));
        TracedAssertions.assertEqualsInt(2, LayoutQueries.getSelectionOffsetForPosition(content, 5.0, 90.0));
        final withStops:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), "ab", 20.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [
            new GlyphRun(ResultTools.propagate(TextRange.create(0, 2)), "test", [
                ResultTools.propagate(Glyph.create(1, ResultTools.propagate(TextRange.create(0, 2)), 10.0, 0.0, 0.0, null, null, null, null)),
                ResultTools.propagate(Glyph.create(2, ResultTools.propagate(TextRange.create(0, 2)), 10.0, 10.0, 0.0, null, null, null, null))
            ], 20.0, [])
        ], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsInt(0, LayoutQueries.getOffsetForPosition(withStops, LayoutQueriesResidualCoverageTestHelpers.nan(), 5.0));
        TracedAssertions.assertEqualsInt(0, LayoutQueries.getSelectionOffsetForPosition(withStops, LayoutQueriesResidualCoverageTestHelpers.nan(), 5.0));
    
        return Ok(true);
    }

    @:test
    public static function selectionSnapPrefersTheCloserInlineObjectBoundary():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("selectionSnapPrefersTheCloserInlineObjectBoundary");
        final object:InlineObjectSpan = new InlineObjectSpan(ResultTools.propagate(TextRange.create(1, 3)), 8.0, 4.0, 4.0, InlineObjectBoundaryAdjustment.fixed(),
            InlineObjectBoundaryAdjustment.fixed());
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abb", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 3)), "abb", 30.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 0, 0.0, 20.0, 15.0, 0.0, 30.0)
        ], [], [], [object],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsInt(1, LayoutQueries.getSelectionOffsetForPosition(content, 15.0, 5.0));
        TracedAssertions.assertEqualsInt(3, LayoutQueries.getSelectionOffsetForPosition(content, 21.0, 5.0));
    
        return Ok(true);
    }

    @:test
    public static function selectionWordBoundaryForPositionRejectsDegenerateContent():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("selectionWordBoundaryForPositionRejectsDegenerateContent");
        final emptyText:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("", [], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 0)), 0, -1, 0.0, 20.0, 15.0, 0.0, 0.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final emptyTextBoundary = LayoutQueries.getSelectionWordBoundaryForPosition(emptyText, 0.0, 0.0);
        TracedAssertions.assertNullRendered(emptyTextBoundary == null, emptyTextBoundary == null ? "-" : emptyTextBoundary.toString());
        final emptyLine:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("a",
            [LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0)], [
                LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 1)), 0, 0, 0.0, 20.0, 15.0, 0.0, 10.0),
                LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(1, 1)), 1, -1, 20.0, 40.0, 35.0, 0.0, 0.0)
            ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final emptyLineBoundary = LayoutQueries.getSelectionWordBoundaryForPosition(emptyLine, 5.0, 30.0);
        TracedAssertions.assertNullRendered(emptyLineBoundary == null, emptyLineBoundary == null ? "-" : emptyLineBoundary.toString());
        final leadingEmpty:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("a", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 0)), "", 0.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 1)), 0, 1, 0.0, 20.0, 15.0, 0.0, 10.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final leadingEmptyBoundary = LayoutQueries.getSelectionWordBoundaryForPosition(leadingEmpty, 0.0, 5.0);
        TracedAssertions.assertNullRendered(leadingEmptyBoundary == null, leadingEmptyBoundary == null ? "-" : leadingEmptyBoundary.toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 1)).toString(),
            LayoutQueries.getSelectionWordBoundaryForPosition(leadingEmpty, 5.0, 5.0).toString());
    
        return Ok(true);
    }

    @:test
    public static function zeroWidthClustersReturnTheirStartInHitTests():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("zeroWidthClustersReturnTheirStartInHitTests");
        final emptyRange:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("",
            [LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 0)), "", 5.0)], [
                LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 0)), 0, 0, 0.0, 20.0, 15.0, 0.0, 5.0)
            ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsInt(0, LayoutQueries.getOffsetForPosition(emptyRange, 2.0, 5.0));
        final zeroAdvance:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 0.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 1)), 0, 0, 0.0, 20.0, 15.0, 0.0, 10.0),
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(1, 2)), 1, 1, 20.0, 40.0, 35.0, 0.0, 0.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 2)).toString(),
            LayoutQueries.getSelectionWordBoundaryForPosition(zeroAdvance, 0.0, 30.0).toString());
    
        return Ok(true);
    }

    @:test
    public static function coerceSelectionOffsetHonoursInlineObjectBoundaries():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("coerceSelectionOffsetHonoursInlineObjectBoundaries");
        final object:InlineObjectSpan = new InlineObjectSpan(ResultTools.propagate(TextRange.create(1, 3)), 8.0, 4.0, 4.0, InlineObjectBoundaryAdjustment.fixed(),
            InlineObjectBoundaryAdjustment.fixed());
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abb", [], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 0, 0.0, 20.0, 15.0, 0.0, 0.0)
        ], [], [], [object],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsInt(1, LayoutQueries.coerceSelectionOffset(content, 2, SourceBoundaryBias.Backward));
        TracedAssertions.assertEqualsInt(3, LayoutQueries.coerceSelectionOffset(content, 2, SourceBoundaryBias.Forward));
        TracedAssertions.assertEqualsInt(3, LayoutQueries.coerceSelectionOffset(content, 2, SourceBoundaryBias.Nearest));
        TracedAssertions.assertEqualsInt(1, LayoutQueries.coerceSelectionOffset(content, 1, SourceBoundaryBias.Nearest));
        TracedAssertions.assertEqualsInt(3, LayoutQueries.coerceSelectionOffset(content, 3, SourceBoundaryBias.Nearest));
    
        return Ok(true);
    }

    @:test
    public static function selectionWordBoundaryExpandsWordsAndHonoursInlineObjects():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("selectionWordBoundaryExpandsWordsAndHonoursInlineObjects");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("hello", [], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 5)), 0, 0, 0.0, 20.0, 15.0, 0.0, 0.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 5)).toString(), LayoutQueries.getSelectionWordBoundary(content, 2).toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 5)).toString(), LayoutQueries.getSelectionWordBoundary(content, 5).toString());
        final emojiText:String = TestHelpers.surrogateText([0xD83D, 0xDE00]);
        final emoji:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result(emojiText, [], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 0.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 2)).toString(), LayoutQueries.getSelectionWordBoundary(emoji, 1).toString());
        final object:InlineObjectSpan = new InlineObjectSpan(ResultTools.propagate(TextRange.create(1, 3)), 8.0, 4.0, 4.0, InlineObjectBoundaryAdjustment.fixed(),
            InlineObjectBoundaryAdjustment.fixed());
        final withObject:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abb", [], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 0, 0.0, 20.0, 15.0, 0.0, 0.0)
        ], [], [], [object],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(1, 3)).toString(), LayoutQueries.getSelectionWordBoundary(withObject, 2).toString());
        final mandatory:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("a\nb", [], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 0, 0.0, 20.0, 15.0, 0.0, 0.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(1, 2)).toString(), LayoutQueries.getSelectionWordBoundary(mandatory, 1).toString());
        final connectors:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("a_b", [], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 0, 0.0, 20.0, 15.0, 0.0, 0.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 3)).toString(), LayoutQueries.getSelectionWordBoundary(connectors, 1).toString());
        final empty:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("", [], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 0)), 0, -1, 0.0, 20.0, 15.0, 0.0, 0.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 0)).toString(), LayoutQueries.getSelectionWordBoundary(empty, 0).toString());
    
        return Ok(true);
    }

    @:test
    public static function selectionWordKindCoversEveryHanBlock():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("selectionWordKindCoversEveryHanBlock");
        final supplementary:String = TestHelpers.surrogateText([0xD840, 0xDC00]);
        final values:Array<String> = ["㐀", "一", "豈", supplementary];
        var index:Int = 0;
        while (index < values.length) {
            final text:String = values[index];
            final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result(text, [], [
                LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, text.length)), 0, 0, 0.0, 20.0, 15.0, 0.0, 0.0)
            ], [], [], [],
                LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
            TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, text.length)).toString(), LayoutQueries.getSelectionWordBoundary(content, 0).toString(),
                "text=" + text);
            index += 1;
        }
    
        return Ok(true);
    }

    @:test
    public static function nearestLineFallsBackToTheOnlyLineAtItsEndOffset():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("nearestLineFallsBackToTheOnlyLineAtItsEndOffset");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), "ab", 20.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsInt(0, LayoutQueries.getLineForOffset(content, 2));
    
        return Ok(true);
    }

    @:test
    public static function rubyGeometryRedistributesSelectionBoxesAndDropsSourceStops():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("rubyGeometryRedistributesSelectionBoxesAndDropsSourceStops");
        final clusters:Array<Cluster> = [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), "ab", 20.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0)
        ];
        final runs:Array<GlyphRun> = [
            new GlyphRun(ResultTools.propagate(TextRange.create(0, 2)), "test", [
                ResultTools.propagate(Glyph.create(1, ResultTools.propagate(TextRange.create(0, 2)), 10.0, 0.0, 0.0, null, null, null, null)),
                ResultTools.propagate(Glyph.create(2, ResultTools.propagate(TextRange.create(0, 2)), 10.0, 10.0, 0.0, null, null, null, null))
            ], 20.0, [])
        ];
        final matching:RubyDecisionInfo = new RubyDecisionInfo(ResultTools.propagate(TextRange.create(0, 3)), "zhù", 0, 15.0, 4.0, 6.0, 0.0, 0.0, 0.0, 30.0, [], 400, "zh-Hans", []);
        final stray:RubyDecisionInfo = new RubyDecisionInfo(ResultTools.propagate(TextRange.create(5, 6)), "x", 0, 0.0, 4.0, 6.0, 0.0, 0.0, 0.0, 6.0, [], 400, "zh-Hans", []);
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", clusters, [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 1, 0.0, 20.0, 15.0, 0.0, 30.0)
        ], runs, [], [],
            new LayoutPresentationDecisions([], [], [], [matching, stray], []), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final positioned:Array<PositionedCluster> = LayoutQueries.positionedClusters(content);
        TracedAssertions.assertEqualsInt(2, positioned.length);
        final firstStops = positioned[0].sourceStops;
        TracedAssertions.assertNullRendered(firstStops == null, LayoutQueriesResidualCoverageTestHelpers.renderNullableSourceStops(firstStops));
        final secondStops = positioned[1].sourceStops;
        TracedAssertions.assertNullRendered(secondStops == null, LayoutQueriesResidualCoverageTestHelpers.renderNullableSourceStops(secondStops));
        TracedAssertions.assertEqualsFloat(0.0, positioned[0].left);
        TracedAssertions.assertEqualsFloat(17.5, positioned[0].right);
        TracedAssertions.assertEqualsFloat(17.5, positioned[1].left);
        TracedAssertions.assertEqualsFloat(30.0, positioned[1].right);
    
        return Ok(true);
    }

    @:test
    public static function boundingBoxesSliceZeroWidthAndEmptyClusters():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("boundingBoxesSliceZeroWidthAndEmptyClusters");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 0.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 10.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final boxes:Array<Rect> = LayoutQueries.getBoundingBoxes(content, ResultTools.propagate(TextRange.create(0, 2)));
        TracedAssertions.assertEqualsInt(2, boxes.length);
        TracedAssertions.assertEqualsFloat(10.0, boxes[1].left);
        TracedAssertions.assertEqualsFloat(10.0, boxes[1].right);
        final tail:Array<Rect> = LayoutQueries.getBoundingBoxes(content, ResultTools.propagate(TextRange.create(1, 2)));
        TracedAssertions.assertEqualsInt(1, tail.length);
        TracedAssertions.assertEqualsFloat(10.0, tail[0].left);
    
        return Ok(true);
    }

    @:test
    public static function positionedClustersAndSegmentsReturnEmptyWithoutLines():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("positionedClustersAndSegmentsReturnEmptyWithoutLines");
        final noLines:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab",
            [LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0)], [], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertTrue(LayoutQueries.positionedClusters(noLines).length == 0);
        TracedAssertions.assertTrue(LayoutQueries.positionedRichTextSegments(noLines, [
            new RichTextSpan(ResultTools.propagate(TextRange.create(0, 2)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)))
        ]).length == 0);
        final noSpans:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab",
            [LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0)], [
                LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 1)), 0, 0, 0.0, 20.0, 15.0, 0.0, 10.0)
            ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertTrue(LayoutQueries.positionedRichTextSegments(noSpans, []).length == 0);
    
        return Ok(true);
    }

    @:test
    public static function sameSpanSlicesAcrossASourceBoundaryMergeIntoOneSegment():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("sameSpanSlicesAcrossASourceBoundaryMergeIntoOneSegment");
        final inputContent:TiqianTextContent = new TiqianTextContent("ab", [], [1], [], []);
        final input:LayoutInput = new LayoutInput(inputContent, LayoutQueriesResidualCoverageTestHelpers.style(10.0),
            new ParagraphStyle(LastLineAlignment.Start, WritingMode.HorizontalTb, null, null, Ic.Zero, new MeasureAdaptiveFirstLineIndent(14.0, 1.0, 2.0),
                new LineLengthGrid(true, null), RubyLineHeightMode.PerLine, ParagraphStyle.DEFAULT_INLINE_OBJECT_MINIMUM_CLEARANCE_EM,
                ParagraphStyle.DEFAULT_EMPHASIS_DOT_GAP_EM),
            ResultTools.propagate(LayoutConstraints.create(100.0, Math.POSITIVE_INFINITY, 2147483647)), BuiltInLayoutProfiles.ClreqHorizontal, [], [], [], []);
        final content:LayoutResult = new LayoutResult(input, new Size(20.0, 20.0), [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ], [], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], null, LayoutQueriesResidualCoverageTestHelpers.emptyPresentation());
        final segments:Array<RichTextLineSegment> = LayoutQueries.positionedRichTextSegments(content, [
            new RichTextSpan(ResultTools.propagate(TextRange.create(0, 2)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)))
        ]);
        TracedAssertions.assertEqualsInt(1, segments.length);
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 2)).toString(), segments[0].range.toString());
        TracedAssertions.assertEqualsFloat(0.0, segments[0].left);
        TracedAssertions.assertEqualsFloat(20.0, segments[0].right);
    
        return Ok(true);
    }

    @:test
    public static function glyphInkBoundsSkipsUnusableGlyphsAndReportsNull():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("glyphInkBoundsSkipsUnusableGlyphsAndReportsNull");
        final clusters:Array<Cluster> = [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ];
        final lines:Array<LineBox> = [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ];
        final noBounds:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", clusters, lines, [
            new GlyphRun(ResultTools.propagate(TextRange.create(0, 2)), "test", [ResultTools.propagate(Glyph.create(1, ResultTools.propagate(TextRange.create(0, 1)), 10.0, 0.0, 0.0, null, null, null, null))], 20.0, [])
        ], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final absentBounds = LayoutQueries.glyphInkBounds(noBounds);
        TracedAssertions.assertNullRendered(absentBounds == null, absentBounds == null ? "-" : absentBounds.toString());
        final nanPlaced:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", clusters, lines, [
            new GlyphRun(ResultTools.propagate(TextRange.create(1, 2)), "test", [
                ResultTools.propagate(Glyph.create(9, ResultTools.propagate(TextRange.create(1, 2)), 9.0, LayoutQueriesResidualCoverageTestHelpers.nan(), 0.0, null, new Rect(1.0, 2.0, 8.0, 4.0), null, null))
            ], 10.0, [])
        ], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final nanPlacedBounds = LayoutQueries.glyphInkBounds(nanPlaced);
        TracedAssertions.assertNullRendered(nanPlacedBounds == null, nanPlacedBounds == null ? "-" : nanPlacedBounds.toString());
        final usable:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", clusters, lines, [
            new GlyphRun(ResultTools.propagate(TextRange.create(0, 2)), "test", [
                ResultTools.propagate(Glyph.create(1, ResultTools.propagate(TextRange.create(0, 1)), 10.0, 2.0, 1.0, null, new Rect(1.0, 2.0, 8.0, 4.0), null, null)),
                ResultTools.propagate(Glyph.create(2, ResultTools.propagate(TextRange.create(1, 2)), 10.0, 1.0, 0.0, null, new Rect(0.0, 1.0, 9.0, 3.0), null, null))
            ], 20.0, [])
        ], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final ink:Rect = LayoutQueries.glyphInkBounds(usable);
        LayoutQueriesResidualCoverageTestHelpers.assertInkBounds(ink);
    
        return Ok(true);
    }

    @:test
    public static function backgroundTrailingEdgeUsesGlyphAdvancesWhenAvailable():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("backgroundTrailingEdgeUsesGlyphAdvancesWhenAvailable");
        final clusters:Array<Cluster> = [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ];
        final lines:Array<LineBox> = [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ];
        final shortGlyph:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", clusters, lines, [
            new GlyphRun(ResultTools.propagate(TextRange.create(1, 2)), "test", [ResultTools.propagate(Glyph.create(2, ResultTools.propagate(TextRange.create(1, 2)), 5.0, 0.0, 0.0, null, null, null, null))], 10.0, [])
        ], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final shortSegments:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(shortGlyph, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 2)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(0, 2)), 0.0, 0.0, 20.0, 20.0, 15.0)
        ]);
        TracedAssertions.assertEqualsFloat(15.0, shortSegments[0].right);
        final emptyGlyphRun:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", clusters, lines,
            [new GlyphRun(ResultTools.propagate(TextRange.create(1, 2)), "test", [], 10.0, [])], [], [], LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(),
            LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final emptySegments:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(emptyGlyphRun, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 2)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(0, 2)), 0.0, 0.0, 20.0, 20.0, 15.0)
        ]);
        TracedAssertions.assertEqualsFloat(20.0, emptySegments[0].right);
    
        return Ok(true);
    }

    @:test
    public static function clearanceNeedsSameRoleAndUsesTheSmallerSide():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("clearanceNeedsSameRoleAndUsesTheSmallerSide");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final background:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Background.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 4.0)),
            0, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 10.0, 20.0, 15.0);
        final inlineCode:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(1, 2)), InlineCode.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 4.0)),
            0, ResultTools.propagate(TextRange.create(1, 2)), 10.0, 0.0, 20.0, 20.0, 15.0);
        final byRole:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [background, inlineCode]);
        TracedAssertions.assertEqualsFloat(10.0, byRole[0].right);
        TracedAssertions.assertEqualsFloat(10.0, byRole[1].left);
        final weak:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Background.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 2.0)),
            0, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 10.0, 20.0, 15.0);
        final strong:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(1, 2)), Background.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 6.0)),
            0, ResultTools.propagate(TextRange.create(1, 2)), 10.0, 0.0, 20.0, 20.0, 15.0);
        final cleared:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [weak, strong]);
        TracedAssertions.assertEqualsFloat(9.0, cleared[0].right);
        TracedAssertions.assertEqualsFloat(11.0, cleared[1].left);
    
        return Ok(true);
    }

    @:test
    public static function metricDecisionsMustFullyContainTheCluster():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("metricDecisionsMustFullyContainTheCluster");
        final first:Array<Float> = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.metricBounds(ResultTools.propagate(TextRange.create(1, 2))));
        TracedAssertions.assertEqualsFloat(15.0 - 10.0 * 0.88, first[0]);
        TracedAssertions.assertEqualsFloat(15.0 + 10.0 * 0.12, first[1]);
        final second:Array<Float> = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.metricBounds(ResultTools.propagate(TextRange.create(0, 1))));
        TracedAssertions.assertEqualsFloat(15.0 - 10.0 * 0.88, second[0]);
    
        return Ok(true);
    }

    @:test
    public static function decorationStyleResolvesInsideSpansAndAtTheirEdges():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("decorationStyleResolvesInsideSpansAndAtTheirEdges");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 2, 0.0, 20.0, 15.0, 0.0, 30.0)
        ], [], [
            new TextSpan(ResultTools.propagate(TextRange.create(0, 1)), LayoutQueriesResidualCoverageTestHelpers.style(10.0)),
            new TextSpan(ResultTools.propagate(TextRange.create(2, 3)), LayoutQueriesResidualCoverageTestHelpers.style(20.0))
        ], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final between:Float = ResultTools.propagate(LayoutQueries.richTextDecorationLineY(content,
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(1, 2)), Underline.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(1, 2)), 10.0, 0.0, 20.0, 20.0, 15.0),
            1.0));
        final inside:Float = ResultTools.propagate(LayoutQueries.richTextDecorationLineY(content,
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(2, 3)), Underline.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(2, 3)), 20.0, 0.0, 30.0, 20.0, 15.0),
            1.0));
        TracedAssertions.assertEqualsFloat(15.0 + 10.0 * 0.18, between);
        TracedAssertions.assertEqualsFloat(15.0 + 20.0 * 0.18, inside);
    
        return Ok(true);
    }

    @:test
    public static function glueTrimSkipsInteriorSegmentEdges():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("glueTrimSkipsInteriorSegmentEdges");
        final glue:ClusterGeometryDecisionInfo = new ClusterGeometryDecisionInfo(ResultTools.propagate(TextRange.create(0, 2)), "ab", "ab", 20.0, 10.0, 4.0, 1.0, 4.0, 1.0, 0.0, 20.0,
            "test", "test", 0.0, 0.0, null);
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), "ab", 20.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            new LayoutPresentationDecisions([], [glue], [], [], []), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final interiorStart:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(1, 2)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(1, 2)), 10.0, 0.0, 20.0, 20.0, 15.0)
        ]);
        TracedAssertions.assertEqualsFloat(10.0, interiorStart[0].left);
        final interiorEnd:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 10.0, 20.0, 15.0)
        ]);
        TracedAssertions.assertEqualsFloat(10.0, interiorEnd[0].right);
    
        return Ok(true);
    }

    @:test
    public static function backgroundSegmentOutsideEverySpanUsesTheParagraphStyle():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("backgroundSegmentOutsideEverySpanUsesTheParagraphStyle");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 2, 0.0, 20.0, 15.0, 0.0, 30.0)
        ], [], [
            new TextSpan(ResultTools.propagate(TextRange.create(1, 2)), LayoutQueriesResidualCoverageTestHelpers.style(40.0))
        ], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final before:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 10.0, 20.0, 15.0)
        ]);
        TracedAssertions.assertEqualsFloat(15.0 - 10.0 * 0.88, before[0].top);
        final atEnd:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(2, 3)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(2, 3)), 20.0, 0.0, 30.0, 20.0, 15.0)
        ]);
        TracedAssertions.assertEqualsFloat(15.0 - 10.0 * 0.88, atEnd[0].top);
    
        return Ok(true);
    }

    @:test
    public static function cursorRectFindsLaterClustersAndRejectsGappedRanges():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("cursorRectFindsLaterClustersAndRejectsGappedRanges");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 2, 0.0, 20.0, 15.0, 0.0, 30.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsFloat(20.0, ResultTools.propagate(LayoutQueries.getCursorRect(content, 2)).left);
        final gapped:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abcde", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(4, 5)), "e", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 5)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertFailsWithNoSuchElement(null, function() {
            return LayoutQueries.getCursorRect(gapped, 2);
        });
    
        return Ok(true);
    }

    @:test
    public static function emptyMidClusterHoldsTheCaretAndSlicesKeepDegenerateRects():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("emptyMidClusterHoldsTheCaretAndSlicesKeepDegenerateRects");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 2)), "", 0.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 2, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsFloat(10.0, ResultTools.propagate(LayoutQueries.getCursorRect(content, 2)).left);
        final withEmpty:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 1)), "", 0.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 2, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final boxes:Array<Rect> = LayoutQueries.getBoundingBoxes(withEmpty, ResultTools.propagate(TextRange.create(0, 2)));
        TracedAssertions.assertEqualsInt(2, boxes.length);
        TracedAssertions.assertEqualsFloat(0.0, boxes[0].left);
        TracedAssertions.assertEqualsFloat(10.0, boxes[0].right);
        TracedAssertions.assertEqualsFloat(10.0, boxes[1].left);
        TracedAssertions.assertEqualsFloat(20.0, boxes[1].right);
        final zeroAdvance:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 0.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 2, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final degenerate:Array<Rect> = LayoutQueries.getBoundingBoxes(zeroAdvance, ResultTools.propagate(TextRange.create(0, 3)));
        TracedAssertions.assertEqualsInt(3, degenerate.length);
        TracedAssertions.assertEqualsFloat(10.0, degenerate[1].left);
        TracedAssertions.assertEqualsFloat(10.0, degenerate[1].right);
    
        return Ok(true);
    }

    @:test
    public static function selectionWordBoundarySkipsInlineObjectsItDoesNotContain():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("selectionWordBoundarySkipsInlineObjectsItDoesNotContain");
        final objects:Array<InlineObjectSpan> = [
            new InlineObjectSpan(ResultTools.propagate(TextRange.create(1, 3)), 8.0, 4.0, 4.0, InlineObjectBoundaryAdjustment.fixed(), InlineObjectBoundaryAdjustment.fixed()),
            new InlineObjectSpan(ResultTools.propagate(TextRange.create(5, 7)), 8.0, 4.0, 4.0, InlineObjectBoundaryAdjustment.fixed(), InlineObjectBoundaryAdjustment.fixed())
        ];
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abcdefg", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 7)), "abcdefg", 70.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 7)), 0, 0, 0.0, 20.0, 15.0, 0.0, 70.0)
        ], [], [], objects,
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 7)).toString(), LayoutQueries.getSelectionWordBoundary(content, 4).toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(1, 3)).toString(), LayoutQueries.getSelectionWordBoundary(content, 2).toString());
    
        return Ok(true);
    }

    @:test
    public static function selectionWordBoundaryForPositionCoversDistancesAndFallbacks():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("selectionWordBoundaryForPositionCoversDistancesAndFallbacks");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("甲乙", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "甲", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "乙", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 1)).toString(), LayoutQueries.getSelectionWordBoundaryForPosition(content, 5.0, 10.0)
            .toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 1)).toString(),
            LayoutQueries.getSelectionWordBoundaryForPosition(content, 5.0, -10.0).toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 1)).toString(), LayoutQueries.getSelectionWordBoundaryForPosition(content, 5.0, 60.0)
            .toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 1)).toString(),
            LayoutQueries.getSelectionWordBoundaryForPosition(content, -50.0, 10.0).toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(1, 2)).toString(),
            LayoutQueries.getSelectionWordBoundaryForPosition(content, 500.0, 10.0).toString());
    
        return Ok(true);
    }

    @:test
    public static function lineForOffsetInsideARangeTakesTheZeroDistanceArm():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("lineForOffsetInsideARangeTakesTheZeroDistanceArm");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abcde", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(4, 5)), "e", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 10.0),
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(4, 5)), 1, 1, 20.0, 40.0, 35.0, 0.0, 10.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsInt(0, LayoutQueries.getLineForOffset(content, 1));
    
        return Ok(true);
    }

    @:test
    public static function compatibilityIdeographsFormIndividualWordUnits():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("compatibilityIdeographsFormIndividualWordUnits");
        final text:String = TestHelpers.surrogateText([0xD840, 0xDC00]) + "\uF900";
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result(text, [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), TestHelpers.surrogateText([0xD840, 0xDC00]), 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "\uF900", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 2)).toString(), LayoutQueries.getSelectionWordBoundary(content, 0).toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(2, 3)).toString(), LayoutQueries.getSelectionWordBoundary(content, 2).toString());
    
        return Ok(true);
    }

    @:test
    public static function rubySpreadShiftsSelectionBoxesAndZeroWidthRubiesAreIgnored():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("rubySpreadShiftsSelectionBoxesAndZeroWidthRubiesAreIgnored");
        final clusters:Array<Cluster> = [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), "ab", 20.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0)
        ];
        final geometries:Array<ClusterGeometryDecisionInfo> = [
            LayoutQueriesResidualCoverageTestHelpers.geometry(ResultTools.propagate(TextRange.create(0, 2)), "ab", 0.0, 0.0, 0.0, 0.0),
            LayoutQueriesResidualCoverageTestHelpers.geometry(ResultTools.propagate(TextRange.create(2, 3)), "c", 0.0, 0.0, 0.0, 0.0)
        ];
        final firstGeometry:ClusterGeometryDecisionInfo = new ClusterGeometryDecisionInfo(ResultTools.propagate(TextRange.create(0, 2)), "ab", "ab", 20.0, 10.0, 0.0, 0.0, 0.0, 0.0,
            0.0, 20.0, "test", "test", 5.0, 0.0, null);
        final secondGeometry:ClusterGeometryDecisionInfo = new ClusterGeometryDecisionInfo(ResultTools.propagate(TextRange.create(2, 3)), "c", "c", 10.0, 10.0, 0.0, 0.0, 0.0, 0.0, 0.0,
            10.0, "test", "test", 2.0, 0.0, null);
        geometries[0] = firstGeometry;
        geometries[1] = secondGeometry;
        final rubies:Array<RubyDecisionInfo> = [
            new RubyDecisionInfo(ResultTools.propagate(TextRange.create(0, 3)), "zhù", 0, 15.0, 4.0, 6.0, 0.0, 0.0, 0.0, 30.0, [], 400, "zh-Hans", []),
            new RubyDecisionInfo(ResultTools.propagate(TextRange.create(2, 3)), "x", 0, 25.0, 4.0, 6.0, 0.0, 0.0, 0.0, 0.0, [], 400, "zh-Hans", []),
            new RubyDecisionInfo(ResultTools.propagate(TextRange.create(5, 6)), "y", 0, 25.0, 4.0, 6.0, 0.0, 0.0, 0.0, 6.0, [], 400, "zh-Hans", [])
        ];
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", clusters, [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 1, 0.0, 20.0, 15.0, 0.0, 30.0)
        ], [], [], [],
            new LayoutPresentationDecisions([], geometries, [], rubies, []), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final positioned:Array<PositionedCluster> = LayoutQueries.positionedClusters(content);
        TracedAssertions.assertEqualsFloat(0.0, positioned[0].left);
        TracedAssertions.assertEqualsFloat(15.75, positioned[0].right);
        TracedAssertions.assertEqualsFloat(15.75, positioned[1].left);
        TracedAssertions.assertEqualsFloat(30.0, positioned[1].right);
        final glyphResult:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", clusters, [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 1, 0.0, 20.0, 15.0, 0.0, 30.0)
        ], [
            new GlyphRun(ResultTools.propagate(TextRange.create(0, 3)), "test", [
                ResultTools.propagate(Glyph.create(1, ResultTools.propagate(TextRange.create(0, 2)), 16.0, 0.0, 0.0, null, null, null, null)),
                ResultTools.propagate(Glyph.create(2, ResultTools.propagate(TextRange.create(2, 3)), 8.0, 0.0, 0.0, null, null, null, null))
            ], 30.0, [])
        ], [], [],
            new LayoutPresentationDecisions([], geometries, [], rubies, []), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final glyphPositioned:Array<PositionedCluster> = LayoutQueries.positionedClusters(glyphResult);
        TracedAssertions.assertEqualsFloat(0.0, glyphPositioned[0].left);
        TracedAssertions.assertEqualsFloat(16.0, glyphPositioned[0].right);
        TracedAssertions.assertEqualsFloat(16.0, glyphPositioned[1].left);
        TracedAssertions.assertEqualsFloat(30.0, glyphPositioned[1].right);
    
        return Ok(true);
    }

    @:test
    public static function noArgPositionedClustersWalksEveryLine():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("noArgPositionedClustersWalksEveryLine");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abcd", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(3, 4)), "d", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0),
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(2, 4)), 2, 3, 20.0, 40.0, 35.0, 0.0, 20.0),
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(4, 4)), 2, 1, 40.0, 60.0, 55.0, 0.0, 0.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final positioned:Array<PositionedCluster> = LayoutQueries.positionedClusters(content);
        TracedAssertions.assertEqualsInt(4, positioned.length);
        TracedAssertions.assertEqualsInt(0, positioned[0].lineIndex);
        TracedAssertions.assertEqualsInt(1, positioned[2].lineIndex);
        TracedAssertions.assertEqualsFloat(20.0, positioned[3].right);
    
        return Ok(true);
    }

    @:test
    public static function glyphInkBoundsRejectsEachNonFiniteEdgeIndependently():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("glyphInkBoundsRejectsEachNonFiniteEdgeIndependently");
        final nonFiniteLeft = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.inkWithBounds(new Rect(LayoutQueriesResidualCoverageTestHelpers.nan(), 2.0, 8.0, 4.0)));
        TracedAssertions.assertNullRendered(nonFiniteLeft == null, nonFiniteLeft == null ? "-" : nonFiniteLeft.toString());
        final nonFiniteTop = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.inkWithBounds(new Rect(1.0, LayoutQueriesResidualCoverageTestHelpers.nan(), 8.0, 4.0)));
        TracedAssertions.assertNullRendered(nonFiniteTop == null, nonFiniteTop == null ? "-" : nonFiniteTop.toString());
        final nonFiniteRight = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.inkWithBounds(new Rect(1.0, 2.0, LayoutQueriesResidualCoverageTestHelpers.nan(), 4.0)));
        TracedAssertions.assertNullRendered(nonFiniteRight == null, nonFiniteRight == null ? "-" : nonFiniteRight.toString());
        final nonFiniteBottom = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.inkWithBounds(new Rect(1.0, 2.0, 8.0, LayoutQueriesResidualCoverageTestHelpers.nan())));
        TracedAssertions.assertNullRendered(nonFiniteBottom == null, nonFiniteBottom == null ? "-" : nonFiniteBottom.toString());
    
        return Ok(true);
    }

    @:test
    public static function clearanceTakesTheSmallerSideWhicheverSegmentOwnsIt():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("clearanceTakesTheSmallerSideWhicheverSegmentOwnsIt");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final weakFirst:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Background.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 6.0)),
            0, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 10.0, 20.0, 15.0);
        final strongSecond:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(1, 2)), Background.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 2.0)),
            0, ResultTools.propagate(TextRange.create(1, 2)), 10.0, 0.0, 20.0, 20.0, 15.0);
        final cleared:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [weakFirst, strongSecond]);
        TracedAssertions.assertEqualsFloat(9.0, cleared[0].right);
        TracedAssertions.assertEqualsFloat(11.0, cleared[1].left);
        final styledA:RichTextLineSegment = LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(1, 2)), Background.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 4.0)),
            0, ResultTools.propagate(TextRange.create(1, 2)), 10.0, 0.0, 20.0, 20.0, 15.0);
        final scanPast:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(1, 2)), InlineCode.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 4.0)),
                0, ResultTools.propagate(TextRange.create(1, 2)), 10.0, 0.0, 20.0, 20.0, 15.0),
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 4.0)),
                0, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 10.0, 20.0, 15.0),
            styledA
        ]);
        TracedAssertions.assertEqualsInt(3, scanPast.length);
        TracedAssertions.assertEqualsFloat(8.0, scanPast[1].right);
        TracedAssertions.assertEqualsFloat(12.0, scanPast[2].left);
    
        return Ok(true);
    }

    @:test
    public static function uniformTextStylePolicyResolvesSpanStyleOrParagraphStyle():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("uniformTextStylePolicyResolvesSpanStyleOrParagraphStyle");
        final uniform:RichTextPaint = ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.UniformTextStyle, Fill.instance)), 0.0));
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 2, 0.0, 20.0, 15.0, 0.0, 30.0)
        ], [], [
            new TextSpan(ResultTools.propagate(TextRange.create(1, 2)), LayoutQueriesResidualCoverageTestHelpers.style(40.0))
        ], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final outside:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Background.instance, uniform, 0, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 10.0, 20.0,
                15.0)
        ]);
        TracedAssertions.assertEqualsFloat(15.0 - 10.0 * 0.88, outside[0].top);
        final inside:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(1, 2)), Background.instance, uniform, 0, ResultTools.propagate(TextRange.create(1, 2)), 10.0, 0.0, 20.0, 20.0,
                15.0)
        ]);
        TracedAssertions.assertEqualsFloat(0.0, inside[0].top);
    
        return Ok(true);
    }

    @:test
    public static function trailingGlueIsSkippedWhenNoClusterEndsBeforeTheSegmentEnd():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("trailingGlueIsSkippedWhenNoClusterEndsBeforeTheSegmentEnd");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab",
            [LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)], [
                LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 10.0)
            ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final out:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 10.0, 20.0, 15.0)
        ]);
        TracedAssertions.assertEqualsFloat(10.0, out[0].right);
    
        return Ok(true);
    }

    @:test
    public static function decorationLineYWithoutSpansUsesTheParagraphStyle():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("decorationLineYWithoutSpansUsesTheParagraphStyle");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), "ab", 20.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final value:Float = ResultTools.propagate(LayoutQueries.richTextDecorationLineY(content,
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 2)), Underline.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(0, 2)), 0.0, 0.0, 20.0, 20.0, 15.0),
            1.0));
        TracedAssertions.assertEqualsFloat(15.0 + 10.0 * 0.18, value);
    
        return Ok(true);
    }

    @:test
    public static function wordBoundaryForPositionHandlesANonFiniteY():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("wordBoundaryForPositionHandlesANonFiniteY");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("甲乙", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "甲", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "乙", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 1)).toString(),
            LayoutQueries.getSelectionWordBoundaryForPosition(content, 5.0, LayoutQueriesResidualCoverageTestHelpers.nan()).toString());
    
        return Ok(true);
    }

    @:test
    public static function supplementaryIdeographBeyondTheHanRangesIsItsOwnUnit():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("supplementaryIdeographBeyondTheHanRangesIsItsOwnUnit");
        final text:String = TestHelpers.surrogateText([0xD880, 0xDC00]);
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result(text, [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), text, 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 10.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 2)).toString(), LayoutQueries.getSelectionWordBoundary(content, 0).toString());
    
        return Ok(true);
    }

    @:test
    public static function planeFourCodepointAboveTheHanBandsIsItsOwnUnit():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("planeFourCodepointAboveTheHanBandsIsItsOwnUnit");
        final text:String = TestHelpers.surrogateText([0xD900, 0xDC00]);
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result(text, [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), text, 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 10.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 2)).toString(), LayoutQueries.getSelectionWordBoundary(content, 0).toString());
    
        return Ok(true);
    }

    @:test
    public static function nearestLineSearchCoversAllThreeDistanceArms():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("nearestLineSearchCoversAllThreeDistanceArms");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abcde", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(4, 5)), "e", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 10.0),
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(4, 5)), 1, 1, 20.0, 40.0, 35.0, 0.0, 10.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsFloat(10.0, ResultTools.propagate(LayoutQueries.getCursorRect(content, 2)).left);
        TracedAssertions.assertEqualsFloat(10.0, ResultTools.propagate(LayoutQueries.getCursorRect(content, 3)).left);
    
        return Ok(true);
    }

    @:test
    public static function rubiesOnOtherLinesDoNotAffectThisLineGeometry():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("rubiesOnOtherLinesDoNotAffectThisLineGeometry");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [], new LayoutPresentationDecisions([], [], [], [
            new RubyDecisionInfo(ResultTools.propagate(TextRange.create(0, 2)), "zhù", 1, 10.0, 4.0, 6.0, 0.0, 0.0, 0.0, 30.0, [], 400, "zh-Hans", [])
            ], []), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final positioned:Array<PositionedCluster> = LayoutQueries.positionedClusters(content);
        TracedAssertions.assertEqualsFloat(0.0, positioned[0].left);
        TracedAssertions.assertEqualsFloat(10.0, positioned[0].right);
        TracedAssertions.assertEqualsFloat(10.0, positioned[1].left);
        TracedAssertions.assertEqualsFloat(20.0, positioned[1].right);
    
        return Ok(true);
    }

    @:test
    public static function backgroundTrailingEdgePicksTheLargestGlyphAdvance():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("backgroundTrailingEdgePicksTheLargestGlyphAdvance");
        final clusters:Array<Cluster> = [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ];
        final runs:Array<GlyphRun> = [
            new GlyphRun(ResultTools.propagate(TextRange.create(1, 2)), "test", [
                ResultTools.propagate(Glyph.create(1, ResultTools.propagate(TextRange.create(1, 2)), 5.0, 0.0, 0.0, null, null, null, null)),
                ResultTools.propagate(Glyph.create(2, ResultTools.propagate(TextRange.create(1, 2)), 6.0, 0.0, 0.0, null, null, null, null))
            ], 10.0, [])
        ];
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", clusters, [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], runs, [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final output:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 2)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(0, 2)), 0.0, 0.0, 20.0, 20.0, 15.0)
        ]);
        TracedAssertions.assertEqualsFloat(16.0, output[0].right);
    
        return Ok(true);
    }

    @:test
    public static function backgroundTrailingEdgeKeepsTheFirstGlyphWhenItIsLargest():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("backgroundTrailingEdgeKeepsTheFirstGlyphWhenItIsLargest");
        final clusters:Array<Cluster> = [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ];
        final runs:Array<GlyphRun> = [
            new GlyphRun(ResultTools.propagate(TextRange.create(1, 2)), "test", [
                ResultTools.propagate(Glyph.create(1, ResultTools.propagate(TextRange.create(1, 2)), 6.0, 0.0, 0.0, null, null, null, null)),
                ResultTools.propagate(Glyph.create(2, ResultTools.propagate(TextRange.create(1, 2)), 5.0, 0.0, 0.0, null, null, null, null))
            ], 10.0, [])
        ];
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", clusters, [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], runs, [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final output:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 2)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(0, 2)), 0.0, 0.0, 20.0, 20.0, 15.0)
        ]);
        TracedAssertions.assertEqualsFloat(16.0, output[0].right);
    
        return Ok(true);
    }

    @:test
    public static function selectionWordBoundaryForPositionPrefersTheCloserLaterLine():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("selectionWordBoundaryForPositionPrefersTheCloserLaterLine");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("甲乙丙丁", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "甲", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "乙", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "丙", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(3, 4)), "丁", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0),
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(2, 4)), 2, 3, 40.0, 60.0, 55.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(2, 3)).toString(), LayoutQueries.getSelectionWordBoundaryForPosition(content, 5.0, 50.0)
            .toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 1)).toString(), LayoutQueries.getSelectionWordBoundaryForPosition(content, 5.0, 30.0)
            .toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 1)).toString(),
            LayoutQueries.getSelectionWordBoundaryForPosition(content, 5.0, -10.0).toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 1)).toString(), LayoutQueries.getSelectionWordBoundaryForPosition(content, 5.0, 10.0)
            .toString());
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(2, 3)).toString(),
            LayoutQueries.getSelectionWordBoundaryForPosition(content, 5.0, 100.0).toString());
    
        return Ok(true);
    }

    @:test
    public static function nearestLineSearchUpdatesToAStrictlyCloserLaterLine():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("nearestLineSearchUpdatesToAStrictlyCloserLaterLine");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abcde", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(5, 6)), "e", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 10.0),
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(5, 7)), 1, 1, 20.0, 40.0, 35.0, 10.0, 10.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsFloat(10.0, ResultTools.propagate(LayoutQueries.getCursorRect(content, 4)).left);
    
        return Ok(true);
    }

    @:test
    public static function nearestLineSearchCoversBothLambdaCopiesOfEachArm():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("nearestLineSearchCoversBothLambdaCopiesOfEachArm");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abcdefghij", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(3, 4)), "d", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(6, 7)), "g", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(7, 8)), "h", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(2, 4)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0),
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(6, 8)), 2, 3, 20.0, 40.0, 35.0, 0.0, 20.0)
        ], [], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        TracedAssertions.assertEqualsFloat(0.0, ResultTools.propagate(LayoutQueries.getCursorRect(content, 1)).left);
        TracedAssertions.assertEqualsFloat(20.0, ResultTools.propagate(LayoutQueries.getCursorRect(content, 8)).left);
        TracedAssertions.assertEqualsFloat(20.0, ResultTools.propagate(LayoutQueries.getCursorRect(content, 9)).left);
    
        return Ok(true);
    }

    @:test
    public static function uniformTextStylePolicyPicksTheLastMatchingSpan():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("uniformTextStylePolicyPicksTheLastMatchingSpan");
        final uniform:RichTextPaint = ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.UniformTextStyle, Fill.instance)), 0.0));
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 2, 0.0, 20.0, 15.0, 0.0, 30.0)
        ], [], [
            new TextSpan(ResultTools.propagate(TextRange.create(0, 2)), LayoutQueriesResidualCoverageTestHelpers.style(10.0)),
            new TextSpan(ResultTools.propagate(TextRange.create(1, 3)), LayoutQueriesResidualCoverageTestHelpers.style(40.0))
        ], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final inside:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(2, 3)), Background.instance, uniform, 0, ResultTools.propagate(TextRange.create(2, 3)), 20.0, 0.0, 30.0, 20.0,
                15.0)
        ]);
        TracedAssertions.assertEqualsFloat(0.0, inside[0].top);
    
        return Ok(true);
    }

    @:test
    public static function decorationLineYPicksTheLastMatchingSpan():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("decorationLineYPicksTheLastMatchingSpan");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 2, 0.0, 20.0, 15.0, 0.0, 30.0)
        ], [], [
            new TextSpan(ResultTools.propagate(TextRange.create(0, 2)), LayoutQueriesResidualCoverageTestHelpers.style(10.0)),
            new TextSpan(ResultTools.propagate(TextRange.create(1, 3)), LayoutQueriesResidualCoverageTestHelpers.style(20.0))
        ], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final value:Float = ResultTools.propagate(LayoutQueries.richTextDecorationLineY(content,
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(2, 3)), Underline.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(2, 3)), 20.0, 0.0, 30.0, 20.0, 15.0),
            1.0));
        TracedAssertions.assertEqualsFloat(15.0 + 20.0 * 0.18, value);
    
        return Ok(true);
    }

    @:test
    public static function uniformTextStylePolicyKeepsTheEarlierSpanWhenALaterOneMisses():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("uniformTextStylePolicyKeepsTheEarlierSpanWhenALaterOneMisses");
        final uniform:RichTextPaint = ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.UniformTextStyle, Fill.instance)), 0.0));
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 2, 0.0, 20.0, 15.0, 0.0, 30.0)
        ], [], [
            new TextSpan(ResultTools.propagate(TextRange.create(0, 3)), LayoutQueriesResidualCoverageTestHelpers.style(40.0)),
            new TextSpan(ResultTools.propagate(TextRange.create(1, 2)), LayoutQueriesResidualCoverageTestHelpers.style(10.0))
        ], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final output:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Background.instance, uniform, 0, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 10.0, 20.0,
                15.0)
        ]);
        TracedAssertions.assertEqualsFloat(0.0, output[0].top);
    
        return Ok(true);
    }

    @:test
    public static function decorationLineYKeepsTheEarlierSpanWhenALaterOneMisses():Result<Bool, TiqianError> {
        new TestTraceRecorder("LayoutQueriesResidualCoverageTest").section("decorationLineYKeepsTheEarlierSpanWhenALaterOneMisses");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("abc", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", 10.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 2, 0.0, 20.0, 15.0, 0.0, 30.0)
        ], [], [
            new TextSpan(ResultTools.propagate(TextRange.create(0, 3)), LayoutQueriesResidualCoverageTestHelpers.style(20.0)),
            new TextSpan(ResultTools.propagate(TextRange.create(1, 2)), LayoutQueriesResidualCoverageTestHelpers.style(10.0))
        ], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final value:Float = ResultTools.propagate(LayoutQueries.richTextDecorationLineY(content,
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 1)), Underline.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, 10.0, 20.0, 15.0),
            1.0));
        TracedAssertions.assertEqualsFloat(15.0 + 20.0 * 0.18, value);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("LayoutQueriesResidualCoverageTest");
    }

}

class LayoutQueriesResidualCoverageTestHelpers {
    public static function renderNullableSourceStops(v:Null<ReadOnlyArray<Float>>):String
        return v == null ? "-" : renderSourceStops(v);

    public static function renderSourceStops(v:ReadOnlyArray<Float>):String
        return Std.string(v);

    public static function cluster(range:TextRange, text:String, advance:Float):Cluster {
        return new Cluster(range, text, "test", advance, (text), 0.0, 0.0, 0.0);
    }

    public static function line(range:TextRange, clusterStart:Int, clusterEnd:Int, top:Float, bottom:Float, baseline:Float, indent:Float, width:Float):LineBox {
        return new LineBox(range, new IntRange(clusterStart, clusterEnd), baseline, top, bottom, width, width, width, 0.0, indent, LineEndReason.ParagraphEnd,
            0.0, [], new LineDebugInfo(null, []));
    }

    public static function style(fontSize:Float):TextStyle {
        return new TextStyle([], fontSize, "zh-Hans", 400, false, 0.0, InlineAttachment.None);
    }

    public static function emptyPresentation():LayoutPresentationDecisions {
        return new LayoutPresentationDecisions([], [], [], [], []);
    }

    public static function result(text:String, clusters:Array<Cluster>, lines:Array<LineBox>, glyphRuns:Array<GlyphRun>, spans:Array<TextSpan>,
            inlineObjects:Array<InlineObjectSpan>, presentation:LayoutPresentationDecisions, textStyle:TextStyle):Result<LayoutResult, TiqianError> {
        final content:TiqianTextContent = new TiqianTextContent(text, spans, [], [], []);
        final input:LayoutInput = new LayoutInput(content, textStyle,
            new ParagraphStyle(LastLineAlignment.Start, WritingMode.HorizontalTb, null, null, Ic.Zero, new MeasureAdaptiveFirstLineIndent(14.0, 1.0, 2.0),
                new LineLengthGrid(true, null), RubyLineHeightMode.PerLine, ParagraphStyle.DEFAULT_INLINE_OBJECT_MINIMUM_CLEARANCE_EM,
                ParagraphStyle.DEFAULT_EMPHASIS_DOT_GAP_EM),
            ResultTools.propagate(LayoutConstraints.create(100.0, Math.POSITIVE_INFINITY, 2147483647)), BuiltInLayoutProfiles.ClreqHorizontal, [], [], [], inlineObjects);
        return Ok(new LayoutResult(input, new Size(30.0, 40.0), clusters, glyphRuns, lines, null, presentation));
    }

    public static function segment(range:TextRange, role:RichTextRole, paint:RichTextPaint, lineIndex:Int, spanRange:TextRange, left:Float, top:Float,
            right:Float, bottom:Float, baseline:Float):RichTextLineSegment {
        return new RichTextLineSegment(new RichTextSpan(spanRange, role, paint), lineIndex, range, left, top, right, bottom, baseline);
    }

    public static function plainSegment(range:TextRange):Result<RichTextLineSegment, TiqianError> {
        return Ok(LayoutQueriesResidualCoverageTestHelpers.segment(range, Background.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
            0, range, 0.0, 0.0, 20.0, 20.0, 15.0));
    }

    public static function renderSegments(values:Array<RichTextLineSegment>):String {
        final output = new StringBuf();
        output.add("[");
        var index:Int = 0;
        while (index < values.length) {
            if (index > 0) {
                output.add(", ");
            }
            output.add(TestTraceRender.cap(values[index].toString()));
            index += 1;
        }
        output.add("]");
        return output.toString();
    }

    public static function renderRects(values:Array<Rect>):String {
        final output = new StringBuf();
        output.add("[");
        var index:Int = 0;
        while (index < values.length) {
            if (index > 0) {
                output.add(", ");
            }
            output.add(values[index].toString());
            index += 1;
        }
        output.add("]");
        return output.toString();
    }

    public static function nan():Float {
        return 0.0 / 0.0;
    }

    public static function metric(range:TextRange, metricBox:String, ascent:Float, descent:Float, baselineClass:String):MetricDecisionInfo {
        return new MetricDecisionInfo(range, "ab", "body", "test", 8.0, 2.0, 0.0, "stub", ascent, descent, baselineClass, metricBox, "normalized", "test");
    }

    public static function geometry(range:TextRange, sourceText:String, leading:Float, leadingConsumed:Float, trailing:Float,
            trailingConsumed:Float):ClusterGeometryDecisionInfo {
        return new ClusterGeometryDecisionInfo(range, sourceText, sourceText, 10.0, 10.0 - leading - trailing, leading, leadingConsumed, trailing,
            trailingConsumed, 0.0, 10.0, "test", "test", 0.0, 0.0, null);
    }

    public static function metricBounds(decisionRange:TextRange):Result<Array<Float>, TiqianError> {
        final decision:MetricDecisionInfo = LayoutQueriesResidualCoverageTestHelpers.metric(decisionRange, "IdeographicEmBox", 7.0, 3.0, "ideographic");
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), "ab", 20.0)
        ], [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [], [], [],
            new LayoutPresentationDecisions([decision], [], [], [], []), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        final box:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(content, [
            LayoutQueriesResidualCoverageTestHelpers.segment(ResultTools.propagate(TextRange.create(0, 2)), Background.instance,
                ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                    ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)),
                0, ResultTools.propagate(TextRange.create(0, 2)), 0.0, 0.0, 20.0, 20.0, 15.0)
        ]);
        return Ok([box[0].top, box[0].bottom]);
    }

    public static function inkWithBounds(bounds:Rect):Result<Null<Rect>, TiqianError> {
        final clusters:Array<Cluster> = [
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", 10.0),
            LayoutQueriesResidualCoverageTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", 10.0)
        ];
        final content:LayoutResult = ResultTools.propagate(LayoutQueriesResidualCoverageTestHelpers.result("ab", clusters, [
            LayoutQueriesResidualCoverageTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 0.0, 20.0, 15.0, 0.0, 20.0)
        ], [
            new GlyphRun(ResultTools.propagate(TextRange.create(0, 2)), "test", [ResultTools.propagate(Glyph.create(1, ResultTools.propagate(TextRange.create(0, 1)), 10.0, 0.0, 0.0, null, bounds, null, null))], 20.0, [])
        ], [], [],
            LayoutQueriesResidualCoverageTestHelpers.emptyPresentation(), LayoutQueriesResidualCoverageTestHelpers.style(10.0)));
        return Ok(LayoutQueries.glyphInkBounds(content));
    }

    public static function assertInkBounds(ink:Rect):Void {
        TracedAssertions.assertEqualsFloat(3.0, ink.left);
        TracedAssertions.assertEqualsFloat(20.0, ink.right);
        TracedAssertions.assertEqualsFloat(16.0, ink.top);
        TracedAssertions.assertEqualsFloat(20.0, ink.bottom);
    }

}
