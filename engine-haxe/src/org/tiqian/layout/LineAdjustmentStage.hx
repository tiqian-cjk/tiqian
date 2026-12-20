package org.tiqian.layout;

import std.ReadOnlyArray;

using org.tiqian.layout.ProgressiveBreakTierPriority;
using std.Functional;

import org.tiqian.core.AccurateSum;
import org.tiqian.core.LayoutInput;
import org.tiqian.core.LayoutResult;
import org.tiqian.core.Size;
import org.tiqian.core.TextRange;
import org.tiqian.core.IntRange;
import org.tiqian.core.LineBox;
import org.tiqian.core.LineDebugInfo;
import org.tiqian.core.Cluster;
import org.tiqian.core.Glyph;
import org.tiqian.core.GlyphRun;
import org.tiqian.core.LineEndReason;
import org.tiqian.core.LastLineAlignment;
import org.tiqian.core.RubySpan;
import org.tiqian.core.RubyKind;
import org.tiqian.core.InlineObjectSpan;
import org.tiqian.core.LineEdgeTrimDecisionInfo;
import org.tiqian.core.MaxLinesDecisionInfo;
import org.tiqian.core.ContextualKinsokuDecisionInfo;
import org.tiqian.core.InlineObjectDecisionInfo;
import org.tiqian.core.DecorationDecisionInfo;
import org.tiqian.core.DecorationSegmentInfo;
import org.tiqian.core.RubyDecisionInfo;
import org.tiqian.core.BopomofoDecisionInfo;
import org.tiqian.core.ClusterGeometryDecisionInfo;
import org.tiqian.core.AutoSpaceDecisionInfo;
import org.tiqian.clreq.ClreqProfile;
import org.tiqian.clreq.LineEndPunctuationStyle;
import org.tiqian.clreq.PunctuationClass;
import org.tiqian.font.FontRole;
import org.tiqian.font.BaselineClass;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier;
import org.tiqian.layout.ProgressiveBreakDecisions.ShrinkChannel;
import org.tiqian.layout.PunctuationModel.GlueKind;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.layout.LineBreakPlanningStage.ParagraphLayoutPrep;
import org.tiqian.layout.LineBreakPlanningStage.LineBreakPlanningStageResult;
import org.tiqian.layout.LineOptimization.LineSolution;
import org.tiqian.layout.LineOptimization.LineCandidate;
import org.tiqian.layout.LineOptimization.RepairOptions;
import org.tiqian.layout.Justifier.JustificationPlan;
import org.tiqian.layout.AnnotationGeometryStage.RubyFontGeometry;
import org.tiqian.layout.AnnotationGeometryStage.AnnotationGeometryStageResult;
import org.tiqian.layout.LineGeometryStage.ClusterMetricDecision;
import org.tiqian.layout.LineGeometryStage.LineBoxStageResult;
import org.tiqian.layout.LineGeometryStage.LineGeometryStageFns;
import org.tiqian.layout.LayoutDebugAssembly.LayoutRecordStageInput;
import org.tiqian.layout.LayoutDebugAssembly;
import org.tiqian.layout.ParagraphShapingStage;
import org.tiqian.layout.PunctuationGeometryStage;
import org.tiqian.layout.WidthIndependentAnnotationCache.WidthIndependentAnnotationCacheFns;
import std.SortedSet;
import std.SortedMap;

class LineAdjustmentStage {
    private static inline final CURRENT_LINE_TECHNICAL_BODY_STRETCH_LIMIT_EM:Float = 0.0;
    private static inline final TECHNICAL_STRETCH_EPSILON_PX:Float = 0.001;

    private static function repairOptionName(repair:org.tiqian.layout.LineOptimization.RepairOption):String {
        return switch (repair) {
            case PushIn(_, _, _, _, _, _): "PushIn";
            case Hang(_, _, _): "Hang";
            case CarryPrevious(_, _, _, _): "CarryPrevious";
            case CarryNext(_, _, _): "CarryNext";
            case LeaveRagged(_, _, _): "LeaveRagged";
        };
    }

    private static function lineHyphenAdvanceAt(lineIndex:Int, lines:Array<LineCandidate>, hyphenOffsets:SortedSet<Int>, naturalClusters:Array<Cluster>,
            hyphenAdvance:Float):Float {
        if (hyphenOffsets.size() == 0 || lineIndex >= lines.length - 1)
            return 0.0;
        final next = lines[lineIndex + 1];
        if (next.clusterRange.isEmpty)
            return 0.0;
        final nextFirst = next.clusterRange.start;
        return hyphenOffsets.has(naturalClusters[nextFirst].range.start) ? hyphenAdvance : 0.0;
    }

    private static function centerDashInk(glyphs:ReadOnlyArray<Glyph>, cluster:Cluster, atomClass:Null<PunctuationClass>):Null<Array<Glyph>> {
        final isDash = atomClass == null ? false : atomClass == PunctuationClass.Dash;
        if (!isDash) {
            return null;
        }
        if (glyphs.length != 1)
            return null;
        final glyph = glyphs[0];
        final ink = glyph.bounds;
        if (ink == null)
            return null;
        final inset = (cluster.advance - (ink.right - ink.left)) / 2.0 - ink.left;
        if (inset <= 0.5)
            return null;
        var out:Null<Array<Glyph>> = null;
        switch (Glyph.create(glyph.id, glyph.clusterRange, glyph.advance, glyph.x + inset, glyph.y, glyph.renderFontKey, glyph.bounds, glyph.haltAdvance,
            glyph.haltPlacementX)) {
            case Ok(g): out = [g];
            case Err(_): out = null;
        }
        return out;
    }

    private static function buildLineBoxes(input:LayoutInput, lineSolution:LineSolution, trimmedClusters:Array<Cluster>, finalClusters:Array<Cluster>,
            firstLineIndent:Float, blockIndent:Float, measure:Float, gridBodyOffset:Float, lineBaseline:Array<Float>, lineTop:Array<Float>,
            lineBottom:Array<Float>, hyphenOffsets:SortedSet<Int>, naturalClusters:Array<Cluster>, hyphenAdvance:Float, hyphenGlyphs:Array<Glyph>,
            justificationPlans:Array<Null<JustificationPlan>>, recordsDebugInfo:Bool):LineBoxStageResult {
        final laidOutLines = new Array<LineBox>();
        for (lineIndex in 0...lineSolution.lines.length) {
            final lineCandidate = lineSolution.lines[lineIndex];
            // The reference sums these three widths in Double and narrows the
            // finished sum once, so a line of equal binary32 advances reaches its
            // exact total instead of rounding on every step. `sumOfFloat` carries
            // the Double accumulator; a binary32 accumulator would leave
            // 479.999817 where the reference records 480.
            // Each term array is filled by its own loop directly after its declaration, so boring's
            // counted-fill lowering reserves the line length once. The loops count from 0: the Rust
            // target's counted fill at boring 4a87c173 prints `for k in 0..<bound>` and drops a
            // nonzero start (`fillFusion` in `RustExpr.hx`). An empty range counts 0 clusters.
            final firstCluster = lineCandidate.clusterRange.start;
            final lineClusterCount = lineCandidate.clusterRange.isEmpty ? 0 : lineCandidate.clusterRange.end - firstCluster + 1;
            final adjustedTerms = new Array<Float>();
            for (k in 0...lineClusterCount)
                adjustedTerms.push(lineCandidate.hangingClusterIndices.has(firstCluster + k) ? 0.0 : trimmedClusters[firstCluster + k].advance);
            final visualTerms = new Array<Float>();
            for (k in 0...lineClusterCount)
                visualTerms.push(finalClusters[firstCluster + k].advance);
            final adjustedWidth = AccurateSum.of(adjustedTerms);
            final visualWidth = AccurateSum.of(visualTerms);
            final hangingTerms = new Array<Float>();
            for (hIdx in 0...lineCandidate.hangingClusterIndices.size()) {
                hangingTerms.push(finalClusters[lineCandidate.hangingClusterIndices.at(hIdx)].advance);
            }
            final hangingPunctuationAdvance = AccurateSum.of(hangingTerms);
            var hasDrawableContent = false;
            if (!lineCandidate.clusterRange.isEmpty) {
                for (idx in lineCandidate.clusterRange.start...lineCandidate.clusterRange.end + 1) {
                    if (finalClusters[idx].displayText.length > 0) {
                        hasDrawableContent = true;
                        break;
                    }
                }
            }
            var baseIndent = 0.0;
            if (hasDrawableContent) {
                if (lineCandidate.clusterRange.start == 0) {
                    baseIndent = firstLineIndent;
                } else {
                    baseIndent = blockIndent;
                }
            }

            final lineHyphenAdvance = lineHyphenAdvanceAt(lineIndex, lineSolution.lines, hyphenOffsets, naturalClusters, hyphenAdvance);
            final limit = measure - baseIndent;
            var alignmentInset = 0.0;
            if (lineCandidate.endReason != LineEndReason.AutoWrap) {
                if (input.paragraphStyle.lastLineAlignment == LastLineAlignment.Center) {
                    final diff = (limit - visualWidth) / 2.0;
                    alignmentInset = diff < 0.0 ? 0.0 : diff;
                } else if (input.paragraphStyle.lastLineAlignment == LastLineAlignment.End) {
                    final diff = limit - visualWidth;
                    alignmentInset = diff < 0.0 ? 0.0 : diff;
                }
            }

            // `recordsDebugInfo`: the per-line explanation strings belong to the debug record, so an
            // engine that skips that record also skips them.
            final lineDebug = recordsDebugInfo ? lineDebugInfo(lineIndex, lineCandidate, visualWidth, justificationPlans[lineIndex]) : LineDebugInfo.Default;

            final hGlyphs = lineHyphenAdvance > 0.0 ? hyphenGlyphs : [];
            laidOutLines.push(new LineBox(lineCandidate.sourceRange, lineCandidate.clusterRange, lineBaseline[lineIndex], lineTop[lineIndex],
                lineBottom[lineIndex], lineCandidate.naturalWidth, adjustedWidth, visualWidth, hangingPunctuationAdvance,
                gridBodyOffset + baseIndent + alignmentInset, lineCandidate.endReason, lineHyphenAdvance, hGlyphs, lineDebug));
        }

        final visibleLines = new Array<LineBox>();
        final maxLines = input.constraints.maxLines;
        final count = laidOutLines.length > maxLines ? maxLines : laidOutLines.length;
        for (i in 0...count) {
            visibleLines.push(laidOutLines[i]);
        }

        final maxLinesDecision = visibleLines.length < laidOutLines.length ? new MaxLinesDecisionInfo(laidOutLines.length, visibleLines.length) : null;

        final visibleLineRanges = new Array<IntRange>();
        for (i in 0...visibleLines.length) {
            visibleLineRanges.push(lineSolution.lines[i].clusterRange);
        }

        return new LineBoxStageResult(laidOutLines, visibleLines, maxLinesDecision, visibleLineRanges);
    }

    /** The repair and notes of one laid-out line, recorded in `LineBox.debug`. */
    private static function lineDebugInfo(lineIndex:Int, lineCandidate:LineCandidate, visualWidth:Float,
            planForLine:Null<JustificationPlan>):LineDebugInfo {
        final repairStr = lineCandidate.repair != null ? (repairOptionName(lineCandidate.repair) + ":" + RepairOptions.reason(lineCandidate.repair)) : null;
        final notes = new Array<String>();
        if (lineCandidate.clusterRange.isEmpty) {
            notes.push("line:" + lineIndex + ":clusters=empty");
        } else {
            notes.push("line:" + lineIndex + ":clusters=" + lineCandidate.clusterRange.start + "-" + lineCandidate.clusterRange.end);
        }
        notes.push("end:" + Std.string(lineCandidate.endReason));
        notes.push("natural=" + lineCandidate.naturalWidth + ",adjusted=" + lineCandidate.adjustedWidth + ",visual=" + visualWidth);
        if (planForLine != null && planForLine.fallbackReason != null) {
            notes.push("justify-fallback:" + planForLine.fallbackReason);
        }
        return new LineDebugInfo(repairStr, notes);
    }

    private static function isFixedBoundary(b:org.tiqian.core.InlineObjectBoundaryAdjustment):Bool {
        return !b.participatesInUniformStretch && b.preferredStretch == null && b.shrinkCapacity == 0.0 && b.lineEndDiscardableAdvance == 0.0
            && !b.preventsLineBreak;
    }

    public static function resolveAnnotationGeometry(input:LayoutInput, fontSize:Float,
            inlineObjectByClusterIndex:SortedMap<Int, InlineObjectSpan>, lineSolution:LineSolution, clreqProfile:ClreqProfile,
            geometryDecisions:Array<ClusterGeometryDecisionInfo>, autoSpaceDecisions:Array<AutoSpaceDecisionInfo>, visibleLineRanges:Array<IntRange>,
            lines:Array<LineBox>, finalClusters:Array<Cluster>, clusterRoles:Array<FontRole>, justifyDeltaByCluster:SortedMap<Int, Float>,
            rubyAndBopomofoSpread:SortedMap<Int, Float>, metricDecisions:ReadOnlyArray<ClusterMetricDecision>, pinyinSpans:Array<RubySpan>,
            naturalClusters:Array<Cluster>, rubyFontGeometryBySpan:SortedMap<RubySpan, RubyFontGeometry>, rubyStackGap:Float, baseAscent:Float,
            rubyFontSize:Float, rubyFontWeight:Int, baseDescent:Float, bopomofoFontWeightAt:Int->Int,
            bopomofoShapes:Array<Array<BopomofoPlacementShape>>):AnnotationGeometryStageResult {
        final inlineObjectDecisions = new Array<InlineObjectDecisionInfo>();
        for (i in 0...inlineObjectByClusterIndex.size()) {
            final clusterIndex = inlineObjectByClusterIndex.keyAt(i);
            final inlineObject = inlineObjectByClusterIndex.valueAt(i);
            var lineIdx = -1;
            for (l in 0...lineSolution.lines.length) {
                final cr = lineSolution.lines[l].clusterRange;
                if (!cr.isEmpty && clusterIndex >= cr.start && clusterIndex <= cr.end) {
                    lineIdx = l;
                    break;
                }
            }
            final leadingPreferred = inlineObject.leadingBoundary.preferredStretch;
            final trailingPreferred = inlineObject.trailingBoundary.preferredStretch;
            final reason = (!isFixedBoundary(inlineObject.leadingBoundary)
                || !isFixedBoundary(inlineObject.trailingBoundary)) ? "AdjustableInlineObject" : "MeasurableOpaqueInlineObject";

            inlineObjectDecisions.push(new InlineObjectDecisionInfo(inlineObject.range, inlineObject.advance, inlineObject.ascent, inlineObject.descent,
                clusterIndex, lineIdx, inlineObject.leadingBoundary.participatesInUniformStretch,
                leadingPreferred != null ? Std.string(leadingPreferred.kind) : null, leadingPreferred != null ? leadingPreferred.naturalWidth : 0.0,
                leadingPreferred != null ? leadingPreferred.targetWidth : 0.0, leadingPreferred != null ? leadingPreferred.capacity : 0.0,
                inlineObject.leadingBoundary.preventsLineBreak, inlineObject.leadingBoundary.shrinkCapacity,
                inlineObject.leadingBoundary.lineEndDiscardableAdvance, inlineObject.trailingBoundary.participatesInUniformStretch,
                trailingPreferred != null ? Std.string(trailingPreferred.kind) : null, trailingPreferred != null ? trailingPreferred.naturalWidth : 0.0,
                trailingPreferred != null ? trailingPreferred.targetWidth : 0.0, trailingPreferred != null ? trailingPreferred.capacity : 0.0,
                inlineObject.trailingBoundary.preventsLineBreak, inlineObject.trailingBoundary.shrinkCapacity,
                inlineObject.trailingBoundary.lineEndDiscardableAdvance, reason));
        }

        final decorationDecisions = AnnotationGeometryStage.computeDecorationDecisions(input.decorations, visibleLineRanges, lines, finalClusters,
            clusterRoles, justifyDeltaByCluster, rubyAndBopomofoSpread, metricDecisions, fontSize, input.paragraphStyle.emphasisDotGapEm);
        final autoSpaceGapPx = clreqProfile.autoSpace.gapEm * fontSize;
        final decorationSegments = AnnotationGeometryStage.computeDecorationSegments(input.decorations, visibleLineRanges, lines, finalClusters,
            justifyDeltaByCluster, geometryDecisions, autoSpaceDecisions, autoSpaceGapPx, fontSize);
        final rubyDecisions = AnnotationGeometryStage.computeRubyDecisions(pinyinSpans, visibleLineRanges, lines, finalClusters, naturalClusters,
            metricDecisions, rubyFontGeometryBySpan, rubyStackGap, baseAscent, rubyFontSize, rubyFontWeight, input.textStyle.locale);
        final bopomofoSpans = bopomofoSpansOf(input.rubySpans);
        final bopomofoDecisions = AnnotationGeometryStage.computeBopomofoDecisions(bopomofoSpans, visibleLineRanges, lines, finalClusters,
            naturalClusters, baseAscent, baseDescent, fontSize, bopomofoFontWeightAt, input.textStyle, bopomofoShapes);

        return new AnnotationGeometryStageResult(inlineObjectDecisions, decorationDecisions, decorationSegments, rubyDecisions, bopomofoDecisions);
    }

    /** The bopomofo spans of `rubySpans`, in order. */
    public static function bopomofoSpansOf(rubySpans:std.ReadOnlyArray<RubySpan>):Array<RubySpan> {
        final out = new Array<RubySpan>();
        for (ri in 0...rubySpans.length) {
            final rs = rubySpans[ri];
            if (rs.kind == RubyKind.Bopomofo)
                out.push(rs);
        }
        return out;
    }

    private static function trimEdge(lineSourceRange:TextRange, clusterIdx:Int, side:String, naturalClusters:Array<Cluster>,
            autoSpaceDecisions:Array<AutoSpaceDecisionInfo>, autoSpaceGap:Float, autoSpaceEdgeTrims:Array<Float>,
            autoSpaceEdgeDecisions:Array<LineEdgeTrimDecisionInfo>):Void {
        var foundDecision:Null<AutoSpaceDecisionInfo> = null;
        final cRange = naturalClusters[clusterIdx].range;
        for (dec in autoSpaceDecisions) {
            if (dec.clusterRange.start == cRange.start && dec.clusterRange.end == cRange.end && dec.side == side) {
                foundDecision = dec;
                break;
            }
        }
        if (foundDecision != null) {
            autoSpaceEdgeTrims[clusterIdx] += autoSpaceGap;
            autoSpaceEdgeDecisions.push(new LineEdgeTrimDecisionInfo(lineSourceRange, foundDecision.clusterRange, side, autoSpaceGap, 0.0, autoSpaceGap,
                "TextAutoSpaceLineEdgeTrim"));
        }
    }

    private static function collapseEdgeSpace(lineSourceRange:TextRange, clusterIdx:Int, side:String, naturalClusters:Array<Cluster>,
            inlineObjectSeparatorSpaceTrims:SortedMap<Int, Float>, autoSpaceEdgeTrims:Array<Float>,
            autoSpaceEdgeDecisions:Array<LineEdgeTrimDecisionInfo>):Void {
        final cluster = naturalClusters[clusterIdx];
        if (!PunctuationGeometryStage.isSpaceRun(cluster))
            return;
        if (inlineObjectSeparatorSpaceTrims.has(clusterIdx))
            return;
        final advance = cluster.advance;
        if (advance <= 0.0)
            return;
        autoSpaceEdgeTrims[clusterIdx] += advance;
        autoSpaceEdgeDecisions.push(new LineEdgeTrimDecisionInfo(lineSourceRange, cluster.range, side, advance, 0.0, advance, "LineEdgeWordSpaceCollapse"));
    }

    public static function finishParagraphLayout(engine:ExplainableStubParagraphLayoutEngine, prep:ParagraphLayoutPrep,
            plan:LineBreakPlanningStageResult):ParagraphFinishOutcome {
        final appliedHangingClustersBuilder = SortedSet.builder();
        for (line in plan.lineSolution.lines) {
            for (i in 0...line.hangingClusterIndices.size()) {
                appliedHangingClustersBuilder.put(line.hangingClusterIndices.at(i));
            }
        }
        final appliedHangingClusters = appliedHangingClustersBuilder.build();

        final impossibleMeasureContextualHangClustersBuilder = SortedSet.builder();
        for (i in 0...plan.asciiPointMarkKinsoku.impossibleMeasureHangEligibleClusters.size()) {
            impossibleMeasureContextualHangClustersBuilder.put(plan.asciiPointMarkKinsoku.impossibleMeasureHangEligibleClusters.at(i));
        }
        for (i in 0...plan.inlineObjectKinsoku.impossibleMeasureHangEligibleClusters.size()) {
            impossibleMeasureContextualHangClustersBuilder.put(plan.inlineObjectKinsoku.impossibleMeasureHangEligibleClusters.at(i));
        }
        final impossibleMeasureContextualHangClusters = impossibleMeasureContextualHangClustersBuilder.build();

        final rawDecisions = new Array<ContextualKinsokuDecisionInfo>();
        for (d in plan.asciiPointMarkKinsoku.decisions)
            rawDecisions.push(d);
        for (d in plan.inlineObjectKinsoku.decisions)
            rawDecisions.push(d);
        for (d in plan.unicodePunctuationBoundaries.decisions)
            rawDecisions.push(d);

        final seenDecisionKeys = new Array<String>();
        final contextualKinsokuDecisions = new Array<ContextualKinsokuDecisionInfo>();
        for (decision in rawDecisions) {
            final key = decision.range.toString() + ":" + decision.forbiddenPosition;
            var alreadySeen = false;
            for (s in seenDecisionKeys) {
                if (s == key) {
                    alreadySeen = true;
                    break;
                }
            }
            if (!alreadySeen) {
                seenDecisionKeys.push(key);
                final cIdx = decision.clusterIndex;
                if (impossibleMeasureContextualHangClusters.has(cIdx) && appliedHangingClusters.has(cIdx)) {
                    final fallback = decision.reason == "AttachedAsciiPointMarkKinsoku" ? "AttachedAsciiPointMarkImpossibleMeasureHang" : "InlineObjectAttachedMarkImpossibleMeasureHang";
                    contextualKinsokuDecisions.push(new ContextualKinsokuDecisionInfo(decision.range, decision.sourceText, decision.clusterIndex,
                        decision.forbiddenPosition, decision.reason, fallback));
                } else {
                    contextualKinsokuDecisions.push(decision);
                }
            }
        }

        // One fill loop per array, each directly after its declaration: boring's counted-fill
        // lowering (`FusionPlan`) then reserves the length once instead of growing the buffer.
        final pushInTrailing = new Array<Float>();
        for (i in 0...prep.naturalClusters.length)
            pushInTrailing.push(0.0);
        final pushInLeading = new Array<Float>();
        for (i in 0...prep.naturalClusters.length)
            pushInLeading.push(0.0);
        final pushInRawTrims = new Array<Float>();
        for (i in 0...prep.naturalClusters.length)
            pushInRawTrims.push(0.0);

        for (lIdx in 0...plan.lineSolution.lines.length) {
            final line = plan.lineSolution.lines[lIdx];
            final repair = line.repair;
            if (repair != null) {
                final allocations = RepairOptions.pushInAllocations(repair);
                if (allocations != null) {
                    for (aIdx in 0...allocations.length) {
                        final alloc = allocations[aIdx];
                        if (alloc.clusterIndex >= 0 && alloc.clusterIndex < prep.naturalClusters.length) {
                            if (alloc.channel == TrailingGlue) {
                                pushInTrailing[alloc.clusterIndex] += alloc.shrink;
                            } else if (alloc.channel == LeadingGlue) {
                                pushInLeading[alloc.clusterIndex] += alloc.shrink;
                            } else if (alloc.channel == LeadingAndTrailingGlue) {
                                pushInLeading[alloc.clusterIndex] += alloc.shrink / 2.0;
                                pushInTrailing[alloc.clusterIndex] += alloc.shrink / 2.0;
                            } else if (alloc.channel == RawAdvance) {
                                pushInRawTrims[alloc.clusterIndex] += alloc.shrink;
                            }
                        }
                    }
                }
            }
        }

        if (prep.hyphenOffsets.size() > 0) {
            for (lineIndex in 0...plan.lineSolution.lines.length) {
                final line = plan.lineSolution.lines[lineIndex];
                if (line.clusterRange.isEmpty)
                    continue;
                final hyphen = lineHyphenAdvanceAt(lineIndex, plan.lineSolution.lines, prep.hyphenOffsets, prep.naturalClusters, prep.hyphenAdvance);
                if (hyphen <= 0.0)
                    continue;
                final lineLimit = line.clusterRange.start == 0 ? prep.measure - plan.firstLineIndent : prep.measure - plan.blockIndent;
                final contentTerms:Array<Float> = [];
                for (cIdx in line.clusterRange.start...line.clusterRange.end + 1) {
                    contentTerms.push(prep.clusters[cIdx].advance);
                }
                final content = AccurateSum.of(contentTerms);
                var shortfall = content + hyphen - lineLimit;
                if (shortfall <= 0.001)
                    continue;

                final sortedOpportunities = new Array<org.tiqian.layout.ProgressiveBreakDecisions.ShrinkOpportunity>();
                for (oppIdx in 0...prep.shrinkOpportunities.length) {
                    final opp = prep.shrinkOpportunities[oppIdx];
                    if (opp.clusterIndex >= line.clusterRange.start && opp.clusterIndex <= line.clusterRange.end && !opp.lineEndOnly) {
                        sortedOpportunities.push(opp);
                    }
                }
                var rIdx = 1;
                while (rIdx < sortedOpportunities.length) {
                    final curr = sortedOpportunities[rIdx];
                    var j = rIdx - 1;
                    while (j >= 0 && sortedOpportunities[j].tier > curr.tier) {
                        sortedOpportunities[j + 1] = sortedOpportunities[j];
                        j--;
                    }
                    sortedOpportunities[j + 1] = curr;
                    rIdx++;
                }

                for (oIdx in 0...sortedOpportunities.length) {
                    final opp = sortedOpportunities[oIdx];
                    if (shortfall <= 0.001)
                        break;
                    var used = 0.0;
                    if (opp.channel == TrailingGlue) {
                        used = pushInTrailing[opp.clusterIndex];
                    } else if (opp.channel == LeadingGlue) {
                        used = pushInLeading[opp.clusterIndex];
                    } else if (opp.channel == RawAdvance) {
                        used = pushInRawTrims[opp.clusterIndex];
                    } else if (opp.channel == LeadingAndTrailingGlue) {
                        used = pushInLeading[opp.clusterIndex] + pushInTrailing[opp.clusterIndex];
                    }
                    final avail = opp.capacity - used;
                    final target = shortfall < avail ? shortfall : avail;
                    final take = target < 0.0 ? 0.0 : target;
                    if (take <= 0.0)
                        continue;
                    if (opp.channel == TrailingGlue) {
                        pushInTrailing[opp.clusterIndex] += take;
                    } else if (opp.channel == LeadingGlue) {
                        pushInLeading[opp.clusterIndex] += take;
                    } else if (opp.channel == LeadingAndTrailingGlue) {
                        pushInLeading[opp.clusterIndex] += take / 2.0;
                        pushInTrailing[opp.clusterIndex] += take / 2.0;
                    } else if (opp.channel == RawAdvance) {
                        pushInRawTrims[opp.clusterIndex] += take;
                    }
                    shortfall -= take;
                }
            }
        }

        final pushInGeometry = prep.baseGeometry.consumeLeadingAndTrailingByIndex(pushInLeading, pushInTrailing);

        final edgeTrimResult = pushInGeometry.consumeLineEdgeGlue(plan.lineSolution.lines,
            prep.adjustmentStyle.lineEndPunctuation == LineEndPunctuationStyle.ForceHalfWidth);

        final autoSpaceGap = prep.clreqProfile.autoSpace.gapEm * prep.fontSize;
        final autoSpaceEdgeTrims = new Array<Float>();
        for (i in 0...prep.naturalClusters.length)
            autoSpaceEdgeTrims.push(0.0);
        final autoSpaceEdgeDecisions = new Array<LineEdgeTrimDecisionInfo>();

        for (line in plan.lineSolution.lines) {
            if (line.clusterRange.isEmpty)
                continue;

            trimEdge(line.sourceRange, line.clusterRange.end, "trailing", prep.naturalClusters, prep.autoSpaceDecisions, autoSpaceGap, autoSpaceEdgeTrims,
                autoSpaceEdgeDecisions);
            trimEdge(line.sourceRange, line.clusterRange.start, "leading", prep.naturalClusters, prep.autoSpaceDecisions, autoSpaceGap, autoSpaceEdgeTrims,
                autoSpaceEdgeDecisions);

            collapseEdgeSpace(line.sourceRange, line.clusterRange.end, "trailing", prep.naturalClusters, prep.inlineObjectSeparatorSpaceTrims,
                autoSpaceEdgeTrims, autoSpaceEdgeDecisions);
            collapseEdgeSpace(line.sourceRange, line.clusterRange.start, "leading", prep.naturalClusters, prep.inlineObjectSeparatorSpaceTrims,
                autoSpaceEdgeTrims, autoSpaceEdgeDecisions);

            final attachedGlueCluster = line.clusterRange.end;
            final attachedGlueEntry = prep.attachedPunctuationTrailingGlueByCluster.get(attachedGlueCluster);
            final attachedGlue:Float = attachedGlueEntry == null ? 0.0 : attachedGlueEntry;
            if (attachedGlue > 0.0) {
                autoSpaceEdgeTrims[attachedGlueCluster] += attachedGlue;
                autoSpaceEdgeDecisions.push(new LineEdgeTrimDecisionInfo(line.sourceRange, prep.naturalClusters[attachedGlueCluster].range, "trailing",
                    attachedGlue, 0.0, attachedGlue, "AttachedInlineVirtualBoundaryLineEndTrim"));
            }

            if (line.endReason == LineEndReason.AutoWrap) {
                final clusterIdx = line.clusterRange.end;
                final inlineObject = prep.inlineObjectByClusterIndex.get(clusterIdx);
                final discardable = inlineObject == null ? 0.0 : inlineObject.trailingBoundary.lineEndDiscardableAdvance;
                final consumedBefore = pushInRawTrims[clusterIdx] < discardable ? pushInRawTrims[clusterIdx] : discardable;
                final diff = discardable - consumedBefore;
                final remaining = diff < 0.0 ? 0.0 : diff;
                if (remaining > 0.0) {
                    autoSpaceEdgeTrims[clusterIdx] += remaining;
                    autoSpaceEdgeDecisions.push(new LineEdgeTrimDecisionInfo(line.sourceRange, prep.naturalClusters[clusterIdx].range, "trailing", remaining,
                        consumedBefore, discardable, "InlineObjectLineEndDiscardableGlue"));
                }
            }
        }

        final rawTrimsBuilder = SortedMap.builder();
        for (i in 0...prep.naturalClusters.length) {
            final total = autoSpaceEdgeTrims[i] + pushInRawTrims[i];
            if (total != 0.0) {
                rawTrimsBuilder.put(i, total);
            }
        }
        final trimmedGeometry = edgeTrimResult.geometry.withRawEdgeTrims(rawTrimsBuilder.build());
        final trimmedClusters = trimmedGeometry.resolveClusters();

        final edgeTrimDecisions = new Array<LineEdgeTrimDecisionInfo>();
        if (engine.recordsDebugInfo) {
            for (d in edgeTrimResult.decisions)
                edgeTrimDecisions.push(d);
            for (d in autoSpaceEdgeDecisions)
                edgeTrimDecisions.push(d);
        }

        final justificationPlans = new Array<Null<JustificationPlan>>();
        for (lineIndex in 0...plan.lineSolution.lines.length) {
            final lineCandidate = plan.lineSolution.lines[lineIndex];
            final isLast = lineIndex == plan.lineSolution.lines.length - 1;
            if (isLast || lineCandidate.clusterRange.isEmpty || lineCandidate.endReason != LineEndReason.AutoWrap) {
                justificationPlans.push(null);
            } else {
                final nextIdx = lineCandidate.clusterRange.end + 1;
                final selectedTechnicalBreak = plan.progressiveBreakOpportunities.get(nextIdx);
                final preferredTrackingSpan = (selectedTechnicalBreak != null
                    && selectedTechnicalBreak.tier == ProgressiveBreakTier.Emergency) ? selectedTechnicalBreak.spanRange : null;

                final preferredEmergencyTrackingBoundariesBuilder = SortedMap.builder();
                if (preferredTrackingSpan != null) {
                    for (i in 0...plan.emergencyTrackingBoundaryAfterClusters.size()) {
                        final leftIndex = plan.emergencyTrackingBoundaryAfterClusters.keyAt(i);
                        final reason = plan.emergencyTrackingBoundaryAfterClusters.valueAt(i);
                        final rightIndex = leftIndex + 1;
                        if (prep.naturalClusters[leftIndex].range.start >= preferredTrackingSpan.start
                            && prep.naturalClusters[rightIndex].range.end <= preferredTrackingSpan.end) {
                            preferredEmergencyTrackingBoundariesBuilder.put(leftIndex, reason);
                        }
                    }
                }
                final preferredEmergencyTrackingBoundaries = preferredEmergencyTrackingBoundariesBuilder.build();

                final hyphenAdvanceForLine = lineHyphenAdvanceAt(lineIndex, plan.lineSolution.lines, prep.hyphenOffsets, prep.naturalClusters,
                    prep.hyphenAdvance);
                final lineLimit = (lineCandidate.clusterRange.start == 0 ? (prep.measure - plan.firstLineIndent) : (prep.measure - plan.blockIndent))
                    - hyphenAdvanceForLine;

                var planResult:Null<JustificationPlan> = null;
                switch (engine.justifier.justify(trimmedClusters, prep.clusterRoles, prep.eastAsianSpacingEdges,
                    lineCandidate.inMeasureClusterRange, lineLimit, prep.fontSize, false, null, prep.adjustmentStyle.allowSinoWesternGapAdjustment,
                    prep.clreqProfile.autoSpace.gapEm, prep.clreqProfile.autoSpace.stretchMaxEm, plan.noStretchBoundaryClusters,
                    plan.noStretchBoundaryAfterClusters, plan.westernBracketCjkInterCharBoundaryAfterClusters,
                    plan.attachedInlinePhysicalBoundaryAfterClusters, plan.attachedInlineVirtualBoundaryAfterClusters,
                    plan.attachedInlineVirtualSinoWesternBoundaryAfterClusters, prep.uniformInlineObjectBoundaryAfterClusters,
                    prep.preferredInlineObjectBoundaryAfterClusters, plan.technicalBoundaryAfterClusters, plan.emergencyTrackingBoundaryAfterClusters,
                    preferredEmergencyTrackingBoundaries)) {
                    case Ok(p): planResult = p;
                    case Err(_): planResult = null;
                }
                justificationPlans.push(planResult);
            }
        }

        final currentLineTechnicalBodyStretchLimit = CURRENT_LINE_TECHNICAL_BODY_STRETCH_LIMIT_EM * prep.fontSize;
        final newlyRejectedSpans = new Array<TextRange>();
        final newlyRejectedTiersList = new Array<SortedSet<Int>>();

        for (lineIndex in 0...plan.lineSolution.lines.length) {
            final line = plan.lineSolution.lines[lineIndex];
            if (line.endReason != LineEndReason.AutoWrap || line.clusterRange.start > line.clusterRange.end) {
                continue;
            }
            final nextCluster = line.clusterRange.end + 1;
            if (!plan.progressiveBreakOpportunities.has(nextCluster)) {
                continue;
            }
            final selectedTechnicalBreak = plan.progressiveBreakOpportunities.get(nextCluster);
            if (selectedTechnicalBreak.tier == ProgressiveBreakTier.Emergency) {
                continue;
            }
            final spanRange = selectedTechnicalBreak.spanRange;
            if (prep.rejectedTechnicalTiersBySpan.has(spanRange)) {
                final rejectedForSpan = prep.rejectedTechnicalTiersBySpan.get(spanRange);
                if (rejectedForSpan.has(selectedTechnicalBreak.tier.priority())) {
                    continue;
                }
            }
            final currentLinePlan = justificationPlans[lineIndex];
            if (currentLinePlan == null)
                continue;

            var currentLineUsesUnboundedTracking = false;
            for (alloc in currentLinePlan.allocations) {
                if ((alloc.kind == GlueKind.CjkInterChar || alloc.kind == GlueKind.EmergencyGraphemeTracking)
                    && alloc.delta > currentLineTechnicalBodyStretchLimit + TECHNICAL_STRETCH_EPSILON_PX) {
                    currentLineUsesUnboundedTracking = true;
                    break;
                }
            }
            if (currentLineUsesUnboundedTracking) {
                var foundSpanIdx = -1;
                for (sIdx in 0...newlyRejectedSpans.length) {
                    if (newlyRejectedSpans[sIdx].start == spanRange.start && newlyRejectedSpans[sIdx].end == spanRange.end) {
                        foundSpanIdx = sIdx;
                        break;
                    }
                }
                if (foundSpanIdx < 0) {
                    newlyRejectedSpans.push(spanRange);
                    final b:std.SortedSetBuilder<Int> = std.SortedSet.builder();
                    b.put(selectedTechnicalBreak.tier.priority());
                    newlyRejectedTiersList.push(b.build());
                } else {
                    final b:std.SortedSetBuilder<Int> = std.SortedSet.builder();
                    final existing = newlyRejectedTiersList[foundSpanIdx];
                    for (e in 0...existing.size())
                        b.put(existing.at(e));
                    b.put(selectedTechnicalBreak.tier.priority());
                    newlyRejectedTiersList[foundSpanIdx] = b.build();
                }
            }
        }

        if (newlyRejectedSpans.length > 0) {
            final updatedRejectedTiersBuilder = SortedMap.builder();
            for (i in 0...prep.rejectedTechnicalTiersBySpan.size()) {
                final span = prep.rejectedTechnicalTiersBySpan.keyAt(i);
                final tiers = prep.rejectedTechnicalTiersBySpan.valueAt(i);
                final b:std.SortedSetBuilder<Int> = std.SortedSet.builder();
                for (t in 0...tiers.size())
                    b.put(tiers.at(t));
                for (nIdx in 0...newlyRejectedSpans.length) {
                    if (newlyRejectedSpans[nIdx].start == span.start && newlyRejectedSpans[nIdx].end == span.end) {
                        final addTiers = newlyRejectedTiersList[nIdx];
                        for (at in 0...addTiers.size())
                            b.put(addTiers.at(at));
                    }
                }
                updatedRejectedTiersBuilder.put(span, b.build());
            }
            for (nIdx in 0...newlyRejectedSpans.length) {
                final span = newlyRejectedSpans[nIdx];
                if (!prep.rejectedTechnicalTiersBySpan.has(span)) {
                    updatedRejectedTiersBuilder.put(span, newlyRejectedTiersList[nIdx]);
                }
            }
            return ParagraphFinishOutcome.retry(updatedRejectedTiersBuilder.build());
        }

        final justifyDeltas = new Array<Float>();
        for (i in 0...prep.naturalClusters.length)
            justifyDeltas.push(0.0);
        for (p in justificationPlans) {
            if (p != null) {
                for (alloc in p.allocations) {
                    if (alloc.targetClusterIndex >= 0 && alloc.targetClusterIndex < justifyDeltas.length) {
                        justifyDeltas[alloc.targetClusterIndex] += alloc.delta;
                    }
                }
            }
        }
        final justifyDeltaBuilder = SortedMap.builder();
        for (i in 0...justifyDeltas.length) {
            if (justifyDeltas[i] != 0.0) {
                justifyDeltaBuilder.put(i, justifyDeltas[i]);
            }
        }
        final justifyDeltaByCluster = justifyDeltaBuilder.build();
        final finalGeometry = trimmedGeometry.addJustificationDeltas(justifyDeltaByCluster);
        final resolvedFinalClusters = finalGeometry.resolveClustersChangedFrom(trimmedClusters, trimmedGeometry.justificationDeltaByCluster);
        // `FinishClusterLookups`: entry `i` of `resolvedFinalClusters` and `finalClusters` is
        // natural cluster `i`, so the per-cluster values below are read by index.
        final lookupsKey = WidthIndependentAnnotationCacheFns.kinsokuLevelMemoKey(prep.resolvedKinsoku.level);
        final lookupsSlot = prep.layoutMemo.finishClusterLookups[lookupsKey];
        final cachedLookups = lookupsSlot.value;
        final lookups:FinishClusterLookups = cachedLookups != null ? cachedLookups : FinishClusterLookups.build(prep, plan.metricDecisionByRange);
        if (cachedLookups == null)
            lookupsSlot.value = lookups;
        // One unconditional push per cluster, so boring's counted-fill lowering reserves the length.
        final finalClusters = new Array<Cluster>();
        for (clusterIndex in 0...resolvedFinalClusters.length) {
            final c = resolvedFinalClusters[clusterIndex];
            final metricDecision = lookups.metricDecisions[clusterIndex];
            var shifted = c;
            if (metricDecision != null) {
                final m = metricDecision.layoutMetrics;
                final metricShift = m.baselineClass == BaselineClass.Roman ? 0.0 : plan.baseBoxDescent - m.descent;
                final shift = c.baselineShift + metricShift + prep.styleAt(c.range.start).baselineShift;
                if (!(shift > -0.01 && shift < 0.01))
                    shifted = new Cluster(c.range, c.text, c.fontKey, c.advance, c.displayText, shift, c.leadingLayoutAdvance, c.glyphInlineShift);
            }
            finalClusters.push(shifted);
        }
        final geometryDecisions = finalGeometry.toDecisionInfo();

        final runGroups = lookups.glyphRunClusterIndices;
        final glyphRuns = new Array<GlyphRun>();
        for (runClusterIndices in runGroups) {
            final firstC = finalClusters[runClusterIndices[0]];
            final lastC = finalClusters[runClusterIndices[runClusterIndices.length - 1]];
            final openTypeFeaturesEntry = lookups.openTypeFeatures[runClusterIndices[0]];
            final openTypeFeatures:Array<String> = openTypeFeaturesEntry == null ? [] : openTypeFeaturesEntry;
            final runGlyphs = new Array<Glyph>();
            final runAdvanceTerms = new Array<Float>();
            for (clusterIdx in 0...runClusterIndices.length) {
                final naturalIndex = runClusterIndices[clusterIdx];
                final cluster = finalClusters[naturalIndex];
                runAdvanceTerms.push(cluster.advance);
                final shaped = lookups.shapedGlyphs[naturalIndex];
                if (shaped != null) {
                    final premapped = lookups.mappedShapedGlyphs[naturalIndex];
                    final mapped:ReadOnlyArray<Glyph> = if (premapped != null) {
                        premapped;
                    } else {
                        FinishClusterLookups.toReadOnlyGlyphs(ParagraphShapingStage.mapToClusterRange(shaped, cluster));
                    };
                    final centered = centerDashInk(mapped, cluster, lookups.punctuationClasses[naturalIndex]);
                    if (centered != null) {
                        for (gi in 0...centered.length)
                            runGlyphs.push(centered[gi]);
                    } else {
                        for (gi in 0...mapped.length)
                            runGlyphs.push(mapped[gi]);
                    }
                } else {
                    switch (Glyph.create(clusterIdx, cluster.range, cluster.advance)) {
                        case Ok(g): runGlyphs.push(g);
                        case Err(_): false;
                    }
                }
            }
            switch (TextRange.create(firstC.range.start, lastC.range.end)) {
                case Ok(runRange):
                    glyphRuns.push(new GlyphRun(runRange, firstC.fontKey, runGlyphs,
                        AccurateSum.of(runAdvanceTerms), openTypeFeatures));
                case Err(_): false;
            }
        }
        final verticalGeometry = LineGeometryStageFns.resolveLineVerticalGeometrySorted(prep.input, prep.fontSize, prep.pinyinSpans, prep.naturalClusters,
            plan.lineSolution, prep.rubyFontGeometryBySpan, plan.existingInterlineSpace, plan.baseLineMetrics, plan.baseFaceHeight, plan.rubyExtent,
            prep.inlineObjectByClusterIndex, plan.baseAscent, plan.baseDescent);
        final rubyLineHeightDecision = verticalGeometry.rubyLineHeightDecision;
        final inlineObjectLineHeightDecision = verticalGeometry.inlineObjectLineHeightDecision;
        final lineBaseline = verticalGeometry.lineBaseline;
        final lineTop = verticalGeometry.lineTop;
        final lineBottom = verticalGeometry.lineBottom;

        final lineBoxes = buildLineBoxes(prep.input, plan.lineSolution, trimmedClusters, finalClusters, plan.firstLineIndent, plan.blockIndent, prep.measure,
            prep.gridBodyOffset, lineBaseline, lineTop, lineBottom, prep.hyphenOffsets, prep.naturalClusters, prep.hyphenAdvance, prep.hyphenGlyphs,
            justificationPlans, engine.recordsDebugInfo);
        final laidOutLines = lineBoxes.laidOutLines;
        final lines = lineBoxes.visibleLines;
        final maxLinesDecision = lineBoxes.maxLinesDecision;
        final visibleLineRanges = lineBoxes.visibleLineRanges;

        // The shaped bopomofo placements depend only on the annotation (`WidthIndependentLayoutMemo.bopomofoShapes`).
        // The slot is read here: a static taking the slot object as its last class parameter has the slot's field
        // projected into parameters by boring's Rust target.
        final bopomofoShapesSlot = prep.layoutMemo.bopomofoShapes;
        final cachedBopomofoShapes = bopomofoShapesSlot.value;
        final bopomofoShapes:Array<Array<BopomofoPlacementShape>> = cachedBopomofoShapes != null ? cachedBopomofoShapes
            : AnnotationGeometryStage.shapeBopomofoPlacements(engine, bopomofoSpansOf(prep.input.rubySpans), prep.fontSize, prep.bopomofoFontWeightAt,
                prep.input.textStyle);
        if (cachedBopomofoShapes == null)
            bopomofoShapesSlot.value = bopomofoShapes;
        final annotationGeometry = resolveAnnotationGeometry(prep.input, prep.fontSize, prep.inlineObjectByClusterIndex, plan.lineSolution,
            prep.clreqProfile, geometryDecisions, prep.autoSpaceDecisions, visibleLineRanges, lines, finalClusters, prep.clusterRoles, justifyDeltaByCluster,
            prep.rubyAndBopomofoSpread, plan.metricDecisions, prep.pinyinSpans, prep.naturalClusters, prep.rubyFontGeometryBySpan, prep.rubyStackGap,
            plan.baseAscent, prep.rubyFontSize, prep.rubyFontWeight, plan.baseDescent, prep.bopomofoFontWeightAt, bopomofoShapes);
        final inlineObjectDecisions = annotationGeometry.inlineObjectDecisions;
        final decorationDecisions = annotationGeometry.decorationDecisions;
        final decorationSegments = annotationGeometry.decorationSegments;
        final rubyDecisions = annotationGeometry.rubyDecisions;
        final bopomofoDecisions = annotationGeometry.bopomofoDecisions;

        var widestLine:Float = 0.0;
        for (i in 0...lines.length) {
            final line = lines[i];
            final w = line.indent + line.visualWidth + line.hyphenAdvance;
            if (w > widestLine)
                widestLine = w;
        }
        var totalHeight:Float = 0.0;
        if (lines.length > 0) {
            totalHeight = lines[lines.length - 1].bottom;
        } else if (prep.text.length == 0) {
            totalHeight = 0.0;
        } else {
            totalHeight = plan.baseLineMetrics.height;
        }
        final maxWidthConstraint = prep.input.constraints.maxWidth;
        final resultWidth = widestLine > maxWidthConstraint ? maxWidthConstraint : widestLine;

        if (engine.recordsDebugInfo) {
            final recordStage = new LayoutRecordStageInput(prep.text, prep.fontDecisions, prep.punctuationGlyphSubstitutor, prep.substitutionRollbacks,
                prep.shapingDecisions, plan.metricDecisions, prep.punctuationAtoms, geometryDecisions, prep.spacingPlan, prep.attachedPunctuationBoundary,
                prep.roleOverrideInfos, laidOutLines, plan.lineSolution, prep.clusters, justificationPlans, prep.autoSpaceDecisions, edgeTrimDecisions,
                decorationDecisions, decorationSegments, rubyDecisions, bopomofoDecisions, prep.mandatoryBreakDecisions, maxLinesDecision,
                plan.lineSpacingDecision, rubyLineHeightDecision, inlineObjectLineHeightDecision, plan.kinsokuDecision, contextualKinsokuDecisions,
                prep.lineLengthGridDecision, plan.firstLineIndentDecision, prep.inlineBoxResult.decisions, inlineObjectDecisions,
                prep.inlineObjectPunctuationAttachmentDecisions, prep.zeroWidthBreakDecisions, plan.breakOpportunityDecisions,
                prep.emergencyTrackingEligibilityDecisions, plan.progressiveBreakOpportunities, prep.spacingCarrierAdvanceDecisions);
            final debugPresentation = LayoutDebugAssembly.buildPresentationDecisions(recordStage, prep.layoutMemo.fontDecisionInfos,
                prep.layoutMemo.metricDecisionInfos, prep.layoutMemo.punctuationDecisionInfos);
            final debug = LayoutDebugAssembly.buildLayoutDebugInfo(engine.lineBreaker.strategyName, recordStage, prep.layoutMemo.fontDecisionInfos,
                prep.layoutMemo.metricDecisionInfos, prep.layoutMemo.punctuationDecisionInfos);
            return ParagraphFinishOutcome.finished(new LayoutResult(prep.input, new Size(resultWidth, totalHeight), finalClusters, glyphRuns, lines,
                debug, debugPresentation));
        }
        final presentation = LayoutDebugAssembly.buildPresentationDecisionsFromParts(prep.text, prep.fontDecisions, prep.punctuationGlyphSubstitutor,
            prep.substitutionRollbacks, prep.shapingDecisions, plan.metricDecisions, prep.punctuationAtoms, geometryDecisions, prep.autoSpaceDecisions,
            decorationDecisions, decorationSegments, rubyDecisions, bopomofoDecisions, plan.lineSpacingDecision, prep.zeroWidthBreakDecisions,
            prep.spacingCarrierAdvanceDecisions, prep.layoutMemo.fontDecisionInfos, prep.layoutMemo.metricDecisionInfos,
            prep.layoutMemo.punctuationDecisionInfos);
        return ParagraphFinishOutcome.finished(new LayoutResult(prep.input, new Size(resultWidth, totalHeight), finalClusters, glyphRuns, lines, null,
            presentation));
    }
}

/**
 * `ParagraphFinishOutcome`: the outcome of one `LineAdjustmentStage.finishParagraphLayout`
 * attempt. `result` holds the finished `LayoutResult`. When the attempt rejected further
 * progressive technical break tiers, `result` is null and `retryRejectedTechnicalTiersBySpan`
 * holds every rejected tier, the earlier ones included;
 * `ExplainableStubParagraphLayoutEngine.layoutWithRejectedTechnicalTiers` lays the paragraph out
 * again with that map. The engine loops over attempts instead of `finishParagraphLayout` calling
 * the engine back: on boring's Rust target that mutual call made the fault unions of the two
 * functions contain each other (E0072 recursive types, E0119 conflicting `From` impls).
 */
class ParagraphFinishOutcome {
    public final result:Null<LayoutResult>;
    public final retryRejectedTechnicalTiersBySpan:SortedMap<TextRange, SortedSet<Int>>;

    function new(result:Null<LayoutResult>, retryRejectedTechnicalTiersBySpan:SortedMap<TextRange, SortedSet<Int>>) {
        this.result = result;
        this.retryRejectedTechnicalTiersBySpan = retryRejectedTechnicalTiersBySpan;
    }

    public static function finished(result:LayoutResult):ParagraphFinishOutcome {
        final noRetry:SortedMap<TextRange, SortedSet<Int>> = SortedMap.builder().build();
        return new ParagraphFinishOutcome(result, noRetry);
    }

    public static function retry(rejectedTechnicalTiersBySpan:SortedMap<TextRange, SortedSet<Int>>):ParagraphFinishOutcome {
        return new ParagraphFinishOutcome(null, rejectedTechnicalTiersBySpan);
    }
}
