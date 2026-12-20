package org.tiqian.layout;

import std.ReadOnlyArray;

import org.tiqian.core.Glyph;
import org.tiqian.core.AccurateSum;
import org.tiqian.core.InlineObjectDecisionInfo;
import org.tiqian.core.DecorationDecisionInfo;
import org.tiqian.core.DecorationSegmentInfo;
import org.tiqian.core.RubyDecisionInfo;
import org.tiqian.core.RubySpan;
import org.tiqian.core.BopomofoDecisionInfo;
import org.tiqian.core.DecorationSpan;
import org.tiqian.core.DecorationKind;
import org.tiqian.core.IntRange;
import org.tiqian.core.LineBox;
import org.tiqian.core.Cluster;
import org.tiqian.core.TextRange;
import org.tiqian.core.ClusterGeometryDecisionInfo;
import org.tiqian.core.AutoSpaceDecisionInfo;
import org.tiqian.font.FontRole;
import org.tiqian.layout.LineGeometryStage.ClusterMetricDecision;
import org.tiqian.layout.LineBreakPlanningStage;
import org.tiqian.core.TextStyle;
import org.tiqian.core.Rect;
import org.tiqian.core.RubyKind;
import org.tiqian.core.BopomofoGlyphRole;
import org.tiqian.core.BopomofoGlyphPlacement;
import org.tiqian.clreq.BopomofoParser;
import org.tiqian.clreq.BopomofoTone;
import org.tiqian.clreq.BopomofoReading;
import org.tiqian.font.FontPolicy.FontRequest;
import org.tiqian.font.FontPolicy.FontDecision;
import org.tiqian.shaping.UnicodeShapingScript;
import org.tiqian.shaping.TextShaper.ShapingResult;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import std.SortedMap;
import std.SortedSet;
import std.ReadOnlyArray;

/*
 * Partial port: only RubyFontGeometry (Kotlin AnnotationGeometryStage.kt:790) is
 * translated so far because LineGeometryStage.kt:254/:273 consumes it. The rest
 * of AnnotationGeometryStage.kt lands in a later lane and must extend this file.
 */
@:dataClass class RubyFontGeometry {
    public final width:Float;
    public final ascent:Float;
    public final descent:Float;
    public final requiredExtent:Float;
    public final glyphs:Array<Glyph>;

    public function new(width:Float, ascent:Float, descent:Float, requiredExtent:Float, glyphs:Array<Glyph>) {
        this.width = width;
        this.ascent = ascent;
        this.descent = descent;
        this.requiredExtent = requiredExtent;
        this.glyphs = glyphs;
    }
}

@:dataClass class AnnotationGeometryStageResult {
    public final inlineObjectDecisions:Array<InlineObjectDecisionInfo>;
    public final decorationDecisions:Array<DecorationDecisionInfo>;
    public final decorationSegments:Array<DecorationSegmentInfo>;
    public final rubyDecisions:Array<RubyDecisionInfo>;
    public final bopomofoDecisions:Array<BopomofoDecisionInfo>;

    public function new(inlineObjectDecisions:Array<InlineObjectDecisionInfo>, decorationDecisions:Array<DecorationDecisionInfo>,
            decorationSegments:Array<DecorationSegmentInfo>, rubyDecisions:Array<RubyDecisionInfo>, bopomofoDecisions:Array<BopomofoDecisionInfo>) {
        this.inlineObjectDecisions = inlineObjectDecisions;
        this.decorationDecisions = decorationDecisions;
        this.decorationSegments = decorationSegments;
        this.rubyDecisions = rubyDecisions;
        this.bopomofoDecisions = bopomofoDecisions;
    }
}

class IndexedDecorationSegment {
    public final index:Int;
    public final seg:DecorationSegmentInfo;

    public function new(index:Int, seg:DecorationSegmentInfo) {
        this.index = index;
        this.seg = seg;
    }
}

class AnnotationGeometryStage {
    public static inline final EMPHASIS_DOT_DIAMETER_EM:Float = 0.19;
    public static inline final BOPOMOFO_ANNOTATION_FONT_EM:Float = 0.3;
    public static inline final BOPOMOFO_SYMBOL_BASELINE_FACTOR:Float = 0.88;
    public static inline final MOURNING_FRAME_FACE_ASCENT_EM:Float = 0.88;
    public static inline final MOURNING_FRAME_FACE_DESCENT_EM:Float = 0.12;
    public static inline final INTERLINEAR_LINE_Y_EM:Float = 0.18;
    public static inline final BOOK_TITLE_WAVE_LINE_Y_EM:Float = 0.24;
    public static inline final ADJACENT_LINE_SHORTEN_EM:Float = 0.0625;
    public static inline final ADJACENT_LINE_EPSILON:Float = 0.01;

    /**
     * Named heuristic: `EmphasisDotOnHanText` (ADR 0018, CLREQ 着重号).
     *
     * Resolves decoration spans into per-cluster dot anchors AFTER all
     * geometry is final — decorations never feed back into metrics, breaks
     * or justification. Per CLREQ, only Han text carries a dot: punctuation
     * inside the span is skipped (`clreq-no-dot-on-punctuation`), and
     * non-Han clusters are skipped (`no-dot-on-non-han`; western emphasis is
     * italics instead — `BilingualEmphasisWesternItalic`, applied at shaping).
     *
     * Anchor = the point the dot INK CENTRE must land on: x is the glyph
     * centre (final position minus the trailing justification delta); y starts
     * at the annotated cluster's real ideographic-face bottom, then adds
     * `ParagraphStyle.emphasisDotGapEm·clusterEm + dotRadius`. This
     * `ExplicitEmphasisDotGap` is independent of line height and stays correct
     * for mixed font sizes and explicit baseline shifts. [dotDiameter] is final
     * paint geometry: renderers draw it exactly and apply no hidden scaling.
     */
    public static function computeDecorationDecisions(decorations:ReadOnlyArray<DecorationSpan>, lineRanges:Array<IntRange>, lineBoxes:Array<LineBox>,
            finalClusters:Array<Cluster>, clusterRoles:Array<FontRole>, justifyDeltaByCluster:SortedMap<Int, Float>,
            rubySpreadByCluster:SortedMap<Int, Float>, metricDecisions:ReadOnlyArray<ClusterMetricDecision>, fontSize:Float,
            emphasisDotGapEm:Float):Array<DecorationDecisionInfo> {
        if (decorations.length == 0)
            return [];

        final decisions = new Array<DecorationDecisionInfo>();
        for (si in 0...decorations.length) {
            final span = decorations[si];
            if (span.kind != DecorationKind.Emphasis)
                continue;
            for (lineIndex in 0...lineRanges.length) {
                final clusterRange = lineRanges[lineIndex];
                var x = lineBoxes[lineIndex].indent;
                for (idx in clusterRange.start...clusterRange.end + 1) {
                    final cluster = finalClusters[idx];
                    final coveredBySpan = cluster.range.start >= span.range.start && cluster.range.end <= span.range.end;
                    if (coveredBySpan) {
                        final role = clusterRoles[idx];
                        final applied = role == FontRole.CjkText;
                        // Centre on the base BODY: drop the trailing justify stretch AND
                        // the 注音 column reservation (着重号 belongs under 基文, not 基文+注音).
                        final justifyDeltaEntry = justifyDeltaByCluster.get(idx);
                        final justifyDelta:Float = justifyDeltaEntry == null ? 0.0 : justifyDeltaEntry;
                        final rubySpreadEntry = rubySpreadByCluster.get(idx);
                        final rubySpread:Float = rubySpreadEntry == null ? 0.0 : rubySpreadEntry;
                        final glyphAdvance = cluster.advance - justifyDelta - rubySpread;
                        var metric:Null<ClusterMetricDecision> = null;
                        for (mi in 0...metricDecisions.length) {
                            final m = metricDecisions[mi];
                            if (cluster.range.start >= m.range.start && cluster.range.end <= m.range.end) {
                                metric = m;
                                break;
                            }
                        }
                        final clusterEm = (metric != null && metric.request != null) ? metric.request.fontSize : fontSize;
                        final faceDescent = (metric != null && metric.layoutMetrics != null) ? metric.layoutMetrics.descent : clusterEm * LineBreakPlanningStage.CJK_FACE_DESCENT_FALLBACK_EM;
                        final candidateDotDiameter = clusterEm * EMPHASIS_DOT_DIAMETER_EM;
                        final dotDiameter = applied ? candidateDotDiameter : 0.0;
                        final reason = if (applied) {
                            "EmphasisDotOnHanText";
                        } else if (role == FontRole.CjkPunctuation) {
                            "clreq-no-dot-on-punctuation";
                        } else {
                            "no-dot-on-non-han";
                        };
                        decisions.push(new DecorationDecisionInfo(cluster.range, cluster.text, Std.string(span.kind), applied, reason, x + glyphAdvance / 2.0,
                            lineBoxes[lineIndex].baseline
                                + cluster.baselineShift
                                + faceDescent
                                + clusterEm * emphasisDotGapEm
                                + candidateDotDiameter / 2.0,
                            dotDiameter));
                    }
                    x += cluster.advance;
                }
            }
        }
        return decisions;
    }

    /**
     * `AdjacentInterlinearLineShortening` (CLREQ 行间标点通则): adjacent
     * 专名号/书名号 marks shorten their ADJACENT sides only, so two
     * annotated items read as two — the outer sides keep the text's outer
     * frame. Each adjacent edge pulls back 1/16 em (the visible gap is
     * 1/8 em, within the ≤1/8 em-per-side cap).
     */
    public static function shortenAdjacentInterlinearLines(segments:Array<DecorationSegmentInfo>, fontSize:Float):Array<DecorationSegmentInfo> {
        final properNounName = Std.string(DecorationKind.ProperNoun);
        final bookTitleName = Std.string(DecorationKind.BookTitle);
        final result = segments.copy();
        // The groups are assembled completely before the builder sees them.
        // Reading a group back out of the builder and pushing into it only
        // works where a table value is a shared reference; the Rust builder
        // returns an owned clone of the stored value (stdlib/07), so that
        // push would be lost and every line would come back empty.
        final byLineBuilder = SortedMap.builder();
        final lineKeys:Array<Int> = [];
        final lineGroups:Array<Array<IndexedDecorationSegment>> = [];
        for (i in 0...result.length) {
            final seg = result[i];
            if (seg.kind == properNounName || seg.kind == bookTitleName) {
                var slot = -1;
                var k = 0;
                while (k < lineKeys.length) {
                    if (lineKeys[k] == seg.lineIndex) {
                        slot = k;
                        break;
                    }
                    k++;
                }
                if (slot < 0) {
                    lineKeys.push(seg.lineIndex);
                    lineGroups.push(new Array<IndexedDecorationSegment>());
                    slot = lineKeys.length - 1;
                }
                lineGroups[slot].push(new IndexedDecorationSegment(i, seg));
            }
        }
        for (k in 0...lineKeys.length)
            byLineBuilder.put(lineKeys[k], lineGroups[k]);
        final byLine = byLineBuilder.build();
        for (k in 0...byLine.size()) {
            final entries = byLine.valueAt(k);
            for (p in 1...entries.length) {
                final key = entries[p];
                var q = p - 1;
                while (q >= 0 && entries[q].seg.left > key.seg.left) {
                    entries[q + 1] = entries[q];
                    q--;
                }
                entries[q + 1] = key;
            }
            var i = 0;
            while (i < entries.length - 1) {
                final a = entries[i];
                final b = entries[i + 1];
                if (b.seg.left - a.seg.right <= ADJACENT_LINE_EPSILON * fontSize) {
                    final pullback = fontSize * ADJACENT_LINE_SHORTEN_EM;
                    final curA = result[a.index];
                    result[a.index] = new DecorationSegmentInfo(curA.sourceRange, curA.kind, curA.lineIndex, curA.left, curA.top, curA.right - pullback,
                        curA.bottom, curA.openStart, curA.openEnd, curA.reason + ";AdjacentInterlinearLineShortening");
                    final curB = result[b.index];
                    result[b.index] = new DecorationSegmentInfo(curB.sourceRange, curB.kind, curB.lineIndex, curB.left + pullback, curB.top, curB.right,
                        curB.bottom, curB.openStart, curB.openEnd, curB.reason + ";AdjacentInterlinearLineShortening");
                }
                i++;
            }
        }
        return result;
    }

    /**
     * 示亡号 frame geometry (ADR 0018). One rectangle per line the span
     * touches. Vertical bounds are the conventional CJK CHARACTER FACE
     * (字面): `baseline - 0.88em .. baseline + 0.12em`, hugging the face
     * with NO margin. Neither layout em box (artificial 0.5/0.5 split that
     * real ink overflows), nor raw line metrics (include inter-line air),
     * nor per-glyph ink (varies with glyph shape — `一` would collapse the
     * frame and break uniformity across a name list) describe the face;
     * the 0.88/0.12 split encodes the standard CJK design box. Replacing
     * it with font-reported ideographic metrics (BASE table) is follow-up.
     * `openStart`/`openEnd` mark continuation edges when the span had to
     * split across lines (only when wider than the measure —
     * `MourningSpanKeptUnbroken` otherwise prevents the split at break
     * time).
     */
    public static function computeDecorationSegments(decorations:ReadOnlyArray<DecorationSpan>, lineRanges:Array<IntRange>, lineBoxes:Array<LineBox>,
            finalClusters:Array<Cluster>, justifyDeltaByCluster:SortedMap<Int, Float>, geometryDecisions:Array<ClusterGeometryDecisionInfo>,
            autoSpaceDecisions:Array<AutoSpaceDecisionInfo>, autoSpaceGapPx:Float, fontSize:Float):Array<DecorationSegmentInfo> {
        final boxSpans = new Array<DecorationSpan>();
        for (si in 0...decorations.length) {
            final s = decorations[si];
            if (s.kind == DecorationKind.Mourning || s.kind == DecorationKind.ProperNoun || s.kind == DecorationKind.BookTitle) {
                boxSpans.push(s);
            }
        }
        if (boxSpans.length == 0)
            return [];
        // The lookups below serve only the box spans, so they are built after the early return.
        final geometryByRangeBuilder = SortedMap.builder();
        for (gi in 0...geometryDecisions.length) {
            final gd = geometryDecisions[gi];
            geometryByRangeBuilder.put(gd.range, gd);
        }
        final geometryByRange:SortedMap<TextRange, ClusterGeometryDecisionInfo> = geometryByRangeBuilder.build();
        final leadingGapRangesBuilder = SortedSet.builder();
        final trailingGapRangesBuilder = SortedSet.builder();
        for (ai in 0...autoSpaceDecisions.length) {
            final ad = autoSpaceDecisions[ai];
            if (ad.side == "leading") {
                leadingGapRangesBuilder.put(ad.clusterRange);
            } else if (ad.side == "trailing") {
                trailingGapRangesBuilder.put(ad.clusterRange);
            }
        }
        final leadingGapRanges:SortedSet<TextRange> = leadingGapRangesBuilder.build();
        final trailingGapRanges:SortedSet<TextRange> = trailingGapRangesBuilder.build();
        // Remaining edge blank to strip off a covered cluster so 行间线 hugs the ink/body
        // (CLREQ 避两侧空白): the autospace gap + the punctuation glue still present
        // (开/闭标点 half-width), mirroring how the renderer positions the glyph.
        final leadingBlank = function(range:TextRange, atLineStart:Bool):Float {
            final g = geometryByRange.get(range);
            final glue = g != null ? (g.leadingGlueNatural - g.leadingGlueConsumed) : 0.0;
            final auto = (leadingGapRanges.has(range) && !atLineStart) ? autoSpaceGapPx : 0.0;
            return glue + auto;
        };
        final trailingBlank = function(range:TextRange, atLineEnd:Bool):Float {
            final g = geometryByRange.get(range);
            final glue = g != null ? (g.trailingGlueNatural - g.trailingGlueConsumed) : 0.0;
            final auto = (trailingGapRanges.has(range) && !atLineEnd) ? autoSpaceGapPx : 0.0;
            return glue + auto;
        };

        final segments = new Array<DecorationSegmentInfo>();
        for (bi in 0...boxSpans.length) {
            final span = boxSpans[bi];
            final spanSegments = new Array<DecorationSegmentInfo>();
            for (lineIndex in 0...lineRanges.length) {
                final clusterRange = lineRanges[lineIndex];
                var x = lineBoxes[lineIndex].indent;
                var left:Null<Float> = null;
                var right:Float = 0.0;
                var segStart:Int = -1;
                var segEnd:Int = -1;
                for (idx in clusterRange.start...clusterRange.end + 1) {
                    final cluster = finalClusters[idx];
                    final covered = cluster.range.start >= span.range.start && cluster.range.end <= span.range.end;
                    if (covered) {
                        if (left == null) {
                            // Start at the first covered cluster's ink/body left: skip the
                            // leading blank (autospace + 开标点 glue), CLREQ 避两侧空白.
                            left = x + leadingBlank(cluster.range, idx == clusterRange.start);
                            segStart = cluster.range.start;
                        }
                        // End at the last covered cluster's ink/body right: drop the
                        // trailing justify stretch AND the trailing blank (autospace +
                        // 闭标点 glue) — 长度与文字外框一致, both sides.
                        final justifyDeltaEntry = justifyDeltaByCluster.get(idx);
                        final justifyDelta:Float = justifyDeltaEntry == null ? 0.0 : justifyDeltaEntry;
                        right = x + cluster.advance - justifyDelta - trailingBlank(cluster.range, idx == clusterRange.end);
                        segEnd = cluster.range.end;
                    }
                    x += cluster.advance;
                }
                if (left == null)
                    continue;
                final leftEdge = left;
                final baseline = lineBoxes[lineIndex].baseline;
                final isLine = span.kind != DecorationKind.Mourning;
                // 行间线贴字：face bottom (+0.12em) plus a hairline of air.
                // At the default 0.1em emphasis gap, dot ink starts at +0.22em,
                // so the +0.18em line remains first.
                // The straight line's centre and the wavy line's upper envelope keep the same
                // visual clearance from the face. A shared centre line made the wave crest rise
                // 0.06em into that clearance and touch the glyphs.
                final lineYEm = (span.kind == DecorationKind.BookTitle) ? BOOK_TITLE_WAVE_LINE_Y_EM : INTERLINEAR_LINE_Y_EM;
                final lineY = baseline + fontSize * lineYEm;
                switch (TextRange.create(segStart, segEnd)) {
                    case Ok(segRange):
                        spanSegments.push(new DecorationSegmentInfo(segRange, Std.string(span.kind), lineIndex, leftEdge,
                            isLine ? lineY : baseline - fontSize * MOURNING_FRAME_FACE_ASCENT_EM, right,
                            isLine ? lineY : baseline + fontSize * MOURNING_FRAME_FACE_DESCENT_EM, segStart > span.range.start, segEnd < span.range.end, ""));
                    case Err(_): false;
                }
            }
            final reason = if (span.kind == DecorationKind.Mourning && spanSegments.length <= 1) {
                "MourningSpanKeptUnbroken";
            } else if (span.kind == DecorationKind.Mourning) {
                "mourning-span-split-across-lines";
            } else {
                "InterlinearLinePerAnnotatedItem";
            };
            for (ssi in 0...spanSegments.length) {
                final seg = spanSegments[ssi];
                segments.push(new DecorationSegmentInfo(seg.sourceRange, seg.kind, seg.lineIndex, seg.left, seg.top, seg.right, seg.bottom, seg.openStart,
                    seg.openEnd, reason));
            }
        }
        return shortenAdjacentInterlinearLines(segments, fontSize);
    }

    /**
     * 行间注 geometry (ruby, ADR 0032): centre each注文 over the x-span of its
     * base clusters on the line they land. `advance` is untouched (注文 overhangs
     * if wider — diagnostic [RubyDecisionInfo.overhang]); the renderer measures
     * the real注文 width and centres on [RubyDecisionInfo.centerX]. Vertical
     * placement seats each annotation's declared Latin descent above the highest
     * annotated base face. It first occupies existing inter-line space; any
     * font-metric deficit was already reflected in the selected line-height mode.
     * A base split across lines yields one decision per line (each over its
     * on-line fragment).
     */
    public static function computeRubyDecisions(rubySpans:Array<RubySpan>, lineRanges:Array<IntRange>, lineBoxes:Array<LineBox>, finalClusters:Array<Cluster>,
            naturalClusters:Array<Cluster>, metricDecisions:ReadOnlyArray<ClusterMetricDecision>, rubyFontGeometryBySpan:SortedMap<RubySpan, RubyFontGeometry>,
            rubyStackGap:Float, fallbackBaseAscent:Float, rubyFontSize:Float, rubyFontWeight:Int, baseLocale:String):Array<RubyDecisionInfo> {
        if (rubySpans.length == 0)
            return [];
        final out = new Array<RubyDecisionInfo>();
        for (ri in 0...rubySpans.length) {
            final ruby = rubySpans[ri];
            final rubyGeometry = rubyFontGeometryBySpan.get(ruby);
            for (lineIndex in 0...lineRanges.length) {
                final clusterRange = lineRanges[lineIndex];
                var x = lineBoxes[lineIndex].indent;
                var hasBaseLeft = false;
                var baseLeft:Float = 0.0;
                var contentWidth:Float = 0.0;
                var baseFaceTop:Float = Math.POSITIVE_INFINITY;
                for (idx in clusterRange.start...clusterRange.end + 1) {
                    final cluster = finalClusters[idx];
                    if (cluster.range.start >= ruby.baseRange.start && cluster.range.end <= ruby.baseRange.end) {
                        if (!hasBaseLeft) {
                            baseLeft = x;
                            hasBaseLeft = true;
                        }
                        // Centre on the base CONTENT (natural width), NOT the 避让-widened
                        // slot — the spread is trailing space the注文 must not centre over.
                        contentWidth += naturalClusters[idx].advance;
                        var metric:Null<ClusterMetricDecision> = null;
                        for (mi in 0...metricDecisions.length) {
                            final m = metricDecisions[mi];
                            if (cluster.range.start >= m.range.start && cluster.range.end <= m.range.end) {
                                metric = m;
                                break;
                            }
                        }
                        final ascent = (metric != null && metric.layoutMetrics != null) ? metric.layoutMetrics.ascent : fallbackBaseAscent;
                        final candidateTop = lineBoxes[lineIndex].baseline + cluster.baselineShift - ascent;
                        if (candidateTop < baseFaceTop) {
                            baseFaceTop = candidateTop;
                        }
                    }
                    x += cluster.advance;
                }
                if (hasBaseLeft) {
                    final rubyWidth = rubyGeometry.width;
                    final fontFamilies = [for (f in 0...ruby.fontFamilies.length) ruby.fontFamilies[f]];
                    out.push(new RubyDecisionInfo(ruby.baseRange, ruby.text, lineIndex, baseLeft + contentWidth / 2.0,
                        baseFaceTop - rubyStackGap - rubyGeometry.descent, rubyFontSize, Math.max(0.0, (rubyWidth - contentWidth) / 2.0), rubyGeometry.ascent,
                        rubyGeometry.descent, rubyWidth, fontFamilies, rubyFontWeight, ruby.locale != null ? ruby.locale : baseLocale, rubyGeometry.glyphs));
                }
            }
        }
        return out;
    }

    /** ㄅㄆㄇ vertical rows [顶,底]份 by symbol count (ADR 0033 表), with/without 轻声. */
    public static function bopomofoSymbolRows(n:Int, neutral:Bool):Array<IntRange> {
        if (n <= 1) {
            return [new IntRange(11, 20)];
        } else if (n == 2) {
            return [new IntRange(6, 15), new IntRange(17, 26)];
        } else {
            if (neutral) {
                return [new IntRange(3, 12), new IntRange(12, 21), new IntRange(21, 30)];
            } else {
                return [new IntRange(2, 11), new IntRange(11, 20), new IntRange(20, 29)];
            }
        }
    }

    public static function bopomofoNeutralRow(n:Int):IntRange {
        if (n == 1) {
            return new IntRange(8, 10);
        } else if (n == 2) {
            return new IntRange(3, 5);
        } else {
            return new IntRange(0, 2);
        }
    }

    public static function bopomofoRegularToneRow(n:Int):IntRange {
        if (n == 1) {
            return new IntRange(9, 14);
        } else if (n == 2) {
            return new IntRange(15, 20);
        } else {
            return new IntRange(18, 23);
        }
    }

    public static function bopomofoRuToneRow(n:Int):IntRange {
        if (n == 1) {
            return new IntRange(16, 21);
        } else if (n == 2) {
            return new IntRange(21, 26);
        } else {
            return new IntRange(24, 29);
        }
    }

    public static function bopomofoToneGlyph(tone:BopomofoTone):String {
        return switch (tone) {
            case Yangping: "ˊ";
            case Shang: "ˇ";
            case Qu: "ˋ";
            case Neutral: "˙";
            case Yinping: "";
            case Ru: "";
        };
    }

    private static function copyFontFamilies(families:ReadOnlyArray<String>):Array<String> {
        final result = new Array<String>();
        for (i in 0...families.length) {
            result.push(families[i]);
        }
        return result;
    }

    private static function bopomofoBox(zoneLeft:Float, boxTop:Float, hUnit:Float, vUnit:Float, leftU:Float, widthU:Float, topU:Int, botU:Int,
            role:BopomofoGlyphRole, text:String):BopomofoGlyphPlacement {
        final bLeft = zoneLeft + leftU * hUnit;
        final bTop = boxTop + topU * vUnit;
        final bWidth = widthU * hUnit;
        final bHeight = (botU - topU) * vUnit;
        return new BopomofoGlyphPlacement(text, bLeft, bTop, bWidth, bHeight, role, [], bLeft, bTop + bHeight, bHeight);
    }

    private static function bopomofoInkBounds(shaped:ShapingResult):Null<Rect> {
        var minLeft:Float = Math.POSITIVE_INFINITY;
        var minTop:Float = Math.POSITIVE_INFINITY;
        var maxRight:Float = Math.NEGATIVE_INFINITY;
        var maxBottom:Float = Math.NEGATIVE_INFINITY;
        var hasBounds = false;
        for (rri in 0...shaped.glyphRuns.length) {
            final run = shaped.glyphRuns[rri];
            for (gi in 0...run.glyphs.length) {
                final glyph = run.glyphs[gi];
                if (glyph.bounds != null) {
                    final bound = glyph.bounds;
                    final l = bound.left + glyph.x;
                    final t = bound.top + glyph.y;
                    final r = bound.right + glyph.x;
                    final b = bound.bottom + glyph.y;
                    if (l < minLeft)
                        minLeft = l;
                    if (t < minTop)
                        minTop = t;
                    if (r > maxRight)
                        maxRight = r;
                    if (b > maxBottom)
                        maxBottom = b;
                    hasBounds = true;
                }
            }
        }
        if (!hasBounds)
            return null;
        return new Rect(minLeft, minTop, maxRight, maxBottom);
    }

    /**
     * The placements of the bopomofo reading `rubyText` in the zone whose left edge is `zoneLeft`
     * and whose box top is `boxTop`. Each placement's text, role and width depend only on the
     * reading and `hUnit`.
     */
    public static function bopomofoPlacements(rubyText:String, zoneLeft:Float, boxTop:Float, hUnit:Float, vUnit:Float):Array<BopomofoGlyphPlacement> {
        final parsed = BopomofoParser.parse(rubyText);
        var n = parsed.symbols.length;
        if (n < 1)
            n = 1;
        else if (n > 3)
            n = 3;
        final neutral = parsed.tone == BopomofoTone.Neutral;
        final placements = new Array<BopomofoGlyphPlacement>();
        if (parsed.tone == BopomofoTone.Neutral) {
            // 轻声在视觉/阅读顺序上都先于注音符号；它仍放在同一个符号列内。
            final row = bopomofoNeutralRow(n);
            placements.push(bopomofoBox(zoneLeft, boxTop, hUnit, vUnit, 1.0, 9.0, row.start, row.end, BopomofoGlyphRole.Neutral, "˙"));
        }
        // ㄅㄆㄇ symbols: 9-份 column at [1,10]份.
        final rows = bopomofoSymbolRows(n, neutral);
        final symCount = parsed.symbols.length < 3 ? parsed.symbols.length : 3;
        for (i in 0...symCount) {
            final sym = parsed.symbols[i];
            final row = rows[i];
            placements.push(bopomofoBox(zoneLeft, boxTop, hUnit, vUnit, 1.0, 9.0, row.start, row.end, BopomofoGlyphRole.Symbol, sym));
        }
        switch (parsed.tone) {
            case Neutral:
                null;
            case Yangping:
                final row = bopomofoRegularToneRow(n);
                placements.push(bopomofoBox(zoneLeft, boxTop, hUnit, vUnit, 10.0, 5.0, row.start, row.end, BopomofoGlyphRole.Tone,
                    bopomofoToneGlyph(parsed.tone)));
            case Shang:
                final row = bopomofoRegularToneRow(n);
                placements.push(bopomofoBox(zoneLeft, boxTop, hUnit, vUnit, 10.0, 5.0, row.start, row.end, BopomofoGlyphRole.Tone,
                    bopomofoToneGlyph(parsed.tone)));
            case Qu:
                final row = bopomofoRegularToneRow(n);
                placements.push(bopomofoBox(zoneLeft, boxTop, hUnit, vUnit, 10.0, 5.0, row.start, row.end, BopomofoGlyphRole.Tone,
                    bopomofoToneGlyph(parsed.tone)));
            case Ru:
                final row = bopomofoRuToneRow(n);
                placements.push(bopomofoBox(zoneLeft, boxTop, hUnit, vUnit, 10.0, 5.0, row.start, row.end, BopomofoGlyphRole.Tone,
                    bopomofoToneGlyph(parsed.tone)));
            case Yinping:
                null;
        }
        return placements;
    }

    /**
     * The shaped glyphs of every bopomofo placement, per ruby span in `rubySpans` order and per
     * placement in `bopomofoPlacements` order. Shaping reads each placement's text, role and width,
     * the paragraph font size and the span's fonts, locale and weight; none of them depends on the
     * line or the measure, so `LineAdjustmentStage.resolveAnnotationGeometry` keeps the result in
     * `WidthIndependentLayoutMemo.bopomofoShapes` instead of shaping again on every layout.
     */
    public static function shapeBopomofoPlacements(engine:ExplainableStubParagraphLayoutEngine, rubySpans:Array<RubySpan>, fontSize:Float,
            bopomofoFontWeightAt:Int->Int, baseTextStyle:TextStyle):Array<Array<BopomofoPlacementShape>> {
        final hUnit = fontSize / 30.0;
        final out = new Array<Array<BopomofoPlacementShape>>();
        for (ri in 0...rubySpans.length) {
            final ruby = rubySpans[ri];
            final rubyLocale = ruby.locale != null ? ruby.locale : baseTextStyle.locale;
            final placements = bopomofoPlacements(ruby.text, 0.0, 0.0, hUnit, 0.0);
            final placementWeight = bopomofoFontWeightAt(ruby.baseRange.start);
            final rubyShapes = new Array<BopomofoPlacementShape>();
            for (pi in 0...placements.length) {
                final placement = placements[pi];
                var replayFontSize:Float = 0.0;
                switch (placement.role) {
                    case Neutral:
                        replayFontSize = placement.width;
                    case Symbol:
                        replayFontSize = fontSize * BOPOMOFO_ANNOTATION_FONT_EM;
                    case Tone:
                        replayFontSize = fontSize * BOPOMOFO_ANNOTATION_FONT_EM;
                }
                // BopomofoToneSharedAnnotationEmSizing: keep the previously verified
                // annotation size; the 5×5 tone slot only supplies the centre target.
                var range:Null<TextRange> = null;
                switch (TextRange.create(0, placement.text.length)) {
                    case Ok(r): range = r;
                    case Err(_): range = null;
                }
                if (range == null)
                    continue;
                final preferredFamilies:Array<String> = copyFontFamilies(ruby.fontFamilies);
                final decision = engine.fallbackResolver.resolve(placement.text, range,
                    new FontRequest(preferredFamilies, rubyLocale, FontRole.CjkText));
                final styled:TextStyle = new TextStyle(preferredFamilies, replayFontSize, rubyLocale, placementWeight, false,
                    baseTextStyle.baselineShift, baseTextStyle.inlineAttachment);
                var shaped:Null<ShapingResult> = null;
                switch (engine.textShaper.shape(UnicodeShapingScript.input(placement.text, range, styled, decision, placement.text, ["vert=1"]))) {
                    case Ok(s): shaped = s;
                    case Err(_): shaped = null;
                }
                if (shaped == null)
                    continue;
                final glyphs = new Array<Glyph>();
                for (rri in 0...shaped.glyphRuns.length) {
                    final run = shaped.glyphRuns[rri];
                    for (gi in 0...run.glyphs.length) {
                        glyphs.push(run.glyphs[gi]);
                    }
                }
                final advanceTerms:Array<Float> = [];
                for (ci in 0...shaped.clusters.length) {
                    advanceTerms.push(shaped.clusters[ci].advance);
                }
                final advance:Float = AccurateSum.of(advanceTerms);
                final ink = bopomofoInkBounds(shaped);
                rubyShapes.push(new BopomofoPlacementShape(replayFontSize, glyphs, advance, ink));
            }
            out.push(rubyShapes);
        }
        return out;
    }

    /**
     * 注音 geometry (ADR 0033): for each Bopomofo span, lay the ㄅㄆㄇ symbols (9×9 份)
     * and the 调号 (5×5 份 / 轻声) in the base's right-side 15-份 zone, mapping the
     * 30-份 grid onto the base 字身框 (typo box). `BopomofoParser` derives the tone.
     */
    public static function computeBopomofoDecisions(rubySpans:Array<RubySpan>, lineRanges:Array<IntRange>,
            lineBoxes:Array<LineBox>, finalClusters:Array<Cluster>, naturalClusters:Array<Cluster>, baseAscent:Float, baseDescent:Float, fontSize:Float,
            bopomofoFontWeightAt:Int->Int, baseTextStyle:TextStyle, shapes:Array<Array<BopomofoPlacementShape>>):Array<BopomofoDecisionInfo> {
        if (rubySpans.length == 0)
            return [];
        final hUnit = fontSize / 30.0;
        final vUnit = (baseAscent + baseDescent) / 30.0;
        final out = new Array<BopomofoDecisionInfo>();
        for (ri in 0...rubySpans.length) {
            final ruby = rubySpans[ri];
            final rubyShapes = shapes[ri];
            final rubyLocale = ruby.locale != null ? ruby.locale : baseTextStyle.locale;
            for (lineIndex in 0...lineRanges.length) {
                final clusterRange = lineRanges[lineIndex];
                var x = lineBoxes[lineIndex].indent;
                var hasContentLeft = false;
                var contentLeft:Float = 0.0;
                var contentWidth:Float = 0.0;
                for (idx in clusterRange.start...clusterRange.end + 1) {
                    final cluster = finalClusters[idx];
                    if (cluster.range.start >= ruby.baseRange.start && cluster.range.end <= ruby.baseRange.end) {
                        if (!hasContentLeft) {
                            contentLeft = x;
                            hasContentLeft = true;
                        }
                        contentWidth += naturalClusters[idx].advance;
                    }
                    x += cluster.advance;
                }
                if (!hasContentLeft)
                    continue;
                final zoneLeft = contentLeft + contentWidth; // 注音 zone = right of base content
                final boxTop = lineBoxes[lineIndex].baseline - baseAscent;
                final placements = bopomofoPlacements(ruby.text, zoneLeft, boxTop, hUnit, vUnit);
                if (placements.length > 0) {
                    final replayPlacements = new Array<BopomofoGlyphPlacement>();
                    for (pi in 0...placements.length) {
                        final placement = placements[pi];
                        final shape = rubyShapes[pi];
                        final replayFontSize = shape.replayFontSize;
                        final glyphs = shape.glyphs;
                        final advance = shape.advance;
                        final ink = shape.ink;
                        // Skia/Android/web replay this horizontal-baseline origin directly:
                        // the ㄅㄆㄇ symbol centres by its advance and sits on the 字身框
                        // baseline. Core Text draws a real vertical run, so its renderer derives
                        // its own top-centre origin from the box instead of replaying these.
                        var drawX:Float = 0.0;
                        switch (placement.role) {
                            case Symbol:
                                drawX = placement.left + (placement.width - advance) / 2.0;
                            case Neutral:
                                drawX = placement.left + (placement.width - advance) / 2.0;
                            case Tone:
                                final inkLeft = ink != null ? ink.left : 0.0;
                                final inkRight = ink != null ? ink.right : advance;
                                drawX = placement.left + placement.width / 2.0 - (inkLeft + inkRight) / 2.0;
                        }
                        var baselineY:Float = 0.0;
                        switch (placement.role) {
                            case Symbol:
                                baselineY = placement.top + placement.height * BOPOMOFO_SYMBOL_BASELINE_FACTOR;
                            case Neutral:
                                final inkTop = ink != null ? ink.top : 0.0;
                                final inkBottom = ink != null ? ink.bottom : 0.0;
                                baselineY = placement.top + placement.height / 2.0 - (inkTop + inkBottom) / 2.0;
                            case Tone:
                                final inkTop = ink != null ? ink.top : 0.0;
                                final inkBottom = ink != null ? ink.bottom : 0.0;
                                baselineY = placement.top + placement.height / 2.0 - (inkTop + inkBottom) / 2.0;
                        }
                        replayPlacements.push(new BopomofoGlyphPlacement(placement.text, placement.left, placement.top, placement.width, placement.height,
                            placement.role, glyphs, drawX, baselineY, replayFontSize));
                    }
                    final rubyFamilies:Array<String> = copyFontFamilies(ruby.fontFamilies);
                    out.push(new BopomofoDecisionInfo(ruby.baseRange, ruby.text, lineIndex, replayPlacements, rubyFamilies,
                        bopomofoFontWeightAt(ruby.baseRange.start), rubyLocale));
                }
            }
        }
        return out;
    }
}
