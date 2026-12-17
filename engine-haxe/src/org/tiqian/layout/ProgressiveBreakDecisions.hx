package org.tiqian.layout;

using org.tiqian.layout.ProgressiveBreakTierPriority;

using std.Functional;

import org.tiqian.core.Cluster;
import org.tiqian.core.IntRange;
import org.tiqian.core.TextRange;
import std.SortedMap;
import std.SortedSet;

/** Ordered fallback tier for a break inside one progressive technical span. */
enum ProgressiveBreakTier {
    Whitespace;
    Structural;
    Syllable;
    WholeToken;
    Emergency;
}

/** One cluster boundary exposed by a line-break span. */
@:dataClass class ProgressiveBreakOpportunity {
    public final tier:ProgressiveBreakTier;
    public final spanRange:TextRange;

    /** Bounded positive glue owned by the source whitespace immediately before this boundary. */
    public final precedingWhitespaceStretchCapacity:Float;

    public function new(tier:ProgressiveBreakTier, spanRange:TextRange, ?precedingWhitespaceStretchCapacity:Null<Float>) {
        this.tier = tier;
        this.spanRange = spanRange;
        this.precedingWhitespaceStretchCapacity = precedingWhitespaceStretchCapacity == null ? 0.0 : precedingWhitespaceStretchCapacity;
    }
}

/** Progressive technical break selection and its supporting decisions. */
class ProgressiveBreakDecisions {
    public static inline final PROGRESSIVE_TECHNICAL_VISIBLE_STRETCH_FRACTION:Float = 0.0;

    public static function decideProgressiveBreak(lineStart:Int, overflowAt:Int, opportunities:SortedMap<Int, ProgressiveBreakOpportunity>,
            ?adjustedClusters:Null<Array<Cluster>>, ?lineLimit:Null<Float>, ?cjkInterCharBoundaries:Null<SortedSet<Int>>, ?maxCjkStretchPerGap:Null<Float>,
            ?sinoWesternBoundaries:Null<SortedSet<Int>>, ?sinoWesternStretchCap:Null<Float>):Int {
        final limit = lineLimit == null ? Math.POSITIVE_INFINITY : lineLimit;
        final cjk = cjkInterCharBoundaries == null ? SortedSet.builder().build() : cjkInterCharBoundaries;
        final max = maxCjkStretchPerGap == null ? Math.POSITIVE_INFINITY : maxCjkStretchPerGap;
        final sino = sinoWesternBoundaries == null ? SortedSet.builder().build() : sinoWesternBoundaries;
        final cap = sinoWesternStretchCap == null ? 0.0 : sinoWesternStretchCap;
        final active = opportunities.get(overflowAt);
        if (active == null)
            return overflowAt;
        final bestPriority = progressiveBreakPriorityForLine(lineStart, overflowAt, active, opportunities, adjustedClusters, limit, cjk, max, sino, cap);
        var best:Null<Int> = null;
        var boundary = lineStart + 1;
        while (boundary <= overflowAt) {
            final o = opportunities.get(boundary);
            if (o != null
                && o.spanRange.start == active.spanRange.start
                && o.spanRange.end == active.spanRange.end
                && o.tier.priority() == bestPriority
                && (best == null || boundary > best))
                best = boundary;
            boundary++;
        }
        return best == null ? overflowAt : best;
    }

    public static function progressiveCandidateAllowed(lineStart:Int, rawGreedy:Int, candidateEnd:Int,
            opportunities:SortedMap<Int, ProgressiveBreakOpportunity>, ?adjustedClusters:Null<Array<Cluster>>, ?lineLimit:Null<Float>,
            ?cjkInterCharBoundaries:Null<SortedSet<Int>>, ?maxCjkStretchPerGap:Null<Float>, ?sinoWesternBoundaries:Null<SortedSet<Int>>,
            ?sinoWesternStretchCap:Null<Float>):Bool {
        final limit = lineLimit == null ? Math.POSITIVE_INFINITY : lineLimit;
        final cjk = cjkInterCharBoundaries == null ? SortedSet.builder().build() : cjkInterCharBoundaries;
        final max = maxCjkStretchPerGap == null ? Math.POSITIVE_INFINITY : maxCjkStretchPerGap;
        final sino = sinoWesternBoundaries == null ? SortedSet.builder().build() : sinoWesternBoundaries;
        final cap = sinoWesternStretchCap == null ? 0.0 : sinoWesternStretchCap;
        final active = opportunities.get(rawGreedy);
        if (active == null)
            return true;
        final candidate = opportunities.get(candidateEnd);
        if (candidate == null) {
            if (adjustedClusters == null || candidateEnd < 0 || candidateEnd >= adjustedClusters.length)
                return true;
            final source = adjustedClusters[candidateEnd].range.start;
            return source <= active.spanRange.start || source >= active.spanRange.end;
        }
        if (candidate.spanRange.start != active.spanRange.start || candidate.spanRange.end != active.spanRange.end)
            return true;
        if (candidateEnd > rawGreedy)
            return candidate.tier.priority() <= active.tier.priority();
        final selected = decideProgressiveBreak(lineStart, rawGreedy, opportunities, adjustedClusters, limit, cjk, max, sino, cap);
        return candidateEnd == selected;
    }

    private static function progressiveBreakPriorityForLine(lineStart:Int, overflowAt:Int, active:ProgressiveBreakOpportunity,
            opportunities:SortedMap<Int, ProgressiveBreakOpportunity>, adjustedClusters:Null<Array<Cluster>>, lineLimit:Float,
            cjkInterCharBoundaries:SortedSet<Int>, maxCjkStretchPerGap:Float, sinoWesternBoundaries:SortedSet<Int>, sinoWesternStretchCap:Float):Int {
        final prioritiesBuilder = SortedSet.builder();
        var i = lineStart + 1;
        while (i <= overflowAt) {
            final o = opportunities.get(i);
            if (o != null && o.spanRange.start == active.spanRange.start && o.spanRange.end == active.spanRange.end)
                prioritiesBuilder.put(o.tier.priority());
            i++;
        }
        final priorities = prioritiesBuilder.build();
        if (priorities.size() == 0)
            return active.tier.priority();
        if (adjustedClusters == null || !Math.isFinite(lineLimit) || !Math.isFinite(maxCjkStretchPerGap))
            return priorities.at(0);
        final stretch = maxCjkStretchPerGap * PROGRESSIVE_TECHNICAL_VISIBLE_STRETCH_FRACTION;
        var least = priorities.at(0);
        var density = Math.POSITIVE_INFINITY;
        var leastBoundary = lineStart + 1;
        var pi = 0;
        while (pi < priorities.size()) {
            final priority = priorities.at(pi);
            var b = 0;
            i = lineStart + 1;
            while (i <= overflowAt) {
                final o = opportunities.get(i);
                if (o != null
                    && o.spanRange.start == active.spanRange.start
                    && o.spanRange.end == active.spanRange.end
                    && o.tier.priority() == priority)
                    b = i;
                i++;
            }
            if (b == 0) {
                pi++;
                continue;
            }
            final d = progressiveCandidateStretchDensity(lineStart, b, opportunities, adjustedClusters, lineLimit, cjkInterCharBoundaries,
                sinoWesternBoundaries, sinoWesternStretchCap);
            if (d < density) {
                density = d;
                least = priority;
                leastBoundary = b;
            }
            if (d <= stretch)
                return priority;
            pi++;
        }
        var emergency = 0;
        i = lineStart + 1;
        while (i <= overflowAt) {
            final o = opportunities.get(i);
            if (o != null
                && o.spanRange.start == active.spanRange.start
                && o.spanRange.end == active.spanRange.end
                && o.tier == ProgressiveBreakTier.Emergency)
                emergency = i;
            i++;
        }
        return emergency != 0 && emergency >= leastBoundary ? ProgressiveBreakTierPriority.priority(ProgressiveBreakTier.Emergency) : least;
    }

    private static function progressiveCandidateStretchDensity(lineStart:Int, boundary:Int, opportunities:SortedMap<Int, ProgressiveBreakOpportunity>,
            adjustedClusters:Array<Cluster>, lineLimit:Float, cjkInterCharBoundaries:SortedSet<Int>, sinoWesternBoundaries:SortedSet<Int>,
            sinoWesternStretchCap:Float):Float {
        var width = 0.0;
        var i = lineStart;
        while (i < boundary) {
            width += adjustedClusters[i].advance;
            i++;
        }
        final deficit = Math.max(lineLimit - width, 0);
        var technical = 0.0;
        i = lineStart + 1;
        while (i < boundary) {
            final o = opportunities.get(i);
            if (o != null && o.tier == ProgressiveBreakTier.Whitespace)
                technical += o.precedingWhitespaceStretchCapacity;
            i++;
        }
        var sino = 0;
        i = lineStart + 1;
        while (i < boundary) {
            if (sinoWesternBoundaries.has(i))
                sino++;
            i++;
        }
        final cjkDeficit = Math.max(deficit - technical - sino * sinoWesternStretchCap, 0);
        final active = opportunities.get(boundary);
        var units = 0;
        if (active != null) {
            i = lineStart;
            while (i < boundary) {
                final c = adjustedClusters[i];
                if (c.range.start >= active.spanRange.start && c.range.end <= active.spanRange.end && !hasWhitespaceUnit(c.text))
                    units += c.text.length;
                i++;
            }
        }
        final technicalGaps = Math.max(units - 1, 0);
        if (technicalGaps > 0)
            return cjkDeficit / technicalGaps;
        var gaps = 0;
        i = lineStart + 1;
        while (i < boundary) {
            if (cjkInterCharBoundaries.has(i))
                gaps++;
            i++;
        }
        return gaps == 0 ? cjkDeficit : cjkDeficit / gaps;
    }

    /** True when any UTF-16 unit is whitespace under the JVM union
     * (Character.isWhitespace union Character.isSpaceChar). */
    private static function hasWhitespaceUnit(s:String):Bool {
        var i = 0;
        while (i < s.length) {
            final c = s.charCodeAt(i);
            if ((c >= 0x0009 && c <= 0x000D) || (c >= 0x001C && c <= 0x0020) || c == 0x00A0 || c == 0x1680 || (c >= 0x2000 && c <= 0x200A) || c == 0x2028
                || c == 0x2029 || c == 0x202F || c == 0x205F || c == 0x3000)
                return true;
            i++;
        }
        return false;
    }

    public static function decideHyphenBreak(lineStart:Int, overflowAt:Int, adjustedClusters:Array<Cluster>, lineLimit:Float,
            hyphenBreakClusters:SortedSet<Int>, cjkInterCharBoundaries:SortedSet<Int>, maxCjkStretchPerGap:Float, ?sinoWesternBoundaries:Null<SortedSet<Int>>,
            ?sinoWesternStretchCap:Null<Float>):Int {
        final sino = sinoWesternBoundaries == null ? SortedSet.builder().build() : sinoWesternBoundaries;
        final cap = sinoWesternStretchCap == null ? 0.0 : sinoWesternStretchCap;
        if (!hyphenBreakClusters.has(overflowAt))
            return overflowAt;
        var whole = overflowAt;
        while (whole > lineStart && hyphenBreakClusters.has(whole))
            whole--;
        if (whole <= lineStart)
            return overflowAt;
        var width = 0.0;
        var k = lineStart;
        while (k < whole) {
            width += adjustedClusters[k].advance;
            k++;
        }
        final deficit = lineLimit - width;
        if (deficit <= 0)
            return whole;
        var sw = 0;
        k = lineStart + 1;
        while (k < whole) {
            if (sino.has(k))
                sw++;
            k++;
        }
        final cjk = Math.max(deficit - sw * cap, 0);
        var gaps = 0;
        k = lineStart + 1;
        while (k < whole) {
            if (cjkInterCharBoundaries.has(k))
                gaps++;
            k++;
        }
        return gaps == 0 || cjk / gaps > maxCjkStretchPerGap ? overflowAt : whole;
    }

    public static function adjustBreakForLineEnd(breakAt:Int, lineStart:Int, forbiddenLineEndClusters:SortedSet<Int>,
            ?ranges:UnbreakableRanges):Int {
        var b = breakAt;
        while (b - 1 > lineStart && forbiddenLineEndClusters.has(b - 1)) {
            b--;
            if (ranges != null)
                b = adjustBreakForUnbreakables(b, lineStart, ranges);
        }
        return b;
    }

    @:topLevel
    public static function lineLimit(maxWidth:Float, firstLineIndent:Float, lineStartCluster:Int):Float
        return lineStartCluster == 0 ? maxWidth - firstLineIndent : maxWidth;

    public static function adjustBreakForUnbreakables(breakAt:Int, lineStart:Int, unbreakableRanges:UnbreakableRanges):Int {
        return unbreakableRanges.retreat(breakAt, lineStart);
    }
}

@:dataClass class ShrinkOpportunity {
    public final clusterIndex:Int;
    public final tier:Int;
    public final capacity:Float;
    public final channel:ShrinkChannel;
    public final lineEndOnly:Bool;

    public function new(clusterIndex:Int, tier:Int, capacity:Float, channel:ShrinkChannel, ?lineEndOnly:Null<Bool>) {
        this.clusterIndex = clusterIndex;
        this.tier = tier;
        this.capacity = capacity;
        this.channel = channel;
        this.lineEndOnly = lineEndOnly == null ? false : lineEndOnly;
    }
}

enum ShrinkChannel {
    TrailingGlue;
    LeadingGlue;
    LeadingAndTrailingGlue;
    RawAdvance;
}

/** All breakers and repairs consult the same two layers. In an overwide
 * word only the Unicode layer may yield before the last-resort forced break. */
class UnbreakableRanges {
    final project:BoundaryGroups;
    final base:BoundaryGroups;

    public function new(ranges:Array<IntRange>, ?base:BoundaryGroups) {
        this.base = base == null ? BoundaryGroups.Empty : base;
        project = ranges.length == 0 ? BoundaryGroups.Empty : new BoundaryGroups(ranges);
    }

    public function emergencyBoundary(breakAt:Int, lineStart:Int):Int {
        final protectedGroup = project.across(breakAt);
        return protectedGroup != null && protectedGroup.start > lineStart ? protectedGroup.start : breakAt;
    }

    public function containsBoundary(candidate:Int):Bool {
        return project.across(candidate) != null || base.across(candidate) != null;
    }

    public function retreat(breakAt:Int, lineStart:Int):Int {
        var candidate = breakAt;
        while (candidate > lineStart) {
            final prior = candidate;
            final projectGroup = project.across(candidate);
            if (projectGroup != null)
                candidate = projectGroup.start;
            final unicodeGroup = base.across(candidate);
            if (unicodeGroup != null)
                candidate = unicodeGroup.start;
            if (candidate == prior)
                return candidate;
        }
        return emergencyBoundary(breakAt, lineStart);
    }

    /** Find the end of the transitive group, including overlaps between layers.
     * A mandatory suffix travels with its preceding cluster during repair. */
    public function groupEnd(start:Int, lineEnd:Int):Null<Int> {
        var end = start;
        while (end <= lineEnd) {
            if (base.beforeMandatory.has(end + 1))
                return end;
            final prior = end;
            final projectGroup = project.across(end + 1);
            if (projectGroup != null)
                end = projectGroup.end;
            final unicodeGroup = base.across(end + 1);
            if (unicodeGroup != null)
                end = unicodeGroup.end;
            if (end == prior)
                return end;
        }
        return null;
    }

    /** A measured impossible-width attachment may continue hanging inside
     * its own run, or end before ordinary space. Never relax glue or joiners. */
    public function allowsHangAfter(index:Int, attachments:Array<IntRange>):Bool {
        if (!containsBoundary(index + 1) || base.beforeMandatory.has(index + 1))
            return true;
        for (i in 0...attachments.length) {
            final run = attachments[i];
            if (index >= run.start && index < run.end)
                return true;
            if (index == run.end && base.beforeSpaces.has(index + 1) && project.across(index + 1) == null)
                return true;
        }
        return false;
    }

    public static final Empty = new UnbreakableRanges([]);
}
