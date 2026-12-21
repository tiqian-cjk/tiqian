package org.tiqian.layout;

import org.tiqian.core.TiqianError;
import org.tiqian.core.IntRange;
import org.tiqian.core.TextRange;
import org.tiqian.layout.LineOptimization.LineCandidate;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;
import std.SortedSet;

import std.Result;
class LineCandidateValidationTest {
    @:test public static function hangingBelowLineRangeIsRejected():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LineCandidateValidationTest");
        testTrace.section("hangingBelowLineRangeIsRejected");
        final error = TracedAssertions.assertFailsWith(null, function() return LineCandidateValidationTestSupport.candidateResult([-1, 3]));
        TracedAssertions.assertEqualsString("Hanging clusters must be a trailing line suffix: line=0..3 hanging=[-1, 3]", error != null ? TiqianErrors.message(error) : "");
        return Ok(true);
    }

    @:test public static function hangingEntirelyAboveLineIsRejected():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LineCandidateValidationTest");
        testTrace.section("hangingEntirelyAboveLineIsRejected");
        TracedAssertions.assertFailsWith(null, function() return LineCandidateValidationTestSupport.candidateResult([5, 6]));
        return Ok(true);
    }

    @:test public static function hangingAboveLineLastIsRejected():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LineCandidateValidationTest");
        testTrace.section("hangingAboveLineLastIsRejected");
        TracedAssertions.assertFailsWith(null, function() return LineCandidateValidationTestSupport.candidateResult([1, 4]));
        return Ok(true);
    }

    @:test public static function nonContiguousHangingIsRejected():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LineCandidateValidationTest");
        testTrace.section("nonContiguousHangingIsRejected");
        TracedAssertions.assertFailsWith(null, function() return LineCandidateValidationTestSupport.candidateResult([0, 2, 3]));
        return Ok(true);
    }

    @:test public static function inMeasureRangeExcludesHangingSuffix():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LineCandidateValidationTest");
        testTrace.section("inMeasureRangeExcludesHangingSuffix");
        TracedAssertions.assertEqualsIntRange(new IntRange(0, 1), ResultTools.propagate(LineCandidateValidationTestSupport.candidate([2, 3])).inMeasureClusterRange);
    
        return Ok(true);
    }

    @:test public static function inMeasureRangeIsFullLineWithoutHanging():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LineCandidateValidationTest");
        testTrace.section("inMeasureRangeIsFullLineWithoutHanging");
        TracedAssertions.assertEqualsIntRange(new IntRange(0, 3), ResultTools.propagate(LineCandidateValidationTestSupport.candidate([])).inMeasureClusterRange);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("LineCandidateValidationTest");
    }
}
