package org.tiqian.layout;

import org.tiqian.core.LayoutDebugInfo;
import org.tiqian.core.LayoutPresentationDecisions;
import org.tiqian.core.FontDecisionInfo;
import org.tiqian.core.MetricDecisionInfo;
import org.tiqian.core.PunctuationDecisionInfo;
import org.tiqian.core.SpacingDecisionInfo;
import org.tiqian.core.LineDecisionInfo;
import org.tiqian.core.LineRepairDecisionInfo;
import org.tiqian.core.LineRepairCandidateInfo;
import org.tiqian.core.LineRepairAllocationInfo;
import org.tiqian.core.JustificationDecisionInfo;
import org.tiqian.core.JustificationAllocationInfo;
import org.tiqian.font.FontPolicy.FontDecision;
import org.tiqian.clreq.ClreqPunctuationGlyphSubstitutor;
import org.tiqian.core.TextRange;
import org.tiqian.core.RoleOverrideInfo;
import org.tiqian.core.LineBox;
import org.tiqian.core.Cluster;
import org.tiqian.core.AutoSpaceDecisionInfo;
import org.tiqian.core.LineEdgeTrimDecisionInfo;
import org.tiqian.core.DecorationDecisionInfo;
import org.tiqian.core.DecorationSegmentInfo;
import org.tiqian.core.RubyDecisionInfo;
import org.tiqian.core.BopomofoDecisionInfo;
import org.tiqian.layout.LineOptimization.PushInAllocation;
import org.tiqian.core.MandatoryBreakDecisionInfo;
import org.tiqian.core.MaxLinesDecisionInfo;
import org.tiqian.core.LineSpacingDecisionInfo;
import org.tiqian.core.RubyLineHeightDecisionInfo;
import org.tiqian.core.InlineObjectLineHeightDecisionInfo;
import org.tiqian.core.KinsokuDecisionInfo;
import org.tiqian.core.ContextualKinsokuDecisionInfo;
import org.tiqian.core.LineLengthGridDecisionInfo;
import org.tiqian.core.FirstLineIndentDecisionInfo;
import org.tiqian.core.InlineBoxDecisionInfo;
import org.tiqian.core.InlineObjectDecisionInfo;
import org.tiqian.core.InlineObjectPunctuationAttachmentDecisionInfo;
import org.tiqian.core.ZeroWidthBreakDecisionInfo;
import org.tiqian.core.BreakOpportunityDecisionInfo;
import org.tiqian.core.EmergencyTrackingEligibilityDecisionInfo;
import org.tiqian.core.ShapingDecisionInfo;
import org.tiqian.core.SpacingCarrierAdvanceDecisionInfo;
import org.tiqian.core.ClusterGeometryDecisionInfo;
import std.ReadOnlyArray;
import org.tiqian.layout.LineGeometryStage.ClusterMetricDecision;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakOpportunity;
import org.tiqian.layout.PunctuationModel.PunctuationAtom;
import org.tiqian.layout.PunctuationModel.PunctuationSpacingCompressionResult;
import org.tiqian.layout.PunctuationGeometryLedger.AttachedInlinePunctuationBoundaryResult;
import org.tiqian.layout.LineOptimization.LineSolution;
import org.tiqian.layout.LineOptimization.RepairCandidate;
import org.tiqian.layout.LineOptimization.RepairOption;
import org.tiqian.layout.LineOptimization.RepairOptions;
import org.tiqian.layout.Justifier.JustificationPlan;
import org.tiqian.layout.cache.LayoutMemoSlot;

/**
 * `LayoutRecordStageInput`: the stage values of one layout that `LayoutDebugAssembly` turns into
 * the presentation records (`buildPresentationDecisions`) and the debug record
 * (`buildLayoutDebugInfo`). Replaces the former name `LayoutDebugStageInput`.
 */
@:dataClass class LayoutRecordStageInput {
    public final text:String;
    public final fontDecisions:Array<FontDecision>;
    public final punctuationGlyphSubstitutor:ClreqPunctuationGlyphSubstitutor;
    public final substitutionRollbacks:std.SortedMap<TextRange, String>;
    public final shapingDecisions:Array<ShapingDecisionInfo>;
    public final metricDecisions:ReadOnlyArray<ClusterMetricDecision>;
    public final punctuationAtoms:Array<PunctuationAtom>;
    public final geometryDecisions:Array<ClusterGeometryDecisionInfo>;
    public final spacingPlan:PunctuationSpacingCompressionResult;
    public final attachedPunctuationBoundary:AttachedInlinePunctuationBoundaryResult;
    public final roleOverrideInfos:Array<RoleOverrideInfo>;
    public final laidOutLines:Array<LineBox>;
    public final lineSolution:LineSolution;
    public final clusters:Array<Cluster>;
    public final justificationPlans:Array<Null<JustificationPlan>>;
    public final autoSpaceDecisions:Array<AutoSpaceDecisionInfo>;
    public final edgeTrimDecisions:Array<LineEdgeTrimDecisionInfo>;
    public final decorationDecisions:Array<DecorationDecisionInfo>;
    public final decorationSegments:Array<DecorationSegmentInfo>;
    public final rubyDecisions:Array<RubyDecisionInfo>;
    public final bopomofoDecisions:Array<BopomofoDecisionInfo>;
    public final mandatoryBreakDecisions:Array<MandatoryBreakDecisionInfo>;
    public final maxLinesDecision:Null<MaxLinesDecisionInfo>;
    public final lineSpacingDecision:Null<LineSpacingDecisionInfo>;
    public final rubyLineHeightDecision:Null<RubyLineHeightDecisionInfo>;
    public final inlineObjectLineHeightDecision:Null<InlineObjectLineHeightDecisionInfo>;
    public final kinsokuDecision:KinsokuDecisionInfo;
    public final contextualKinsokuDecisions:Array<ContextualKinsokuDecisionInfo>;
    public final lineLengthGridDecision:LineLengthGridDecisionInfo;
    public final firstLineIndentDecision:FirstLineIndentDecisionInfo;
    public final inlineBoxDecisions:Array<InlineBoxDecisionInfo>;
    public final inlineObjectDecisions:Array<InlineObjectDecisionInfo>;
    public final inlineObjectPunctuationAttachmentDecisions:Array<InlineObjectPunctuationAttachmentDecisionInfo>;
    public final zeroWidthBreakDecisions:Array<ZeroWidthBreakDecisionInfo>;
    public final breakOpportunityDecisions:Array<BreakOpportunityDecisionInfo>;
    public final emergencyTrackingEligibilityDecisions:Array<EmergencyTrackingEligibilityDecisionInfo>;
    public final progressiveBreakOpportunities:std.SortedMap<Int, ProgressiveBreakOpportunity>;
    public final spacingCarrierAdvanceDecisions:Array<SpacingCarrierAdvanceDecisionInfo>;

    public function new(text:String, fontDecisions:Array<FontDecision>, punctuationGlyphSubstitutor:ClreqPunctuationGlyphSubstitutor,
            substitutionRollbacks:std.SortedMap<TextRange, String>, shapingDecisions:Array<ShapingDecisionInfo>, metricDecisions:ReadOnlyArray<ClusterMetricDecision>,
            punctuationAtoms:Array<PunctuationAtom>, geometryDecisions:Array<ClusterGeometryDecisionInfo>, spacingPlan:PunctuationSpacingCompressionResult,
            attachedPunctuationBoundary:AttachedInlinePunctuationBoundaryResult, roleOverrideInfos:Array<RoleOverrideInfo>, laidOutLines:Array<LineBox>,
            lineSolution:LineSolution, clusters:Array<Cluster>, justificationPlans:Array<Null<JustificationPlan>>,
            autoSpaceDecisions:Array<AutoSpaceDecisionInfo>, edgeTrimDecisions:Array<LineEdgeTrimDecisionInfo>,
            decorationDecisions:Array<DecorationDecisionInfo>, decorationSegments:Array<DecorationSegmentInfo>, rubyDecisions:Array<RubyDecisionInfo>,
            bopomofoDecisions:Array<BopomofoDecisionInfo>, mandatoryBreakDecisions:Array<MandatoryBreakDecisionInfo>,
            maxLinesDecision:Null<MaxLinesDecisionInfo>, lineSpacingDecision:Null<LineSpacingDecisionInfo>,
            rubyLineHeightDecision:Null<RubyLineHeightDecisionInfo>, inlineObjectLineHeightDecision:Null<InlineObjectLineHeightDecisionInfo>,
            kinsokuDecision:KinsokuDecisionInfo, contextualKinsokuDecisions:Array<ContextualKinsokuDecisionInfo>,
            lineLengthGridDecision:LineLengthGridDecisionInfo, firstLineIndentDecision:FirstLineIndentDecisionInfo,
            inlineBoxDecisions:Array<InlineBoxDecisionInfo>, inlineObjectDecisions:Array<InlineObjectDecisionInfo>,
            inlineObjectPunctuationAttachmentDecisions:Array<InlineObjectPunctuationAttachmentDecisionInfo>,
            zeroWidthBreakDecisions:Array<ZeroWidthBreakDecisionInfo>, breakOpportunityDecisions:Array<BreakOpportunityDecisionInfo>,
            emergencyTrackingEligibilityDecisions:Array<EmergencyTrackingEligibilityDecisionInfo>,
            progressiveBreakOpportunities:std.SortedMap<Int, ProgressiveBreakOpportunity>,
            ?spacingCarrierAdvanceDecisions:Array<SpacingCarrierAdvanceDecisionInfo>) {
        this.text = text;
        this.fontDecisions = fontDecisions;
        this.punctuationGlyphSubstitutor = punctuationGlyphSubstitutor;
        this.substitutionRollbacks = substitutionRollbacks;
        this.shapingDecisions = shapingDecisions;
        this.metricDecisions = metricDecisions;
        this.punctuationAtoms = punctuationAtoms;
        this.geometryDecisions = geometryDecisions;
        this.spacingPlan = spacingPlan;
        this.attachedPunctuationBoundary = attachedPunctuationBoundary;
        this.roleOverrideInfos = roleOverrideInfos;
        this.laidOutLines = laidOutLines;
        this.lineSolution = lineSolution;
        this.clusters = clusters;
        this.justificationPlans = justificationPlans;
        this.autoSpaceDecisions = autoSpaceDecisions;
        this.edgeTrimDecisions = edgeTrimDecisions;
        this.decorationDecisions = decorationDecisions;
        this.decorationSegments = decorationSegments;
        this.rubyDecisions = rubyDecisions;
        this.bopomofoDecisions = bopomofoDecisions;
        this.mandatoryBreakDecisions = mandatoryBreakDecisions;
        this.maxLinesDecision = maxLinesDecision;
        this.lineSpacingDecision = lineSpacingDecision;
        this.rubyLineHeightDecision = rubyLineHeightDecision;
        this.inlineObjectLineHeightDecision = inlineObjectLineHeightDecision;
        this.kinsokuDecision = kinsokuDecision;
        this.contextualKinsokuDecisions = contextualKinsokuDecisions;
        this.lineLengthGridDecision = lineLengthGridDecision;
        this.firstLineIndentDecision = firstLineIndentDecision;
        this.inlineBoxDecisions = inlineBoxDecisions;
        this.inlineObjectDecisions = inlineObjectDecisions;
        this.inlineObjectPunctuationAttachmentDecisions = inlineObjectPunctuationAttachmentDecisions;
        this.zeroWidthBreakDecisions = zeroWidthBreakDecisions;
        this.breakOpportunityDecisions = breakOpportunityDecisions;
        this.emergencyTrackingEligibilityDecisions = emergencyTrackingEligibilityDecisions;
        this.progressiveBreakOpportunities = progressiveBreakOpportunities;
        this.spacingCarrierAdvanceDecisions = spacingCarrierAdvanceDecisions == null ? [] : spacingCarrierAdvanceDecisions;
    }
}

class LayoutDebugAssembly {
    private static function repairCandidateToDecisionInfo(candidate:RepairCandidate, clusters:Array<Cluster>):LineRepairCandidateInfo {
        return new LineRepairCandidateInfo(candidate.kind, candidate.reasonCode, clusters[candidate.offenderClusterIndex].range, candidate.penalty,
            candidate.accepted, candidate.rejectionReason, candidate.targetClusterIndex, candidate.carriedClusterIndex, candidate.shrink,
            candidate.requiredShrink, candidate.availableCapacity);
    }

    private static function toPushInAllocations(allocations:Array<PushInAllocation>, clusters:Array<Cluster>):Array<LineRepairAllocationInfo> {
        final pushInAllocations = new Array<LineRepairAllocationInfo>();
        for (aIdx in 0...allocations.length) {
            final alloc = allocations[aIdx];
            pushInAllocations.push(new LineRepairAllocationInfo(clusters[alloc.clusterIndex].range, alloc.shrink, alloc.availableCapacity));
        }
        return pushInAllocations;
    }

    private static function repairOptionToDecisionInfo(repair:RepairOption, clusters:Array<Cluster>):LineRepairDecisionInfo {
        return switch (repair) {
            case PushIn(penalty, reason, offenderClusterIndex, allocations, totalShrink, totalAvailableCapacity):
                final pushInAllocations = toPushInAllocations(allocations, clusters);
                final colonIdx = reason.indexOf(":");
                final reasonCode = colonIdx >= 0 ? reason.substring(0, colonIdx) : reason;
                new LineRepairDecisionInfo("PushIn", reasonCode, clusters[offenderClusterIndex].range, penalty, offenderClusterIndex, null, totalShrink,
                    totalAvailableCapacity, pushInAllocations);
            case CarryPrevious(penalty, _, offenderClusterIndex, carriedClusterIndex):
                new LineRepairDecisionInfo("CarryPrevious", "ForbiddenAtLineStart", clusters[offenderClusterIndex].range, penalty, null, carriedClusterIndex);
            case LeaveRagged(penalty, _, offenderClusterIndex):
                new LineRepairDecisionInfo("LeaveRagged", "ForbiddenAtLineStart", clusters[offenderClusterIndex].range, penalty);
            case Hang(penalty, _, offenderClusterIndex):
                new LineRepairDecisionInfo("Hang", "ForbiddenAtLineStart", clusters[offenderClusterIndex].range, penalty);
            case CarryNext(penalty, _, movedClusterIndex):
                new LineRepairDecisionInfo("CarryNext", "ForbiddenAtLineEnd", clusters[movedClusterIndex].range, penalty, null, movedClusterIndex);
        };
    }

    private static function repairOptionName(repair:RepairOption):String {
        return switch (repair) {
            case PushIn(_, _, _, _, _, _): "PushIn";
            case Hang(_, _, _): "Hang";
            case CarryPrevious(_, _, _, _): "CarryPrevious";
            case CarryNext(_, _, _): "CarryNext";
            case LeaveRagged(_, _, _): "LeaveRagged";
        };
    }

    private static function progressiveBreakTierName(tier:org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier):String {
        if (tier == org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier.Whitespace)
            return "Whitespace";
        if (tier == org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier.Structural)
            return "Structural";
        if (tier == org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier.Syllable)
            return "Syllable";
        if (tier == org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier.WholeToken)
            return "WholeToken";
        if (tier == org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier.Emergency)
            return "Emergency";
        return "Unknown";
    }

    /** The font-decision records from `slot`, built from `stage` and stored on the first call. */
    private static function cachedFontDecisionInfos(stage:LayoutRecordStageInput,
            slot:LayoutMemoSlot<ReadOnlyArray<FontDecisionInfo>>):ReadOnlyArray<FontDecisionInfo> {
        return cachedFontDecisionInfosFromParts(stage.text, stage.fontDecisions, stage.punctuationGlyphSubstitutor, stage.substitutionRollbacks, slot);
    }

    /** The metric-decision records from `slot`, built from `stage` and stored on the first call. */
    private static function cachedMetricDecisionInfos(stage:LayoutRecordStageInput,
            slot:LayoutMemoSlot<ReadOnlyArray<MetricDecisionInfo>>):ReadOnlyArray<MetricDecisionInfo> {
        return cachedMetricDecisionInfosFromParts(stage.metricDecisions, slot);
    }

    /** The punctuation records from `slot`, built from `stage` and stored on the first call. */
    private static function cachedPunctuationDecisionInfos(stage:LayoutRecordStageInput,
            slot:LayoutMemoSlot<ReadOnlyArray<PunctuationDecisionInfo>>):ReadOnlyArray<PunctuationDecisionInfo> {
        return cachedPunctuationDecisionInfosFromParts(stage.punctuationAtoms, slot);
    }

    /**
     * Builds the font-decision records from raw parts. Kept separate from the slot cache so
     * boring converts the returned `Array` to `SharedSlice` at the `ReadOnlyArray` return boundary.
     */
    private static function fontDecisionInfosFromParts(text:String, fontDecisions:Array<FontDecision>,
            punctuationGlyphSubstitutor:ClreqPunctuationGlyphSubstitutor, substitutionRollbacks:std.SortedMap<TextRange, String>):ReadOnlyArray<FontDecisionInfo> {
        final fontDecisionsOut = new Array<FontDecisionInfo>();
        for (fIdx in 0...fontDecisions.length) {
            final decision = fontDecisions[fIdx];
            final clusterText = text.substring(decision.range.start, decision.range.end);
            final substitution = org.tiqian.layout.ContextualPunctuationDisplaySubstitution.ContextualPunctuationDisplaySubstitutionFns.substituteForRole(punctuationGlyphSubstitutor,
                clusterText, decision.role);
            var rollbackCause:Null<String> = null;
            for (i in 0...substitutionRollbacks.size()) {
                final k = substitutionRollbacks.keyAt(i);
                if (k.start >= decision.range.start && k.end <= decision.range.end) {
                    rollbackCause = substitutionRollbacks.valueAt(i);
                    break;
                }
            }
            final displayText = rollbackCause != null ? clusterText : substitution.displayText;
            final substitutionReason = rollbackCause != null ? (substitution.reason + ":" + rollbackCause) : substitution.reason;
            fontDecisionsOut.push(new FontDecisionInfo(decision.range, clusterText, displayText, Type.enumConstructor(decision.role), decision.candidate.key,
                decision.reason, substitutionReason));
        }
        return fontDecisionsOut;
    }

    /**
     * Builds the metric-decision records from raw parts. Kept separate from the slot cache so
     * boring converts the returned `Array` to `SharedSlice` at the `ReadOnlyArray` return boundary.
     */
    private static function metricDecisionInfosFromParts(metricDecisions:ReadOnlyArray<ClusterMetricDecision>):ReadOnlyArray<MetricDecisionInfo> {
        final metricDecisionsOut = new Array<MetricDecisionInfo>();
        for (mIdx in 0...metricDecisions.length) {
            final decision = metricDecisions[mIdx];
            metricDecisionsOut.push(new MetricDecisionInfo(decision.range, decision.sourceText, Type.enumConstructor(decision.request.role),
                decision.request.fontKey, decision.rawMetrics.ascent, decision.rawMetrics.descent, decision.rawMetrics.leading,
                Type.enumConstructor(decision.rawMetrics.source), decision.layoutMetrics.ascent, decision.layoutMetrics.descent,
                Type.enumConstructor(decision.layoutMetrics.baselineClass), Type.enumConstructor(decision.layoutMetrics.metricBox),
                Type.enumConstructor(decision.layoutMetrics.source), decision.layoutMetrics.reason));
        }
        return metricDecisionsOut;
    }

    /**
     * Builds the punctuation records from raw parts. Kept separate from the slot cache so
     * boring converts the returned `Array` to `SharedSlice` at the `ReadOnlyArray` return boundary.
     */
    private static function punctuationDecisionInfosFromParts(punctuationAtoms:Array<PunctuationAtom>):ReadOnlyArray<PunctuationDecisionInfo> {
        final punctuationDecisionsOut = new Array<PunctuationDecisionInfo>();
        for (pIdx in 0...punctuationAtoms.length) {
            final atom = punctuationAtoms[pIdx];
            punctuationDecisionsOut.push(new PunctuationDecisionInfo(atom.range, atom.char, Type.enumConstructor(atom.punctuationClass), atom.advance,
                atom.bodyWidth, atom.leadingGlue.natural, atom.trailingGlue.natural, Type.enumConstructor(atom.anchor), atom.inkBounds, atom.geometrySource,
                atom.policyBodyFloor, atom.inkWidth, atom.inkCenter, atom.inkContainmentBodyFloor, atom.inkContainmentApplied, atom.inkBoundsFallback,
                atom.haltAdvance, atom.haltValidation, atom.advanceExpansion, atom.glyphInlineShift, atom.glyphPlacementReason,
                atom.leadingGlueInitiallyConsumed, atom.trailingGlueInitiallyConsumed));
        }
        return punctuationDecisionsOut;
    }

    /**
     * The font-decision records from raw parts stored in `slot`, built on the first call.
     */
    private static function cachedFontDecisionInfosFromParts(text:String, fontDecisions:Array<FontDecision>,
            punctuationGlyphSubstitutor:ClreqPunctuationGlyphSubstitutor, substitutionRollbacks:std.SortedMap<TextRange, String>,
            slot:LayoutMemoSlot<ReadOnlyArray<FontDecisionInfo>>):ReadOnlyArray<FontDecisionInfo> {
        final cached = slot.value;
        final value:ReadOnlyArray<FontDecisionInfo> = cached != null ? cached
            : fontDecisionInfosFromParts(text, fontDecisions, punctuationGlyphSubstitutor, substitutionRollbacks);
        if (cached == null)
            slot.value = value;
        return value;
    }

    /**
     * The metric-decision records from raw parts stored in `slot`, built on the first call.
     */
    private static function cachedMetricDecisionInfosFromParts(metricDecisions:ReadOnlyArray<ClusterMetricDecision>,
            slot:LayoutMemoSlot<ReadOnlyArray<MetricDecisionInfo>>):ReadOnlyArray<MetricDecisionInfo> {
        final cached = slot.value;
        final value:ReadOnlyArray<MetricDecisionInfo> = cached != null ? cached : metricDecisionInfosFromParts(metricDecisions);
        if (cached == null)
            slot.value = value;
        return value;
    }

    /**
     * The punctuation records from raw parts stored in `slot`, built on the first call.
     */
    private static function cachedPunctuationDecisionInfosFromParts(punctuationAtoms:Array<PunctuationAtom>,
            slot:LayoutMemoSlot<ReadOnlyArray<PunctuationDecisionInfo>>):ReadOnlyArray<PunctuationDecisionInfo> {
        final cached = slot.value;
        final value:ReadOnlyArray<PunctuationDecisionInfo> = cached != null ? cached : punctuationDecisionInfosFromParts(punctuationAtoms);
        if (cached == null)
            slot.value = value;
        return value;
    }

    /**
     * Builds `LayoutPresentationDecisions` directly from only the presentation-relevant fields,
     * avoiding constructing `LayoutRecordStageInput` when `recordsDebugInfo == false`.
     * Uses the same memo slots as `buildLayoutDebugInfo` so ADR 0065 parity holds identically.
     */
    public static function buildPresentationDecisionsFromParts(text:String, fontDecisions:Array<FontDecision>,
            punctuationGlyphSubstitutor:ClreqPunctuationGlyphSubstitutor, substitutionRollbacks:std.SortedMap<TextRange, String>,
            shapingDecisions:Array<ShapingDecisionInfo>, metricDecisions:ReadOnlyArray<ClusterMetricDecision>, punctuationAtoms:Array<PunctuationAtom>,
            geometryDecisions:Array<ClusterGeometryDecisionInfo>, autoSpaceDecisions:Array<AutoSpaceDecisionInfo>,
            decorationDecisions:Array<DecorationDecisionInfo>, decorationSegments:Array<DecorationSegmentInfo>,
            rubyDecisions:Array<RubyDecisionInfo>, bopomofoDecisions:Array<BopomofoDecisionInfo>,
            lineSpacingDecision:Null<LineSpacingDecisionInfo>, zeroWidthBreakDecisions:Array<ZeroWidthBreakDecisionInfo>,
            spacingCarrierAdvanceDecisions:Array<SpacingCarrierAdvanceDecisionInfo>, fontDecisionInfosSlot:LayoutMemoSlot<ReadOnlyArray<FontDecisionInfo>>,
            metricDecisionInfosSlot:LayoutMemoSlot<ReadOnlyArray<MetricDecisionInfo>>,
            punctuationDecisionInfosSlot:LayoutMemoSlot<ReadOnlyArray<PunctuationDecisionInfo>>):LayoutPresentationDecisions {
        return new LayoutPresentationDecisions(cachedMetricDecisionInfosFromParts(metricDecisions, metricDecisionInfosSlot), geometryDecisions,
            autoSpaceDecisions, rubyDecisions, bopomofoDecisions,
            cachedFontDecisionInfosFromParts(text, fontDecisions, punctuationGlyphSubstitutor, substitutionRollbacks, fontDecisionInfosSlot),
            shapingDecisions, cachedPunctuationDecisionInfosFromParts(punctuationAtoms, punctuationDecisionInfosSlot), decorationDecisions,
            decorationSegments, zeroWidthBreakDecisions, lineSpacingDecision, spacingCarrierAdvanceDecisions);
    }

    /**
     * The presentation records of one layout (`LayoutResult.presentation`). The font, metric and
     * punctuation records come from the same memo slots as `buildLayoutDebugInfo` reads, so a
     * layout that also records debug information shares every list between both records.
     */
    public static function buildPresentationDecisions(stage:LayoutRecordStageInput, fontDecisionInfosSlot:LayoutMemoSlot<ReadOnlyArray<FontDecisionInfo>>,
            metricDecisionInfosSlot:LayoutMemoSlot<ReadOnlyArray<MetricDecisionInfo>>,
            punctuationDecisionInfosSlot:LayoutMemoSlot<ReadOnlyArray<PunctuationDecisionInfo>>):LayoutPresentationDecisions {
        return buildPresentationDecisionsFromParts(stage.text, stage.fontDecisions, stage.punctuationGlyphSubstitutor, stage.substitutionRollbacks,
            stage.shapingDecisions, stage.metricDecisions, stage.punctuationAtoms, stage.geometryDecisions, stage.autoSpaceDecisions,
            stage.decorationDecisions, stage.decorationSegments, stage.rubyDecisions, stage.bopomofoDecisions, stage.lineSpacingDecision,
            stage.zeroWidthBreakDecisions, stage.spacingCarrierAdvanceDecisions, fontDecisionInfosSlot, metricDecisionInfosSlot,
            punctuationDecisionInfosSlot);
    }

    /**
     * Assembles the debug record of one layout. `fontDecisionInfosSlot`, `metricDecisionInfosSlot`
     * and `punctuationDecisionInfosSlot` are the slots of the same names in the prep's
     * `WidthIndependentLayoutMemo`: the annotation's memo when the stage input comes from the base
     * shaping stage, so the font-decision, metric-decision and punctuation records are built once
     * per paragraph. The stage's `metricDecisions` and `punctuationAtoms` come from that memo's
     * `metricDecisions` and `shapedBase` slots, so a filled slot always matches them.
     *
     * The function takes the line breaker's strategy name and those slots instead of the engine
     * and the whole memo. boring's Rust target projects the last class parameter of a static
     * function that receives the engine into the fields the function reads (`scanFieldProjections`
     * in the Rust compiler); with the memo as that parameter, the memo's fields were attributed to
     * the engine of `LineAdjustmentStage.finishParagraphLayout`.
     */
    public static function buildLayoutDebugInfo(lineBreakerStrategyName:String, stage:LayoutRecordStageInput,
            fontDecisionInfosSlot:LayoutMemoSlot<ReadOnlyArray<FontDecisionInfo>>, metricDecisionInfosSlot:LayoutMemoSlot<ReadOnlyArray<MetricDecisionInfo>>,
            punctuationDecisionInfosSlot:LayoutMemoSlot<ReadOnlyArray<PunctuationDecisionInfo>>):LayoutDebugInfo {
        final fontDecisionsOut = cachedFontDecisionInfos(stage, fontDecisionInfosSlot);
        final metricDecisionsOut = cachedMetricDecisionInfos(stage, metricDecisionInfosSlot);
        final punctuationDecisionsOut = cachedPunctuationDecisionInfos(stage, punctuationDecisionInfosSlot);

        final spacingDecisionsOut = new Array<SpacingDecisionInfo>();
        for (sIdx in 0...stage.spacingPlan.adjustments.length) {
            final adjustment = stage.spacingPlan.adjustments[sIdx];
            spacingDecisionsOut.push(new SpacingDecisionInfo(adjustment.range, adjustment.leftChar, adjustment.rightChar, adjustment.naturalInnerGlue,
                adjustment.adjustedInnerGlue, adjustment.reduction, adjustment.reductionTargetRange, adjustment.reason));
        }
        for (apbIdx in 0...stage.attachedPunctuationBoundary.decisions.length) {
            spacingDecisionsOut.push(stage.attachedPunctuationBoundary.decisions[apbIdx]);
        }

        final lineDecisionsOut = new Array<LineDecisionInfo>();
        final minLineCount = stage.laidOutLines.length < stage.lineSolution.lines.length ? stage.laidOutLines.length : stage.lineSolution.lines.length;
        for (lineIndex in 0...minLineCount) {
            final line = stage.laidOutLines[lineIndex];
            final candidate = stage.lineSolution.lines[lineIndex];

            final repairName = candidate.repair != null ? repairOptionName(candidate.repair) : null;
            final repairPenalty = candidate.repair != null ? RepairOptions.penalty(candidate.repair) : 0;
            final repairDecision = candidate.repair != null ? repairOptionToDecisionInfo(candidate.repair, stage.clusters) : null;

            final repairCandidatesOut = new Array<LineRepairCandidateInfo>();
            for (rcIdx in 0...candidate.repairCandidates.length) {
                repairCandidatesOut.push(repairCandidateToDecisionInfo(candidate.repairCandidates[rcIdx], stage.clusters));
            }

            final notes = [
                "index:" + lineIndex,
                "end:" + Std.string(line.endReason),
                "natural:" + line.naturalWidth,
                "adjusted:" + line.adjustedWidth,
                "visual:" + line.visualWidth
            ];
            final nextCluster = candidate.clusterRange.end + 1;
            final opp = stage.progressiveBreakOpportunities.get(nextCluster);
            if (opp != null) {
                notes.push("technical-break:" + progressiveBreakTierName(opp.tier));
            }
            if (candidate.repair != null) {
                notes.push("repair-reason:" + RepairOptions.reason(candidate.repair));
            }
            final plan = lineIndex < stage.justificationPlans.length ? stage.justificationPlans[lineIndex] : null;
            if (plan != null && plan.fallbackReason != null) {
                notes.push("justify-fallback:" + plan.fallbackReason);
            }

            lineDecisionsOut.push(new LineDecisionInfo(line.range, lineBreakerStrategyName, repairName, repairPenalty, repairDecision,
                repairCandidatesOut, notes));
        }

        final justificationDecisionsOut = new Array<JustificationDecisionInfo>();
        for (i in 0...stage.lineSolution.lines.length) {
            final candidate = stage.lineSolution.lines[i];
            final plan = i < stage.justificationPlans.length ? stage.justificationPlans[i] : null;
            if (plan != null && (plan.allocations.length > 0 || plan.deficitBefore > 0.0)) {
                final allocationsOut = new Array<JustificationAllocationInfo>();
                for (aIdx in 0...plan.allocations.length) {
                    final alloc = plan.allocations[aIdx];
                    allocationsOut.push(new JustificationAllocationInfo(stage.clusters[alloc.targetClusterIndex].range, Type.enumConstructor(alloc.kind),
                        alloc.priority, alloc.delta, alloc.reason));
                }
                justificationDecisionsOut.push(new JustificationDecisionInfo(candidate.sourceRange, plan.deficitBefore, plan.unfilledDeficit, allocationsOut));
            }
        }

        return new LayoutDebugInfo(stage.maxLinesDecision, metricDecisionsOut, stage.geometryDecisions, stage.autoSpaceDecisions, stage.rubyDecisions,
            stage.bopomofoDecisions, fontDecisionsOut, stage.shapingDecisions, punctuationDecisionsOut, spacingDecisionsOut, stage.roleOverrideInfos,
            lineDecisionsOut, justificationDecisionsOut, stage.edgeTrimDecisions, stage.decorationDecisions, stage.decorationSegments,
            stage.mandatoryBreakDecisions, stage.lineSpacingDecision, stage.rubyLineHeightDecision, stage.inlineObjectLineHeightDecision,
            stage.kinsokuDecision, stage.contextualKinsokuDecisions, stage.lineLengthGridDecision, stage.firstLineIndentDecision, stage.inlineBoxDecisions,
            stage.inlineObjectDecisions, stage.inlineObjectPunctuationAttachmentDecisions, stage.zeroWidthBreakDecisions, stage.breakOpportunityDecisions,
            stage.emergencyTrackingEligibilityDecisions, stage.spacingCarrierAdvanceDecisions);
    }
}
