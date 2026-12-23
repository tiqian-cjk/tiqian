package org.tiqian.layout;

import org.tiqian.core.TiqianError;
import org.tiqian.core.IntRange;
import org.tiqian.core.TextRange;
import org.tiqian.layout.LineOptimization.LineCandidate;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;
import std.SortedSet;

import std.Result;
class LineCandidateValidationTest {
    @:test public static function hangingBelowLineRangeIsRejected():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LineCandidateValidationTest");
        testTrace.section("hangingBelowLineRangeIsRejected");
        final error = Test.expectErr(LineCandidateValidationTestSupport.candidateResult([-1, 3]));
        Test.equals("Hanging clusters must be a trailing line suffix: line=0..3 hanging=[-1, 3]", error != null ? TiqianErrors.message(error) : "");
        return Ok(true);
    }

    @:test public static function hangingEntirelyAboveLineIsRejected():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LineCandidateValidationTest");
        testTrace.section("hangingEntirelyAboveLineIsRejected");
        Test.expectErr(LineCandidateValidationTestSupport.candidateResult([5, 6]));
        return Ok(true);
    }

    @:test public static function hangingAboveLineLastIsRejected():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LineCandidateValidationTest");
        testTrace.section("hangingAboveLineLastIsRejected");
        Test.expectErr(LineCandidateValidationTestSupport.candidateResult([1, 4]));
        return Ok(true);
    }

    @:test public static function nonContiguousHangingIsRejected():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LineCandidateValidationTest");
        testTrace.section("nonContiguousHangingIsRejected");
        Test.expectErr(LineCandidateValidationTestSupport.candidateResult([0, 2, 3]));
        return Ok(true);
    }

    @:test public static function inMeasureRangeExcludesHangingSuffix():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LineCandidateValidationTest");
        testTrace.section("inMeasureRangeExcludesHangingSuffix");
        Test.equals((new IntRange(0, 1)).start, (ResultTools.propagate(LineCandidateValidationTestSupport.candidate([2, 3])).inMeasureClusterRange).start);
        Test.equals((new IntRange(0, 1)).end, (ResultTools.propagate(LineCandidateValidationTestSupport.candidate([2, 3])).inMeasureClusterRange).end);
    
        return Ok(true);
    }

    @:test public static function inMeasureRangeIsFullLineWithoutHanging():Result<Bool, TiqianError> {
        final testTrace = new TestTraceRecorder("LineCandidateValidationTest");
        testTrace.section("inMeasureRangeIsFullLineWithoutHanging");
        Test.equals((new IntRange(0, 3)).start, (ResultTools.propagate(LineCandidateValidationTestSupport.candidate([])).inMeasureClusterRange).start);
        Test.equals((new IntRange(0, 3)).end, (ResultTools.propagate(LineCandidateValidationTestSupport.candidate([])).inMeasureClusterRange).end);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("LineCandidateValidationTest");
    }
}
