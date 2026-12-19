package org.tiqian.layout;

import org.tiqian.clreq.KinsokuLevel;
import org.tiqian.core.BreakOpportunityDecisionInfo;
import org.tiqian.core.IntRange;
import org.tiqian.core.UnicodeEastAsianSpacing;
import org.tiqian.font.FontRole;
import org.tiqian.layout.LineBreakPlanningStage.ParagraphLayoutPrep;
import org.tiqian.layout.UnicodePunctuationBoundaryResolver.UnicodePunctuationBoundaries;
import org.tiqian.layout.cache.LayoutMemoSlot;
import org.tiqian.linebreak.BreakKind;
import org.tiqian.linebreak.BreakOpportunity;
import org.tiqian.linebreak.BreakOpportunity.BreakConstraint;
import org.tiqian.linebreak.Uax14LineBreakAnalyzer;
import std.ReadOnlyArray;
import std.SortedSet;

/** One annotation fixes the source and locale, even when the measure forces reshaping. */
class UnicodeSourceBreaks {
    public final ordinary:LayoutMemoSlot<UnicodeBreakSequence>;
    public final strict:LayoutMemoSlot<UnicodeBreakSequence>;

    public function new() {
        ordinary = new LayoutMemoSlot<UnicodeBreakSequence>();
        strict = new LayoutMemoSlot<UnicodeBreakSequence>();
    }
}

/** The sequence remains immutable for the lifetime of the paragraph annotation. */
class UnicodeBreakSequence {
    public final points:ReadOnlyArray<BreakOpportunity>;

    public function new(text:String, chinese:Bool, strict:Bool) {
        points = new Uax14LineBreakAnalyzer(chinese, strict).analyze(text);
    }
}

/** Projection of source opportunities onto one shaping result. Only CJ depends on strictness. */
class Uax14BaseBoundary {
    public final punctuation:UnicodePunctuationBoundaries;
    public final groups:BoundaryGroups;
    public final decisions:Array<BreakOpportunityDecisionInfo>;
    public final recordsDebugInfo:Bool;

    public static function resolve(prep:ParagraphLayoutPrep, recordsDebugInfo:Bool):Uax14BaseBoundary {
        final memo = prep.layoutMemo;
        final strict = prep.resolvedKinsoku.level == KinsokuLevel.Strict;
        final slot = strict ? memo.strictBoundaries : memo.ordinaryBoundaries;
        final cached = slot.value;
        if (cached != null && (!recordsDebugInfo || cached.recordsDebugInfo))
            return cached;
        final source = strict ? memo.sourceBreaks.strict : memo.sourceBreaks.ordinary;
        final sequence = sourceSequence(prep, source, strict);
        final plan = new Uax14BaseBoundary(prep, sequence.points, recordsDebugInfo);
        slot.value = plan;
        return plan;
    }

    static function sourceSequence(prep:ParagraphLayoutPrep, source:LayoutMemoSlot<UnicodeBreakSequence>, strict:Bool):UnicodeBreakSequence {
        final cached = source.value;
        if (cached != null)
            return cached;
        final sequence = new UnicodeBreakSequence(prep.text, UnicodeEastAsianSpacing.isChineseLanguageContext(prep.input.textStyle.locale), strict);
        source.value = sequence;
        return sequence;
    }

    static function clreqControlsEdge(constraint:BreakConstraint, left:FontRole, right:FontRole):Bool {
        return switch (constraint) {
            case BeforeClosing, BeforeInfix, BeforePunctuation, BeforeQuote: right == FontRole.CjkPunctuation;
            case AfterOpening, AfterQuote: left == FontRole.CjkPunctuation;
            case BetweenQuotes: left == FontRole.CjkPunctuation || right == FontRole.CjkPunctuation;
            case General, BeforeMandatory, BeforeSpace: false;
        };
    }

    private function new(prep:ParagraphLayoutPrep, points:ReadOnlyArray<BreakOpportunity>, recordsDebugInfo:Bool) {
        final clusters = prep.naturalClusters;
        final roles = prep.clusterRoles;
        punctuation = UnicodePunctuationBoundaryResolver.resolveUnicodePunctuationBoundaries(prep.text, clusters, roles, prep.quotePairs, points);
        final trace = prep.breakOpportunityDecisions.copy();
        final overrides = SortedSet.builder();
        for (d in 0...trace.length) {
            final cuts = trace[d].breakOffsets;
            for (j in 0...cuts.length)
                overrides.put(cuts[j]);
        }
        final segmentBreaks = overrides.build();
        final hyphens = prep.hyphenOffsets;
        final progressive = prep.progressiveBreakOffsets;
        final zeroWidth = prep.zeroWidthBreakClusters;
        final mandatory = prep.mandatoryBreakClusters;
        final protectedEdges:Array<IntRange> = [];
        final spaces = SortedSet.builder();
        var cursor = 0;
        for (i in 1...clusters.length) {
            final offset = clusters[i].range.start;
            while (cursor < points.length && points[cursor].index < offset)
                cursor++;
            if (cursor == points.length || points[cursor].index != offset)
                continue;
            final point = points[cursor];
            final authored = zeroWidth.has(i - 1) || mandatory.has(i - 1);
            final tailored = point.kind == BreakKind.Forbidden && clreqControlsEdge(point.constraint, roles[i - 1], roles[i]);
            final explicitCut = segmentBreaks.has(offset) || hyphens.has(offset) || progressive.has(offset);
            final blocked = point.kind == BreakKind.Forbidden && !authored && !tailored && !explicitCut;
            if (blocked) {
                protectedEdges.push(new IntRange(i - 1, i));
                if (point.constraint == BeforeSpace)
                    spaces.put(i);
            }
            if (recordsDebugInfo) {
                final tier = authored ? "Authored" : (explicitCut ? "SegmentBreak" : (tailored ? "CLREQ" : Std.string(point.kind)));
                trace.push(new BreakOpportunityDecisionInfo(clusters[i - 1].range, clusters[i - 1].text, blocked ? [] : [offset],
                    "Uax14BaseBoundary:" + point.reason, tier));
            }
        }
        groups = new BoundaryGroups(protectedEdges, mandatory, spaces.build());
        decisions = trace;
        this.recordsDebugInfo = recordsDebugInfo;
    }
}
