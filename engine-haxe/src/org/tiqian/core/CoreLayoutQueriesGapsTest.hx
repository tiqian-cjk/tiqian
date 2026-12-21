package org.tiqian.core;

import org.tiqian.core.RichTextRole.Background;
import org.tiqian.core.RichTextRole.Underline;
import org.tiqian.core.RichTextRole.LineThrough;
import org.tiqian.core.RichTextRole.Link;
import org.tiqian.core.RichTextRole.TechnicalInline;
import org.tiqian.core.RichTextRole.InlineCode;
import org.tiqian.core.RichTextLinePattern.Solid;
import org.tiqian.core.RichTextBackgroundDrawStyle.Fill;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;
import org.tiqian.test.TestHelpers;
import std.StringBuf;

import std.Result;
class CoreLayoutQueriesGapsTest {
    @:test
    public static function positionedClusterHeightReturnsDifference():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("positionedClusterHeightReturnsDifference");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.sampleResult());
        final positions:Array<PositionedCluster> = LayoutQueries.positionedClusters(result);
        TracedAssertions.assertEqualsFloat(20.0, positions[0].height);
    
        return Ok(true);
    }

    @:test
    public static function getLineForOffsetUsesNearestLineWhenGapBetweenLines():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("getLineForOffsetUsesNearestLineWhenGapBetweenLines");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.resultWith("abcde", 100.0, null, new Size(10.0, 40.0), [
            CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "cjk", 10.0),
            CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", "cjk", 10.0),
            CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", "cjk", 10.0),
            CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(4, 5)), "e", "cjk", 10.0)
        ], [], [
            CoreLayoutQueriesGapsTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 15.0, 0.0, 20.0, 20.0, null),
            CoreLayoutQueriesGapsTestHelpers.line(ResultTools.propagate(TextRange.create(4, 5)), 2, 3, 35.0, 25.0, 45.0, 10.0, null)
        ], null));
        TracedAssertions.assertEqualsInt(0, LayoutQueries.getLineForOffset(result, 3));
    
        return Ok(true);
    }

    @:test
    public static function getBoundingBoxesIntDelegatesToTextRange():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("getBoundingBoxesIntDelegatesToTextRange");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.sampleResult());
        final fromInt:Array<Rect> = ResultTools.propagate(LayoutQueries.getBoundingBoxesInt(result, 2, 4));
        final fromRange:Array<Rect> = LayoutQueries.getBoundingBoxes(result, ResultTools.propagate(TextRange.create(2, 4)));
        TracedAssertions.assertEqualsRendered(CoreLayoutQueriesGapsTestHelpers.renderRects(fromRange), CoreLayoutQueriesGapsTestHelpers.renderRects(fromInt));
    
        return Ok(true);
    }

    @:test
    public static function richTextBackgroundUsesHorizontalPadding():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("richTextBackgroundUsesHorizontalPadding");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.resultWith("AB", 100.0, CoreLayoutQueriesGapsTestHelpers.style(10.0),
            new Size(20.0, 20.0), [
                CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "A", "latin", 10.0),
                CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "B", "latin", 10.0)
            ], [], [
                CoreLayoutQueriesGapsTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 15.0, 0.0, 20.0, 20.0, null)
            ], CoreLayoutQueriesGapsTestHelpers.emptyPresentation()));
        final span:RichTextSpan = new RichTextSpan(ResultTools.propagate(TextRange.create(0, 2)), Background.instance,
            RichTextPaint.withBackground(RichTextBackgroundPaint.withHorizontalPadding(5.0)));
        final occupied:Array<RichTextLineSegment> = LayoutQueries.positionedRichTextSegments(result, [span]);
        final segments:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(result, occupied);
        TracedAssertions.assertEqualsInt(1, segments.length);
    
        return Ok(true);
    }

    @:test
    public static function richTextBackgroundTrailingPaddingWhenSpanEndsAtSegmentEnd():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("richTextBackgroundTrailingPaddingWhenSpanEndsAtSegmentEnd");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.resultWith("AB", 100.0, CoreLayoutQueriesGapsTestHelpers.style(10.0),
            new Size(20.0, 20.0), [
                CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "A", "latin", 10.0),
                CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "B", "latin", 10.0)
            ], [], [
                CoreLayoutQueriesGapsTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 15.0, 0.0, 20.0, 20.0, null)
            ], CoreLayoutQueriesGapsTestHelpers.emptyPresentation()));
        final span:RichTextSpan = new RichTextSpan(ResultTools.propagate(TextRange.create(0, 2)), Background.instance,
            RichTextPaint.withBackground(RichTextBackgroundPaint.withHorizontalPadding(5.0)));
        final occupied:Array<RichTextLineSegment> = LayoutQueries.positionedRichTextSegments(result, [span]);
        final segments:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(result, occupied);
        TracedAssertions.assertEqualsInt(1, segments.length);
        TracedAssertions.assertTrue(segments[0].right > 15.0);
    
        return Ok(true);
    }

    @:test
    public static function richTextBackgroundUniformParagraphStyleUsesParagraphStyle():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("richTextBackgroundUniformParagraphStyleUsesParagraphStyle");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.resultWith("AB", 100.0, CoreLayoutQueriesGapsTestHelpers.style(12.0),
            new Size(20.0, 20.0), [
                CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "A", "latin", 10.0),
                CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "B", "latin", 10.0)
            ], [], [
                CoreLayoutQueriesGapsTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 1, 15.0, 0.0, 20.0, 20.0, null)
            ], new LayoutPresentationDecisions([], [], [])));
        final paint:RichTextPaint = RichTextPaint.withBackground(ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0,
            RichTextBackgroundMetricPolicy.UniformParagraphStyle, Fill.instance)));
        final span:RichTextSpan = new RichTextSpan(ResultTools.propagate(TextRange.create(0, 2)), Background.instance, paint);
        final occupied:Array<RichTextLineSegment> = LayoutQueries.positionedRichTextSegments(result, [span]);
        final segments:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(result, occupied);
        TracedAssertions.assertEqualsInt(1, segments.length);
    
        return Ok(true);
    }

    @:test
    public static function markedFaceVerticalBoundsUsesFallbackWhenNoMetricMatches():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("markedFaceVerticalBoundsUsesFallbackWhenNoMetricMatches");
        final metric:MetricDecisionInfo = new MetricDecisionInfo(ResultTools.propagate(TextRange.create(0, 1)), "test", "test", "test", 8.0, 2.0, 0.0, "test", 8.0, 2.0, "test", "test",
            "test", "test");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.resultWith("AB", 100.0, CoreLayoutQueriesGapsTestHelpers.style(10.0),
            new Size(20.0, 20.0), [
                CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 2)), "AB", "latin", 20.0)
            ], [], [
                CoreLayoutQueriesGapsTestHelpers.line(ResultTools.propagate(TextRange.create(0, 2)), 0, 0, 15.0, 0.0, 20.0, 20.0, null)
            ], new LayoutPresentationDecisions([metric], [], [])));
        final span:RichTextSpan = new RichTextSpan(ResultTools.propagate(TextRange.create(0, 2)), Background.instance,
            ResultTools.propagate(RichTextPaint.create(null, Solid.instance,
                ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0)));
        final occupied:Array<RichTextLineSegment> = LayoutQueries.positionedRichTextSegments(result, [span]);
        final segments:Array<RichTextLineSegment> = LayoutQueries.richTextBackgroundSegments(result, occupied);
        TracedAssertions.assertEqualsInt(1, segments.length);
    
        return Ok(true);
    }

    @:test
    public static function getSelectionOffsetForPositionReturnsNearestWhenBeforeFirstCluster():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("getSelectionOffsetForPositionReturnsNearestWhenBeforeFirstCluster");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.sampleResult());
        TracedAssertions.assertEqualsInt(0, LayoutQueries.getSelectionOffsetForPosition(result, 3.0, 5.0));
    
        return Ok(true);
    }

    @:test
    public static function getSelectionOffsetForPositionReturnsNearestWhenAfterLastCluster():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("getSelectionOffsetForPositionReturnsNearestWhenAfterLastCluster");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.sampleResult());
        TracedAssertions.assertEqualsInt(4, LayoutQueries.getSelectionOffsetForPosition(result, 35.0, 25.0));
    
        return Ok(true);
    }

    @:test
    public static function getSelectionOffsetForPositionReturnsStartOfLineWhenClustersEmpty():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("getSelectionOffsetForPositionReturnsStartOfLineWhenClustersEmpty");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.resultWith("", 100.0, null, new Size(0.0, 20.0), [], [], [
            CoreLayoutQueriesGapsTestHelpers.line(ResultTools.propagate(TextRange.create(0, 0)), 0, -1, 15.0, 0.0, 20.0, 0.0, null)
        ], null));
        TracedAssertions.assertEqualsInt(0, LayoutQueries.getSelectionOffsetForPosition(result, 5.0, 10.0));
    
        return Ok(true);
    }

    @:test
    public static function getSelectionWordBoundaryForEmojiZwjSequence():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("getSelectionWordBoundaryForEmojiZwjSequence");
        final text:String = TestHelpers.surrogateText([0xD83D, 0xDC69, 0x200D, 0xD83D, 0xDC69]);
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.resultWith(text, 100.0, null, new Size(50.0, 20.0), [
            CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 5)), text, "emoji", 50.0)
        ], [], [
            CoreLayoutQueriesGapsTestHelpers.line(ResultTools.propagate(TextRange.create(0, 5)), 0, 0, 15.0, 0.0, 20.0, 50.0, null)
        ], null));
        final boundary:TextRange = LayoutQueries.getSelectionWordBoundary(result, 5);
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 5)).toString(), boundary.toString());
    
        return Ok(true);
    }

    @:test
    public static function getSelectionWordBoundaryForPunctuationReturnsSingle():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("getSelectionWordBoundaryForPunctuationReturnsSingle");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.resultWith("A,B", 100.0, null, new Size(30.0, 20.0), [
            CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "A", "latin", 10.0),
            CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), ",", "latin", 10.0),
            CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "B", "latin", 10.0)
        ], [], [
            CoreLayoutQueriesGapsTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 2, 15.0, 0.0, 20.0, 30.0, null)
        ], null));
        final boundary:TextRange = LayoutQueries.getSelectionWordBoundary(result, 1);
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(1, 2)).toString(), boundary.toString());
    
        return Ok(true);
    }

    @:test
    public static function positionedClustersProducesSourceStopsForLatinRun():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("positionedClustersProducesSourceStopsForLatinRun");
        final text:String = "Hi";
        final glyphRange:TextRange = ResultTools.propagate(TextRange.create(0, 2));
        final glyphs:Array<Glyph> = [
            ResultTools.propagate(Glyph.create(1, glyphRange, 10.0, 0.0, 0.0, null, null, null, null)),
            ResultTools.propagate(Glyph.create(2, glyphRange, 10.0, 0.0, 0.0, null, null, null, null))
        ];
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.resultWith(text, 100.0, CoreLayoutQueriesGapsTestHelpers.style(10.0),
            new Size(20.0, 20.0), [CoreLayoutQueriesGapsTestHelpers.cluster(glyphRange, text, "latin", 20.0)],
            [new GlyphRun(glyphRange, "latin", glyphs, 20.0, [])], [
                CoreLayoutQueriesGapsTestHelpers.line(glyphRange, 0, 0, 15.0, 0.0, 20.0, 20.0, null)
            ], null));
        final positioned:Array<PositionedCluster> = LayoutQueries.positionedClusters(result);
        final sourceStops = positioned[0].sourceStops;
        TracedAssertions.assertEqualsInt(3, sourceStops == null ? 0 : sourceStops.length);
        TracedAssertions.assertTrue(sourceStops != null);
    
        return Ok(true);
    }

    @:test
    public static function offsetForXUsesSourceStopsWhenAvailable():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("offsetForXUsesSourceStopsWhenAvailable");
        final text:String = "Hi";
        final glyphRange:TextRange = ResultTools.propagate(TextRange.create(0, 2));
        final glyphs:Array<Glyph> = [
            ResultTools.propagate(Glyph.create(1, glyphRange, 10.0, 5.0, 0.0, null, null, null, null)),
            ResultTools.propagate(Glyph.create(2, glyphRange, 10.0, 15.0, 0.0, null, null, null, null))
        ];
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.resultWith(text, 100.0, CoreLayoutQueriesGapsTestHelpers.style(10.0),
            new Size(20.0, 20.0), [CoreLayoutQueriesGapsTestHelpers.cluster(glyphRange, text, "latin", 20.0)],
            [new GlyphRun(glyphRange, "latin", glyphs, 20.0, [])], [
                CoreLayoutQueriesGapsTestHelpers.line(glyphRange, 0, 0, 15.0, 0.0, 20.0, 20.0, null)
            ], CoreLayoutQueriesGapsTestHelpers.emptyPresentation()));
        final positioned:Array<PositionedCluster> = LayoutQueries.positionedClusters(result);
        TracedAssertions.assertEqualsInt(0, LayoutQueries.getOffsetForPosition(result, positioned[0].left, 10.0));
        TracedAssertions.assertEqualsInt(1, LayoutQueries.getOffsetForPosition(result, 15.0, 10.0));
    
        return Ok(true);
    }

    @:test
    public static function getBoundingBoxesEmptyRangeReturnsEmptyList():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("getBoundingBoxesEmptyRangeReturnsEmptyList");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.sampleResult());
        final boxes:Array<Rect> = LayoutQueries.getBoundingBoxes(result, ResultTools.propagate(TextRange.create(2, 2)));
        var renderedBoxes:String = "[";
        var boxIndex:Int = 0;
        while (boxIndex < boxes.length) {
            if (boxIndex > 0)
                renderedBoxes += ", ";
            renderedBoxes += boxes[boxIndex].toString();
            boxIndex += 1;
        }
        renderedBoxes += "]";
        TracedAssertions.assertEqualsRendered("[]", renderedBoxes);
    
        return Ok(true);
    }

    @:test
    public static function getLineForOffsetReturnsNearestLine():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("getLineForOffsetReturnsNearestLine");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.resultWith("abc", 100.0, null, new Size(30.0, 40.0), [
            CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "a", "cjk", 10.0),
            CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(1, 2)), "b", "cjk", 10.0),
            CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(2, 3)), "c", "cjk", 10.0)
        ], [], [
            CoreLayoutQueriesGapsTestHelpers.line(ResultTools.propagate(TextRange.create(0, 1)), 0, 0, 15.0, 0.0, 20.0, 10.0, null),
            CoreLayoutQueriesGapsTestHelpers.line(ResultTools.propagate(TextRange.create(1, 2)), 1, 1, 35.0, 25.0, 45.0, 10.0, null)
        ], null));
        TracedAssertions.assertEqualsInt(1, LayoutQueries.getLineForOffset(result, 10));
    
        return Ok(true);
    }

    @:test
    public static function getCursorRectReturnsCaretInCluster():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("getCursorRectReturnsCaretInCluster");
        final rect:Rect = ResultTools.propagate(LayoutQueries.getCursorRect(ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.sampleResult()), 2));
        TracedAssertions.assertEqualsRendered(new Rect(24.0, 0.0, 25.0, 20.0).toString(), rect.toString());
    
        return Ok(true);
    }

    @:test
    public static function getOffsetForPositionUsesMinByWhenOutsideClusters():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("getOffsetForPositionUsesMinByWhenOutsideClusters");
        TracedAssertions.assertEqualsInt(1, LayoutQueries.getOffsetForPosition(ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.sampleResult()), 12.0, 5.0));
    
        return Ok(true);
    }

    @:test
    public static function getSelectionWordBoundaryReturnsEmptyForEmptyText():Result<Bool, TiqianError> {
        new TestTraceRecorder("CoreLayoutQueriesGapsTest").section("getSelectionWordBoundaryReturnsEmptyForEmptyText");
        final result:LayoutResult = ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.resultWith("", 100.0, null, new Size(0.0, 20.0), [], [], [], null));
        final boundary:TextRange = LayoutQueries.getSelectionWordBoundary(result, 0);
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 0)).toString(), boundary.toString());
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("CoreLayoutQueriesGapsTest");
    }
}

class CoreLayoutQueriesGapsTestHelpers {
    public static function content(text:String):TiqianTextContent {
        return new TiqianTextContent(text, [], [], [], []);
    }

    public static function constraints(maxWidth:Float):Result<LayoutConstraints, TiqianError> {
        return Ok(ResultTools.propagate(LayoutConstraints.create(maxWidth, Math.POSITIVE_INFINITY, 2147483647)));
    }

    public static function style(fontSize:Float):TextStyle {
        return new TextStyle([], fontSize, "zh-Hans", 400, false, 0.0, InlineAttachment.None);
    }

    public static function input(text:String, maxWidth:Float, textStyle:Null<TextStyle>):Result<LayoutInput, TiqianError> {
        final style:TextStyle = textStyle == null ? new TextStyle([], 16.0, "zh-Hans", 400, false, 0.0, InlineAttachment.None) : textStyle;
        return Ok(new LayoutInput(CoreLayoutQueriesGapsTestHelpers.content(text), style,
            new ParagraphStyle(LastLineAlignment.Start, WritingMode.HorizontalTb, null, null, Ic.Zero, new MeasureAdaptiveFirstLineIndent(14.0, 1.0, 2.0),
                new LineLengthGrid(true, null), RubyLineHeightMode.PerLine, ParagraphStyle.DEFAULT_INLINE_OBJECT_MINIMUM_CLEARANCE_EM,
                ParagraphStyle.DEFAULT_EMPHASIS_DOT_GAP_EM),
            ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.constraints(maxWidth)), BuiltInLayoutProfiles.ClreqHorizontal, [], [], [], []));
    }

    public static function cluster(range:TextRange, text:String, fontKey:String, advance:Float):Cluster {
        return new Cluster(range, text, fontKey, advance, (text), 0.0, 0.0, 0.0);
    }

    public static function substitutedCluster(range:TextRange, text:String, displayText:String, fontKey:String, advance:Float):Cluster {
        return new Cluster(range, text, fontKey, advance, displayText, 0.0, 0.0, 0.0);
    }

    public static function line(range:TextRange, clusterStart:Int, clusterEnd:Int, baseline:Float, top:Float, bottom:Float, width:Float,
            indent:Null<Float>):LineBox {
        return new LineBox(range, new IntRange(clusterStart, clusterEnd), baseline, top, bottom, width, width, width, 0.0, indent, LineEndReason.ParagraphEnd,
            0.0, [], new LineDebugInfo(null, []));
    }

    public static function emptyPresentation():LayoutPresentationDecisions {
        return new LayoutPresentationDecisions([], [], [], [], []);
    }

    public static function renderRects(values:Array<Rect>):String {
        final output:StringBuf = new StringBuf();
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

    public static function resultWith(text:String, maxWidth:Float, textStyle:Null<TextStyle>, size:Size, clusters:Array<Cluster>, glyphRuns:Array<GlyphRun>,
            lines:Array<LineBox>, presentation:Null<LayoutPresentationDecisions>):Result<LayoutResult, TiqianError> {
        return Ok(new LayoutResult(ResultTools.propagate(CoreLayoutQueriesGapsTestHelpers.input(text, maxWidth, textStyle)), size, clusters, glyphRuns, lines, null,
            presentation == null ? CoreLayoutQueriesGapsTestHelpers.emptyPresentation() : presentation));
    }

    public static function sampleResult():Result<LayoutResult, TiqianError> {
        final text:String = "甲——乙";
        final dashRange:TextRange = ResultTools.propagate(TextRange.create(1, 3));
        return CoreLayoutQueriesGapsTestHelpers.resultWith(text, 40.0, CoreLayoutQueriesGapsTestHelpers.style(10.0), new Size(34.0, 40.0), [
            CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(0, 1)), "甲", "cjk", 10.0),
            CoreLayoutQueriesGapsTestHelpers.substitutedCluster(dashRange, "——", "⸺", "cjk", 20.0),
            CoreLayoutQueriesGapsTestHelpers.cluster(ResultTools.propagate(TextRange.create(3, 4)), "乙", "cjk", 10.0)
        ], [], [
            CoreLayoutQueriesGapsTestHelpers.line(ResultTools.propagate(TextRange.create(0, 3)), 0, 1, 15.0, 0.0, 20.0, 30.0, 4.0),
            CoreLayoutQueriesGapsTestHelpers.line(ResultTools.propagate(TextRange.create(3, 4)), 2, 2, 35.0, 20.0, 40.0, 10.0, null)
        ], null);
    }
}
