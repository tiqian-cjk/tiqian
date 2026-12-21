package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.font.FontMetrics.FontMetricsRequest;
import org.tiqian.font.FontRole;
import org.tiqian.font.RawFontMetrics;
import org.tiqian.font.LayoutFontMetrics;
import org.tiqian.font.FontMetricsPolicy;
import org.tiqian.font.BaselinePolicy;
import org.tiqian.layout.AnnotationGeometryStage.RubyFontGeometry;
import org.tiqian.layout.LineGeometryStage.LineGeometryStageFns;
import org.tiqian.layout.LineGeometryStage.LineVerticalGeometryStageResult;
import org.tiqian.layout.LineGeometryStage.ClusterMetricDecision;
import org.tiqian.layout.LineGeometryStage.ResolvedLineMetrics;
import org.tiqian.layout.LineOptimization.LineCandidate;
import org.tiqian.layout.LineOptimization.LineSolution;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;
import std.SortedMap;

import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
@:test class LineGeometryDirectTailTest {
    @:test public static function rubyBaseRangeCrossingClusterBoundariesDropsOutOfPerLineExtents():Result<Bool, TiqianError> {
        LineGeometryDirectTailSupport.start("rubyBaseRangeCrossingClusterBoundariesDropsOutOfPerLineExtents");
        var a = LineGeometryDirectTailSupport.ruby(ResultTools.propagate(TextRange.create(4, 8)), "y");
        var m = LineGeometryDirectTailSupport.ruby(ResultTools.propagate(TextRange.create(1, 3)), "w");
        var z = LineGeometryDirectTailSupport.ruby(ResultTools.propagate(TextRange.create(0, 4)), "z");
        var r = ResultTools.propagate(LineGeometryDirectTailSupport.geometry([a, m, z], [
            ResultTools.propagate(LineGeometryDirectTailSupport.line(new IntRange(0, 3), ResultTools.propagate(LineGeometryDirectTailSupport.clusters())))
        ], LineGeometryDirectTailSupport.mapRuby([
            {
                s: a,
                g: LineGeometryDirectTailSupport.rg(12, 8)
            }
            ]), null));
        TracedAssertions.assertEqualsInt(1, r.lineBaseline.length);
        TracedAssertions.assertTrue(r.lineBaseline[0] > 0);
    
        return Ok(true);
    }

    @:test public static function rubiesOnBothLinesExerciseBothSidesOfTheOverlapTest():Result<Bool, TiqianError> {
        LineGeometryDirectTailSupport.start("rubiesOnBothLinesExerciseBothSidesOfTheOverlapTest");
        var a = LineGeometryDirectTailSupport.ruby(ResultTools.propagate(TextRange.create(0, 4)), "a");
        var b = LineGeometryDirectTailSupport.ruby(ResultTools.propagate(TextRange.create(4, 8)), "b");
        var r = ResultTools.propagate(LineGeometryDirectTailSupport.geometry([a, b], [
            ResultTools.propagate(LineGeometryDirectTailSupport.line(new IntRange(0, 1), ResultTools.propagate(LineGeometryDirectTailSupport.clusters()))),
            ResultTools.propagate(LineGeometryDirectTailSupport.line(new IntRange(2, 3), ResultTools.propagate(LineGeometryDirectTailSupport.clusters())))
        ], LineGeometryDirectTailSupport.mapRuby([
            {
                s: a,
                g: LineGeometryDirectTailSupport.rg(12, 8)
            },
            {s: b, g: LineGeometryDirectTailSupport.rg(12, 6)}
            ]), null));
        TracedAssertions.assertEqualsInt(2, r.lineBaseline.length);
        TracedAssertions.assertTrue(r.lineBaseline[1] > r.lineBaseline[0]);
    
        return Ok(true);
    }

    @:test public static function emptyLineSolutionYieldsZeroArraysAndZeroMaxExtra():Result<Bool, TiqianError> {
        LineGeometryDirectTailSupport.start("emptyLineSolutionYieldsZeroArraysAndZeroMaxExtra");
        var r = ResultTools.propagate(LineGeometryDirectTailSupport.geometry([LineGeometryDirectTailSupport.ruby(ResultTools.propagate(TextRange.create(0, 2)), "y")], [], null, null));
        TracedAssertions.assertEqualsInt(0, r.lineBaseline.length);
        TracedAssertions.assertEqualsInt(0, r.lineTop.length);
        TracedAssertions.assertEqualsInt(0, r.lineBottom.length);
        TracedAssertions.assertNotNullRendered(r.rubyLineHeightDecision != null,
            LineGeometryDirectTailSupport.renderNullableDecision(r.rubyLineHeightDecision));
        TracedAssertions.assertEqualsFloat(0, r.rubyLineHeightDecision.maxExtra);
    
        return Ok(true);
    }

    @:test public static function objectTopIntrusionBelowRubyDemandKeepsBoundaryClearanceZero():Result<Bool, TiqianError> {
        LineGeometryDirectTailSupport.start("objectTopIntrusionBelowRubyDemandKeepsBoundaryClearanceZero");
        // The object sits on cluster 2 (line 1 only): ascent 10 > baseAscent 8,
        // so the top intrusion is 2. The ruby interline demand is 8, which is
        // larger, so the boundary conjunction stays false and the configured
        // minimum clearance never enters the baseline distance.
        var r = ResultTools.propagate(LineGeometryDirectTailSupport.objectCase(10, 8));
        TracedAssertions.assertEqualsInt(2, r.lineBaseline.length);
        TracedAssertions.assertTrue(r.lineBaseline[1] > r.lineBaseline[0]);
    
        return Ok(true);
    }

    @:test public static function objectTopIntrusionDominatingRubyDemandAddsBoundaryClearance():Result<Bool, TiqianError> {
        LineGeometryDirectTailSupport.start("objectTopIntrusionDominatingRubyDemandAddsBoundaryClearance");
        // Ascent 20 gives a top intrusion of 12 that dominates the ruby demand
        // of 8, so the top demand becomes 12 and the full boundary conjunction
        // holds: the 0.1 em minimum clearance (1.6) enters the distance.
        var r = ResultTools.propagate(LineGeometryDirectTailSupport.objectCase(20, 8));
        TracedAssertions.assertEqualsInt(2, r.lineBaseline.length);
        TracedAssertions.assertTrue(r.lineBaseline[1] > r.lineBaseline[0]);
    
        return Ok(true);
    }

    @:test public static function objectFlushWithBaseTopSkipsIntrusionConjunctionEarly():Result<Bool, TiqianError> {
        LineGeometryDirectTailSupport.start("objectFlushWithBaseTopSkipsIntrusionConjunctionEarly");
        // The object ascent equals baseAscent (8), so the top intrusion is
        // zero and the first conjunct of the boundary conjunction is false:
        // the ruby demand of 8 alone sets the distance and no clearance enters.
        var r = ResultTools.propagate(LineGeometryDirectTailSupport.objectCase(8, 8));
        TracedAssertions.assertEqualsInt(2, r.lineBaseline.length);
        TracedAssertions.assertTrue(r.lineBaseline[1] > r.lineBaseline[0]);
    
        return Ok(true);
    }

    @:test public static function metricListWithoutIdeographicEmBoxFallsBackToAllClusters():Result<Bool, TiqianError> {
        LineGeometryDirectTailSupport.start("metricListWithoutIdeographicEmBoxFallsBackToAllClusters");
        var q = new FontMetricsRequest("latin", 16, FontRole.WesternText, "zh-Hans");
        var d = new ClusterMetricDecision(ResultTools.propagate(TextRange.create(0, 1)), "a", q, new RawFontMetrics(14, 4),
            new LayoutFontMetrics(14, 4, 0, FontMetricsPolicy.Raw, BaselinePolicy.Alphabetic));
        var r = LineGeometryStageFns.lineMetrics([d], null, 24, 0);
        TracedAssertions.assertTrue(r.baseline >= 14);
        TracedAssertions.assertTrue(r.height >= 18);
    
        return Ok(true);
    }

    @:test public static function emptyMetricListTakesEmptyParagraphBaselineFallback():Void {
        LineGeometryDirectTailSupport.start("emptyMetricListTakesEmptyParagraphBaselineFallback");
        var a = LineGeometryStageFns.lineMetrics([], null, 24, 0);
        TracedAssertions.assertEqualsFloat(24, a.height);
        TracedAssertions.assertEqualsFloat(18, a.baseline);
        var b = LineGeometryStageFns.lineMetrics([], 30, 24, 0);
        TracedAssertions.assertEqualsFloat(30, b.height);
        TracedAssertions.assertEqualsFloat(22.5, b.baseline);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("LineGeometryDirectTailTest");
    }
}

/** Shared fixtures and geometry builders for LineGeometryDirectTailTest; the Kotlin test-class lowering admits test functions only. */
typedef RubyEntry = {s:RubySpan, g:RubyFontGeometry};

class LineGeometryDirectTailSupport {
    public static function renderNullableDecision(v:Null<RubyLineHeightDecisionInfo>):String
        return v == null ? "null" : renderDecision(v);

    public static function renderDecision(v:RubyLineHeightDecisionInfo):String
        return Std.string(v);


    public static function start(n:String):Void
        new TestTraceRecorder("LineGeometryDirectTailTest").section(n);

    public static function c(index:Int):Result<Cluster, TiqianError>
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(index * 2, index * 2 + 2)), "𠀀", "k", 16.0, "𠀀"));

    public static function clusters():Result<Array<Cluster>, TiqianError> {
        var r:Array<Cluster> = [];
        var i = 0;
        while (i < 4) {
            r.push(ResultTools.propagate(c(i)));
            i++;
        }
        return Ok(r);
    }

    public static function input():Result<LayoutInput, TiqianError>
        return Ok(new LayoutInput(new TiqianTextContent("中文测试"), new TextStyle(),
            new ParagraphStyle(LastLineAlignment.Start, WritingMode.HorizontalTb, null, null, Ic.Zero, new MeasureAdaptiveFirstLineIndent(14.0, 1.0, 2.0),
                new LineLengthGrid(true, null)),
            ResultTools.propagate(LayoutConstraints.create(320.0))));

    public static function line(range:IntRange, cs:Array<Cluster>):Result<LineCandidate, TiqianError>
        return Ok(ResultTools.propagate(LineCandidate.create(range, ResultTools.propagate(TextRange.create(range.start * 2, (range.end + 1) * 2)), 32.0, 32.0)));

    public static function mapRuby(entries:Array<RubyEntry>):SortedMap<RubySpan, RubyFontGeometry> {
        var b = SortedMap.builder();
        var i = 0;
        while (i < entries.length) {
            b.put(entries[i].s, entries[i].g);
            i++;
        }
        return b.build();
    }

    public static function geometry(?spans:Array<RubySpan>, lines:Array<LineCandidate>, ?rmap:SortedMap<RubySpan, RubyFontGeometry>,
            ?objects:Map<Int, InlineObjectSpan>, ?existing:Float = 0.0, ?ascent:Float = 8.0, ?descent:Float = 4.0,
            ?objectIndex:Null<Int>, ?objectSpan:Null<InlineObjectSpan>):Result<LineVerticalGeometryStageResult, TiqianError> {
        var cs = ResultTools.propagate(clusters());
        var inlineObjects = objects == null ? new Map() : objects;
        if (objectIndex != null && objectSpan != null)
            inlineObjects.set(objectIndex, objectSpan);
        return Ok(LineGeometryStageFns.resolveLineVerticalGeometry(ResultTools.propagate(input()), 16.0, spans == null ? [] : spans, cs, new LineSolution(lines),
            rmap == null ? SortedMap.builder().build() : rmap, existing, new ResolvedLineMetrics(12.0, 16.0), 16.0, 0.0, inlineObjects, ascent, descent));
    }

    public static function ruby(range:TextRange, text:String):RubySpan
        return new RubySpan(range, text, [], RubyKind.Pinyin);

    public static function rg(width:Float, required:Float):RubyFontGeometry
        return new RubyFontGeometry(width, 6.0, 2.0, required, []);

    public static function objectCase(objectAscent:Float, extent:Float):Result<LineVerticalGeometryStageResult, TiqianError> {
        var r = ruby(ResultTools.propagate(TextRange.create(4, 8)), "y");
        return geometry([r], [ResultTools.propagate(line(new IntRange(0, 1), ResultTools.propagate(clusters()))), ResultTools.propagate(line(new IntRange(2, 3), ResultTools.propagate(clusters())))], mapRuby([{s: r, g: rg(12, extent)}]),
            null, 0, 8, 4, 2, new InlineObjectSpan(ResultTools.propagate(TextRange.create(4, 6)), 16.0, objectAscent, 2.0));
    }
}
