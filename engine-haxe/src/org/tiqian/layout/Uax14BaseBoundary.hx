package org.tiqian.layout;

import org.tiqian.clreq.KinsokuLevel;
import org.tiqian.core.BreakOpportunityDecisionInfo;
import org.tiqian.core.IntRange;
import org.tiqian.font.FontRole;
import org.tiqian.layout.LineBreakPlanningStage.ParagraphLayoutPrep;
import org.tiqian.linebreak.BreakKind;
import org.tiqian.linebreak.Uax14LineBreakAnalyzer;

/** Project scalar boundaries onto shaped clusters without splitting a glyph run. */
class Uax14BaseBoundary {
    // Defer only the punctuation edge governed by CLREQ. A punctuation
    // neighbour must not cancel a joiner, glue, or small-kana constraint.
    private static function clreqControlsEdge(reason:String, left:FontRole, right:FontRole):Bool {
        if (reason == "LB13" || reason == "LB15b" || reason == "LB15d" || reason == "LB21" || reason == "LB22")
            return right == FontRole.CjkPunctuation;
        if (reason == "LB14" || reason == "LB15a")
            return left == FontRole.CjkPunctuation;
        if (reason == "LB19" || reason == "LB19a")
            return left == FontRole.CjkPunctuation || right == FontRole.CjkPunctuation;
        return false;
    }

    public static function append(prep:ParagraphLayoutPrep, ranges:Array<IntRange>, recordsDebugInfo:Bool):Array<BreakOpportunityDecisionInfo> {
        final decisions = prep.breakOpportunityDecisions.copy();
        final clusters = prep.naturalClusters;
        if (clusters.length < 2)
            return decisions;
        final chinese = org.tiqian.core.UnicodeEastAsianSpacing.isChineseLanguageContext(prep.input.textStyle.locale);
        final overrides = std.SortedSet.builder();
        for (d in 0...decisions.length) {
            final cuts = decisions[d].breakOffsets;
            for (j in 0...cuts.length)
                overrides.put(cuts[j]);
        }
        final segmentBreaks = overrides.build();
        final analyzer = new Uax14LineBreakAnalyzer(chinese, prep.resolvedKinsoku.level == KinsokuLevel.Strict);
        final breaks = analyzer.analyze(prep.text);
        // Bind paragraph data once so Rust does not clone each field per edge.
        final roles = prep.clusterRoles;
        final hyphens = prep.hyphenOffsets;
        final progressive = prep.progressiveBreakOffsets;
        final zeroWidth = prep.zeroWidthBreakClusters;
        final mandatory = prep.mandatoryBreakClusters;
        var cursor = 0;
        for (i in 1...clusters.length) {
            final offset = clusters[i].range.start;
            while (cursor < breaks.length && breaks[cursor].index < offset)
                cursor++;
            if (cursor == breaks.length || breaks[cursor].index != offset)
                continue;
            final point = breaks[cursor];
            if (recordsDebugInfo) {
                final range = clusters[i - 1].range;
                final allowed:Array<Int> = point.kind == BreakKind.Forbidden ? [] : [offset];
                decisions.push(new BreakOpportunityDecisionInfo(range, clusters[i - 1].text, allowed, "Uax14BaseBoundary:" + point.reason, Std.string(point.kind)));
            }
            if (point.kind != BreakKind.Forbidden || segmentBreaks.has(offset) || hyphens.has(offset) || progressive.has(offset))
                continue;
            if (clreqControlsEdge(point.reason, roles[i - 1], roles[i]))
                continue;
            if (zeroWidth.has(i - 1) || mandatory.has(i - 1))
                continue;
            ranges.push(new IntRange(i - 1, i));
        }
        return decisions;
    }
}
