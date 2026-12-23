package org.tiqian.layout;
using std.RecordCopy;

import org.tiqian.core.*;
import org.tiqian.clreq.*;
import org.tiqian.linebreak.Hyphenator.NoHyphenator;
import org.tiqian.shaping.TextShaper;
import org.tiqian.shaping.TextShaper.ShapingInput;
import org.tiqian.shaping.TextShaper.ShapingResult;
import org.tiqian.test.trace.*;

import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
import std.Test;
class JustifierEngineTest {
    @:test public static function connectorBoundariesAvoidStretchUnderJustification():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("connectorBoundariesAvoidStretchUnderJustification");
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent("中～文中Example"), null, new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(80)))));
        Test.ok(r.lines.length >= 2);
        var d = r.debug.justificationDecisions[0];
        Test.equals(0.0, d.deficitAfter);
        var a:Array<Int> = [];
        for (x in d.allocations)
            if (x.kind == "CjkInterChar")
                a.push(x.clusterRange.start);
        Test.equals("[2]", Std.string(a));
        Test.equals(16.0, d.allocations[0].delta);
    
        return Ok(true);
    }

    @:test public static function inseparableNumberAndUnitBoundaryAvoidsStretchUnderJustification():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("inseparableNumberAndUnitBoundaryAvoidsStretchUnderJustification");
        var text = "中文50℃中文中文中文Example";
        var nr = ResultTools.propagate(TextRange.create(2, 4));
        var ur = ResultTools.propagate(TextRange.create(4, 5));
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent(text), null, new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)),
                ResultTools.propagate(LayoutConstraints.create(128)))));
        var n:Cluster = null;
        var u:Cluster = null;
        for (c in r.clusters) {
            if (nr.start >= c.range.start && nr.end <= c.range.end)
                n = c;
            if (ur.start >= c.range.start && ur.end <= c.range.end)
                u = c;
        }
        Test.ok(n != u);
        var d = r.debug.justificationDecisions[0];
        var bad = false;
        for (a in d.allocations)
            if (a.clusterRange == n.range && (a.kind == "CjkLatinSpace" || a.kind == "CjkInterChar"))
                bad = true;
        Test.ok(!bad, "50|℃ must stay closed: " + JustifierEngineTestSupport.allocationsText(d.allocations));
        Test.equals(0.0, d.deficitAfter);
    
        return Ok(true);
    }

    @:test public static function lastLineAlignmentPositionsTheLastLineViaIndent():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("lastLineAlignmentPositionsTheLastLineViaIndent");
        function l(a:LastLineAlignment):Result<LayoutResult, TiqianError>
            return Ok(ResultTools.propagate(JustifierEngineTestSupport.engine()
                .layout(new LayoutInput(new TiqianTextContent("中文中文中文中文中"), null,
                    new ParagraphStyle(a, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), ResultTools.propagate(LayoutConstraints.create(100))))));
        var s = ResultTools.propagate(l(LastLineAlignment.Start));
        Test.equals(100.0, s.lines[0].visualWidth);
        Test.equals(0.0, s.lines[1].indent);
        var c = ResultTools.propagate(l(LastLineAlignment.Center));
        Test.equals(26.0, c.lines[1].indent);
        Test.equals(0.0, c.lines[0].indent);
        var x = ResultTools.propagate(l(LastLineAlignment.End));
        Test.equals(52.0, x.lines[1].indent);
    
        return Ok(true);
    }

    @:test public static function mandatoryBreakLinesTakeLastLineAlignment():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("mandatoryBreakLinesTakeLastLineAlignment");
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent("中文中\n中文中文中文中"), null,
                new ParagraphStyle(LastLineAlignment.Center, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), ResultTools.propagate(LayoutConstraints.create(100)))));
        Test.equals(3.0, r.lines.length);
        Test.equals(26.0, r.lines[0].indent);
        Test.equals(0.0, r.lines[1].indent);
        Test.equals(42.0, r.lines[2].indent);
    
        return Ok(true);
    }

    @:test public static function lastLineIsNeverJustified():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("lastLineIsNeverJustified");
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent("中文中"), null, new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(80)))));
        Test.equals(48.0, r.lines[0].adjustedWidth);
        Test.equals(48.0, r.lines[0].visualWidth);
        Test.equals(0, r.debug.justificationDecisions.length);
    
        return Ok(true);
    }

    @:test public static function latinGlyphPositionsSurviveAutospaceAndJustification():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("latinGlyphPositionsSurviveAutospaceAndJustification");
        var r = ResultTools.propagate(JustifierEngineTestSupport.positioned()
            .layout(new LayoutInput(new TiqianTextContent("中AV中文"), null,
                new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), ResultTools.propagate(LayoutConstraints.create(52)))));
        var c:Cluster = null;
        for (x in r.clusters)
            if (x.text == "AV")
                c = x;
        Test.ok(c.advance > 10, "autospace/justification should widen the cluster as trailing layout space: " + Std.string(c));
        var ok = false;
        for (di in 0...r.debug.justificationDecisions.length) {
            var d = r.debug.justificationDecisions[di];
            for (ai in 0...d.allocations.length) {
                var al = d.allocations[ai];
                if (al.clusterRange == c.range && al.kind == "CjkLatinSpace")
                    ok = true;
            }
        }
        Test.ok(ok, "the test must exercise a justify delta on the Latin cluster");
        var xs:Array<Float> = [];
        var adv:Array<Float> = [];
        for (ri in 0...r.glyphRuns.length) {
            var run = r.glyphRuns[ri];
            for (gi in 0...run.glyphs.length) {
                var g = run.glyphs[gi];
                if (g.clusterRange == c.range) {
                    xs.push(g.x);
                    adv.push(g.advance);
                }
            }
        }
        Test.equals(2, xs.length);
        Test.equalsFloat(0.0, xs[0], 0.001);
        Test.equalsFloat(5.0, xs[1], 0.001);
        Test.equals(2, adv.length);
        Test.equalsFloat(5.0, adv[0], 0.001);
        Test.equalsFloat(5.0, adv[1], 0.001);
    
        return Ok(true);
    }

    @:test public static function justifiesNonLastLineUsingCjkInterCharGapsAsLastResort():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("justifiesNonLastLineUsingCjkInterCharGapsAsLastResort");
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent("中文中文中文"), null, new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(80)))));
        Test.equals(2, r.lines.length);
        Test.equals(80.0, r.lines[0].adjustedWidth);
        Test.equals(80.0, r.lines[0].visualWidth);
        Test.equals(16.0, r.lines[1].adjustedWidth);
        Test.equals(16.0, r.lines[1].visualWidth);
        Test.equals(0, r.debug.justificationDecisions.length);
    
        return Ok(true);
    }

    @:test public static function usesPunctuationGlueFirstWhenDeficitMatchesCompression():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("usesPunctuationGlueFirstWhenDeficitMatchesCompression");
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent("中，。文"), null, new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(64)))));
        Test.equals(1, r.lines.length);
        Test.equals(0, r.debug.justificationDecisions.length);
    
        return Ok(true);
    }

    @:test public static function justifyDistributesDeficitAcrossPriorityChain():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("justifyDistributesDeficitAcrossPriorityChain");
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent("中」。文中文中文中"), null, new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(80)))));
        Test.ok(r.lines.length >= 2);
        var d = r.debug.justificationDecisions[0];
        Test.equals(8.0, d.deficitBefore);
        Test.equals(0.0, d.deficitAfter);
        Test.equals(4, d.allocations.length);
        var kinds = true;
        var deltas = true;
        for (a in d.allocations) {
            if (a.kind != "CjkInterChar")
                kinds = false;
            if (a.delta != 2)
                deltas = false;
        }
        Test.ok(kinds);
        Test.ok(deltas);
        var starts:Array<Int> = [];
        for (a in d.allocations)
            starts.push(a.clusterRange.start);
        Test.equals([0, 1, 2, 3], starts);
        Test.equals(80.0, r.lines[0].visualWidth);
        var g:ClusterGeometryDecisionInfo = null;
        for (x in r.debug.geometryDecisions)
            if (x.sourceText == "」")
                g = x;
        Test.equals(8.0, g.trailingGlueConsumed);
        Test.equals(2.0, g.justificationDelta);
        Test.equals(10.0, g.resolvedAdvance);
    
        return Ok(true);
    }

    @:test public static function cjkInterCharActsAsLastResortWhenPunctGlueExhausted():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("cjkInterCharActsAsLastResortWhenPunctGlueExhausted");
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent("中文中文中文中文中文中文"), null,
                new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), ResultTools.propagate(LayoutConstraints.create(100)))));
        Test.equals(2, r.lines.length);
        var d = r.debug.justificationDecisions[0];
        Test.equals(4.0, d.deficitBefore);
        Test.equals(0.0, d.deficitAfter);
        var kinds = true;
        for (a in d.allocations)
            if (a.kind != "CjkInterChar")
                kinds = false;
        Test.ok(kinds);
        Test.equals(5, d.allocations.length);
        for (a in d.allocations)
            Test.equals(.8, a.delta);
        Test.equals(100.0, r.lines[0].visualWidth);
    
        return Ok(true);
    }

    @:test public static function uniformTrackingIncludesBracketInnerSides():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("uniformTrackingIncludesBracketInnerSides");
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent("中（中文）文中文中文中"), null,
                new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), ResultTools.propagate(LayoutConstraints.create(100)))));
        Test.equals(2, r.lines.length);
        var d = r.debug.justificationDecisions[0];
        Test.equals(0.0, d.deficitAfter);
        var starts:Array<Int> = [];
        for (a in d.allocations)
            starts.push(a.clusterRange.start);
        Test.equals([0, 1, 2, 3, 4], starts);
        var kinds = true;
        for (a in d.allocations)
            if (a.kind != "CjkInterChar")
                kinds = false;
        Test.ok(kinds);
        for (a in d.allocations)
            Test.equalsFloat(.8, a.delta, .01);
    
        return Ok(true);
    }

    @:test public static function bracketWesternInteriorStretchesInTierThreeNotTierTwo():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("bracketWesternInteriorStretchesInTierThreeNotTierTwo");
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent("中文（Hello）中文中文"), null,
                new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), ResultTools.propagate(LayoutConstraints.create(170)))));
        Test.equals(2, r.lines.length);
        var d = r.debug.justificationDecisions[0];
        var latin = false;
        var left = false;
        var right = false;
        for (a in d.allocations) {
            if (a.kind == "CjkLatinSpace")
                latin = true;
            if (a.kind == "CjkInterChar" && a.clusterRange.start == 2)
                left = true;
            if (a.kind == "CjkInterChar" && a.clusterRange.start == 3)
                right = true;
        }
        Test.ok(!latin);
        Test.ok(left);
        Test.ok(right);
    
        return Ok(true);
    }

    @:test public static function dashBoundariesDoNotReceiveUniformTracking():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("dashBoundariesDoNotReceiveUniformTracking");
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent("在所谓中文语境下——不如说中文"), null,
                new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), ResultTools.propagate(LayoutConstraints.create(180)))));
        Test.ok(r.lines.length >= 2);
        var dash:Cluster = null;
        for (c in r.clusters)
            if (c.text == "——")
                dash = c;
        var before:Cluster = null;
        for (i in 1...r.clusters.length)
            if (r.clusters[i].range == dash.range)
                before = r.clusters[i - 1];
        var d = r.debug.justificationDecisions[0];
        var badBefore = false;
        var badAfter = false;
        for (a in d.allocations) {
            if (a.kind == "CjkInterChar" && a.clusterRange == before.range)
                badBefore = true;
            if (a.kind == "CjkInterChar" && a.clusterRange == dash.range)
                badAfter = true;
        }
        Test.ok(!badBefore, "boundary before dash must stay closed: " + JustifierEngineTestSupport.allocationsText(d.allocations));
        Test.ok(!badAfter, "boundary after dash must stay closed: " + JustifierEngineTestSupport.allocationsText(d.allocations));
    
        return Ok(true);
    }

    @:test public static function typedSinoWesternSpacesStretchInTierTwo():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("typedSinoWesternSpacesStretchInTierTwo");
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent("中文 Hello 中文中文中文"), null, new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(180)))));
        Test.ok(r.lines.length >= 2);
        var d = r.debug.justificationDecisions[0];
        var a:Array<JustificationAllocationInfo> = [];
        for (x in d.allocations)
            if (x.kind == "CjkLatinSpace")
                a.push(x);
        Test.equals(2, a.length);
        var spaced = true;
        for (ai in 0...a.length) {
            var x = a[ai];
            var c:Cluster = null;
            for (yi in 0...r.clusters.length) {
                var y = r.clusters[yi];
                if (y.range.start == x.clusterRange.start)
                    c = y;
            }
            if (c.text != " ")
                spaced = false;
        }
        Test.ok(spaced, "every 中西 stretch lands on a typed space cluster, not a boundary");
        Test.ok(a[0].delta == a[1].delta, "同时、同等量");
    
        return Ok(true);
    }

    @:test public static function punctuationToWesternBoundaryStretchesInTierThree():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("punctuationToWesternBoundaryStretchesInTierThree");
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent("你好「World」你好你好你"), null,
                new ParagraphStyle(null, null, null, Ic.Zero, null, null, new LineLengthGrid(false)), ResultTools.propagate(LayoutConstraints.create(140)))));
        var ok = false;
        for (ai in 0...r.debug.justificationDecisions[0].allocations.length) {
            var al = r.debug.justificationDecisions[0].allocations[ai];
            var c:Cluster = null;
            for (xi in 0...r.clusters.length) {
                var x = r.clusters[xi];
                if (x.range.start == al.clusterRange.start)
                    c = x;
            }
            if (al.kind == "CjkInterChar" && c.text == "「")
                ok = true;
        }
        Test.ok(ok, "标点↔西文 boundary must stretch in tier ③");
    
        return Ok(true);
    }

    @:test public static function lineEdgeSinoWesternSpaceStaysCollapsed():Result<Bool, TiqianError> {
        var t = JustifierEngineTestSupport.start("lineEdgeSinoWesternSpaceStaysCollapsed");
        var r = ResultTools.propagate(JustifierEngineTestSupport.engine()
            .layout(new LayoutInput(new TiqianTextContent("中文中文 word 中文中"), null, new ParagraphStyle(null, null, null, Ic.Zero), ResultTools.propagate(LayoutConstraints.create(80)))));
        for (i in 0...r.lines.length - 1) {
            var edge:Cluster = null;
            for (c in r.clusters)
                if (c.range.start < r.lines[i].range.end)
                    edge = c;
            if (edge.text == " ")
                Test.equals(0.0, edge.advance, "line-edge sino-western space must stay collapsed");
        }
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("JustifierEngineTest");
    }
}
