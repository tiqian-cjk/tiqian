package org.tiqian.layout;

import org.tiqian.core.TiqianError;
import std.Result;
import org.tiqian.layout.LayoutTestSupport;
import org.tiqian.core.CoreTestSupport;
import org.tiqian.core.IntRange;
import org.tiqian.core.TextRange;
import org.tiqian.layout.LineOptimization.LineCandidate;
import std.SortedSet;

class LineCandidateValidationTestSupport {
    public static function candidate(hanging:Array<Int>, ?range:Null<IntRange>):LineCandidate {
        final b = SortedSet.builder();
        for (value in hanging)
            b.put(value);
        return LayoutTestSupport.lineCandidate(range == null ? new IntRange(0, 3) : range, CoreTestSupport.textRange(0, 4), 64.0, 64.0, null, null, null, b.build());
    }

    public static function candidateResult(hanging:Array<Int>, ?range:Null<IntRange>):Result<LineCandidate, TiqianError> {
        final b = SortedSet.builder();
        for (value in hanging)
            b.put(value);
        final textRange = ResultTools.try_(TextRange.create(0, 4));
        return LineCandidate.create(range == null ? new IntRange(0, 3) : range, textRange, 64.0, 64.0, null, null, null, b.build());
    }
}
