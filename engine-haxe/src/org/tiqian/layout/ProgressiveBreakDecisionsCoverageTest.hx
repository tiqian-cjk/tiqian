package org.tiqian.layout;
import org.tiqian.core.Cluster;
import org.tiqian.core.TextRange;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;
import std.SortedMap;
import std.SortedSet;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakOpportunity;
import org.tiqian.layout.ProgressiveBreakDecisions.ProgressiveBreakTier;

import org.tiqian.core.TiqianError;
import std.Result;
class ProgressiveBreakDecisionsCoverageTest {
    @:test public static function defaultsAdmitTheCleanTierWithoutGeometryInputs():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("defaultsAdmitTheCleanTierWithoutGeometryInputs", function() {
            final bo = SortedMap.builder();
            bo.put(1, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Whitespace, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            bo.put(2, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Emergency, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            final o = bo.build();
            TracedAssertions.assertEqualsInt(1, ProgressiveBreakDecisions.decideProgressiveBreak(0, 2, o));
            TracedAssertions.assertTrue(ProgressiveBreakDecisions.progressiveCandidateAllowed(0, 2, 3, o));
            return Ok(true);
        });

    @:test public static function lineStartAtTheOverflowBoundaryScansAnEmptyRange():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("lineStartAtTheOverflowBoundaryScansAnEmptyRange", function() {
            final bo = SortedMap.builder();
            bo.put(2, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Emergency, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            final o = bo.build();
            TracedAssertions.assertEqualsInt(2, ProgressiveBreakDecisions.decideProgressiveBreak(2, 2, o));
            return Ok(true);
        });

    @:test public static function twoSameTierBoundariesPickTheRightmost():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("twoSameTierBoundariesPickTheRightmost", function() {
            final bo = SortedMap.builder();
            bo.put(2, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Whitespace, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            bo.put(4, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Whitespace, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            final o = bo.build();
            TracedAssertions.assertEqualsInt(4, ProgressiveBreakDecisions.decideProgressiveBreak(0, 4, o, [ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(0)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(1)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(2)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(3)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(4))], 64, null, 8));
            return Ok(true);
        });

    @:test public static function visiblyLooseCleanTiersFallThroughToEmergency():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("visiblyLooseCleanTiersFallThroughToEmergency", function() {
            final bo = SortedMap.builder();
            bo.put(2, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Whitespace, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            bo.put(4, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Emergency, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            final o = bo.build();
            TracedAssertions.assertEqualsInt(4, ProgressiveBreakDecisions.decideProgressiveBreak(0, 4, o, [ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(0)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(1)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(2)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(3)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(4))], 200, null, 8));
            return Ok(true);
        });

    @:test public static function aLeftwardEmergencyBoundaryKeepsTheBestCleanTier():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("aLeftwardEmergencyBoundaryKeepsTheBestCleanTier", function() {
            final bo = SortedMap.builder();
            bo.put(2, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Emergency, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            bo.put(4, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Whitespace, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            final o = bo.build();
            TracedAssertions.assertEqualsInt(4, ProgressiveBreakDecisions.decideProgressiveBreak(0, 4, o, [ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(0)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(1)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(2)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(3)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(4))], 200, null, 8));
            return Ok(true);
        });

    @:test public static function spanEdgeAndWhitespaceClustersDoNotCountAsTechnicalUnits():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("spanEdgeAndWhitespaceClustersDoNotCountAsTechnicalUnits", function() {
            final bo = SortedMap.builder();
            var s = ResultTools.propagate(TextRange.create(1, 4));
            bo.put(2, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Whitespace, s));
            bo.put(3, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Emergency, s));
            final o = bo.build();
            TracedAssertions.assertEqualsInt(3,
                ProgressiveBreakDecisions.decideProgressiveBreak(0, 3, o, [ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(0)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(1, " ")), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(2, "a")), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(3, "b"))], 200, null, 8));
            return Ok(true);
        });

    @:test public static function singleTechnicalUnitFallsBackToTheCjkGapDensity():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("singleTechnicalUnitFallsBackToTheCjkGapDensity", function() {
            final bo = SortedMap.builder();
            var s = ResultTools.propagate(TextRange.create(0, 1));
            bo.put(1, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Whitespace, s));
            bo.put(2, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Emergency, s));
            final o = bo.build();
            TracedAssertions.assertEqualsInt(2, ProgressiveBreakDecisions.decideProgressiveBreak(0, 2, o, [ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(0, "a")), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(1, "b")), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(2, "c"))], 200, ProgressiveBreakDecisionsCoverageTestSupport.m([1]), 8));
            return Ok(true);
        });

    @:test public static function candidateOutsideTheClusterListIsAllowed():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("candidateOutsideTheClusterListIsAllowed", function() {
            final bo = SortedMap.builder();
            bo.put(1, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Emergency, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            final o = bo.build();
            TracedAssertions.assertTrue(ProgressiveBreakDecisions.progressiveCandidateAllowed(0, 1, 5, o, [ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(0))]));
            return Ok(true);
        });

    @:test public static function candidatesOutsideTheActiveSpanAreAllowed():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("candidatesOutsideTheActiveSpanAreAllowed", function() {
            var cs = [ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(0)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(1)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(2)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(3))];
            var a = ResultTools.propagate(TextRange.create(5, 10));
            final bo = SortedMap.builder();
            bo.put(1, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Emergency, a));
            final o = bo.build();
            TracedAssertions.assertTrue(ProgressiveBreakDecisions.progressiveCandidateAllowed(0, 1, 2, o, cs));
            final bt = SortedMap.builder();
            bt.put(1, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Emergency, ResultTools.propagate(TextRange.create(0, 2))));
            final t = bt.build();
            TracedAssertions.assertTrue(ProgressiveBreakDecisions.progressiveCandidateAllowed(0, 1, 2, t, cs));
            final bz = SortedMap.builder();
            bz.put(1, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Emergency, ResultTools.propagate(TextRange.create(0, 4))));
            final z = bz.build();
            TracedAssertions.assertFalse(ProgressiveBreakDecisions.progressiveCandidateAllowed(0, 1, 2, z, cs));
            return Ok(true);
        });

    @:test public static function candidatesOfADifferentSpanAreAllowed():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("candidatesOfADifferentSpanAreAllowed", function() {
            final bo = SortedMap.builder();
            bo.put(1, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Emergency, ResultTools.propagate(TextRange.create(0, 2))));
            bo.put(3, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Whitespace, ResultTools.propagate(TextRange.create(2, 6))));
            final o = bo.build();
            TracedAssertions.assertTrue(ProgressiveBreakDecisions.progressiveCandidateAllowed(0, 1, 3, o));
            return Ok(true);
        });

    @:test public static function sameTierPastTheRawGreedyIsAllowedAndWorseTiersAreNot():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("sameTierPastTheRawGreedyIsAllowedAndWorseTiersAreNot", function() {
            final bo = SortedMap.builder();
            bo.put(2, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Whitespace, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            bo.put(3, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Whitespace, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            bo.put(4, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Emergency, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            final o = bo.build();
            TracedAssertions.assertTrue(ProgressiveBreakDecisions.progressiveCandidateAllowed(0, 2, 3, o));
            TracedAssertions.assertFalse(ProgressiveBreakDecisions.progressiveCandidateAllowed(0, 2, 4, o));
            return Ok(true);
        });

    @:test public static function candidatesBeforeTheRawGreedyMustMatchTheSelectedBoundary():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("candidatesBeforeTheRawGreedyMustMatchTheSelectedBoundary", function() {
            final bo = SortedMap.builder();
            bo.put(1, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Whitespace, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            bo.put(2, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Whitespace, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            bo.put(3, ProgressiveBreakDecisionsCoverageTestSupport.op(ProgressiveBreakTier.Emergency, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.span())));
            final o = bo.build();
            TracedAssertions.assertTrue(ProgressiveBreakDecisions.progressiveCandidateAllowed(0, 3, 2, o));
            TracedAssertions.assertFalse(ProgressiveBreakDecisions.progressiveCandidateAllowed(0, 3, 1, o));
            return Ok(true);
        });

    @:test public static function hyphenBreakReturnsOverflowAtPlainWordBoundaries():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("hyphenBreakReturnsOverflowAtPlainWordBoundaries", function() {
            TracedAssertions.assertEqualsInt(1, ProgressiveBreakDecisions.decideHyphenBreak(0, 1, [ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(0)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(1)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(2))], 16, ProgressiveBreakDecisionsCoverageTestSupport.m([]), ProgressiveBreakDecisionsCoverageTestSupport.m([]), 8));
            return Ok(true);
        });

    @:test public static function overLongWordsMustHyphenateFromTheLineStart():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("overLongWordsMustHyphenateFromTheLineStart", function() {
            TracedAssertions.assertEqualsInt(2, ProgressiveBreakDecisions.decideHyphenBreak(0, 2, [ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(0)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(1)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(2))], 48, ProgressiveBreakDecisionsCoverageTestSupport.m([0, 1, 2]), ProgressiveBreakDecisionsCoverageTestSupport.m([]), 8));
            return Ok(true);
        });

    @:test public static function aFittingWholeWordBreaksThere():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("aFittingWholeWordBreaksThere", function() {
            TracedAssertions.assertEqualsInt(1, ProgressiveBreakDecisions.decideHyphenBreak(0, 2, [ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(0)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(1)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(2))], 16, ProgressiveBreakDecisionsCoverageTestSupport.m([2]), ProgressiveBreakDecisionsCoverageTestSupport.m([]), 8));
            return Ok(true);
        });

    @:test public static function sinoWesternGapsAbsorbingTheDeficitKeepTheWholeWord():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("sinoWesternGapsAbsorbingTheDeficitKeepTheWholeWord", function() {
            TracedAssertions.assertEqualsInt(2, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.hy("x", 40, ProgressiveBreakDecisionsCoverageTestSupport.m([1]), ProgressiveBreakDecisionsCoverageTestSupport.m([1]), 8)));
            return Ok(true);
        });

    @:test public static function gaplessOrTooLooseLinesHyphenateInstead():Result<Bool, TiqianError>
        return ProgressiveBreakDecisionsCoverageTestSupport.run("gaplessOrTooLooseLinesHyphenateInstead", function() {
            TracedAssertions.assertEqualsInt(3, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.hy("x", 60, ProgressiveBreakDecisionsCoverageTestSupport.m([2]))));
            TracedAssertions.assertEqualsInt(3, ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.hy("x", 100, ProgressiveBreakDecisionsCoverageTestSupport.m([1]))));
            TracedAssertions.assertEqualsInt(2, ProgressiveBreakDecisions.decideHyphenBreak(0, 3, [ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(0)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(1)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(2)), ResultTools.propagate(ProgressiveBreakDecisionsCoverageTestSupport.c(3))], 36, ProgressiveBreakDecisionsCoverageTestSupport.m([3]), ProgressiveBreakDecisionsCoverageTestSupport.m([1]), 8));
            return Ok(true);
        });

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ProgressiveBreakDecisionsCoverageTest");
    }

}
