package org.tiqian.layout;

import org.tiqian.core.IntRange;
import std.SortedMap;
import std.SortedSet;

/** Closed cluster spans. Two spans sharing a cluster form one indivisible group. */
@:mainOnly
class BoundaryGroups {
    // Keep the search bound separately: the Rust target copies an array field for .length.
    final count:Int;
    final groups:Array<IntRange>;
    public final beforeMandatory:SortedSet<Int>;
    public final beforeSpaces:SortedSet<Int>;

    public function new(spans:Array<IntRange>, ?beforeMandatory:SortedSet<Int>, ?beforeSpaces:SortedSet<Int>) {
        final merged = buildGroups(spans);
        final size = merged.length;
        count = size;
        groups = merged;
        this.beforeMandatory = beforeMandatory == null ? emptyIntSet() : beforeMandatory;
        this.beforeSpaces = beforeSpaces == null ? emptyIntSet() : beforeSpaces;
    }

    // Empty can be constructed before LineBreaker loads. Keep its defaults local.
    static function emptyIntSet():SortedSet<Int> {
        final builder = SortedSet.builder();
        return builder.build();
    }

    static function buildGroups(spans:Array<IntRange>):Array<IntRange> {
        // Unicode spans already follow source order. Only interleaved project
        // rules need sorting. At a shared start only the longest span matters.
        for (i in 1...spans.length) {
            if (spans[i].start >= spans[i - 1].start)
                continue;
            final ends:std.SortedMap.SortedMapBuilder<Int, Int> = SortedMap.builder();
            for (j in 0...spans.length) {
                final span = spans[j];
                final prior = ends.get(span.start);
                if (prior == null || prior < span.end)
                    ends.put(span.start, span.end);
            }
            final table = ends.build();
            final sorted:Array<IntRange> = [];
            for (j in 0...table.size())
                sorted.push(new IntRange(table.keyAt(j), table.valueAt(j)));
            return mergeOrdered(sorted);
        }
        return mergeOrdered(spans);
    }

    static function mergeOrdered(ordered:Array<IntRange>):Array<IntRange> {
        final merged:Array<IntRange> = [];
        var start = 0;
        var end = 0;
        for (i in 0...ordered.length) {
            final span = ordered[i];
            if (span.start >= span.end)
                continue;
            if (end == start || end < span.start) {
                if (end > start)
                    merged.push(new IntRange(start, end));
                start = span.start;
                end = span.end;
            } else if (end < span.end) {
                end = span.end;
            }
        }
        if (end > start)
            merged.push(new IntRange(start, end));
        return merged;
    }

    public static final Empty = new BoundaryGroups([]);

    /** A break before cluster i would split the group when start < i <= end. */
    public function across(i:Int):Null<IntRange> {
        var low = 0;
        var high = count;
        while (low < high) {
            final mid = (low + high) >> 1;
            if (groups[mid].start < i)
                low = mid + 1;
            else
                high = mid;
        }
        return low > 0 && groups[low - 1].end >= i ? groups[low - 1] : null;
    }
}
