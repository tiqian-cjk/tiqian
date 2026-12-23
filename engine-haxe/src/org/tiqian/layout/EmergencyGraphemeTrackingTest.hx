package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.clreq.*;
import org.tiqian.test.trace.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;
import org.tiqian.layout.EmergencyGraphemeTrackingTestSupport;
import org.tiqian.linebreak.EnglishHyphenation;

import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import std.Result;
import std.Test;
class EmergencyGraphemeTrackingTest {
    @:test public static function hashPieceInsideTechnicalUrlSkipsSyllableClassification():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("EmergencyGraphemeTrackingTest");
        t.section("hashPieceInsideTechnicalUrlSkipsSyllableClassification");
        final hash = "deadbeefcafebabefeedfaceabcdefabcdef";
        final text = "https://example.com/commit/" + hash;
        final hashStart = text.indexOf(hash);
        final result = ResultTools.propagate(EmergencyGraphemeTrackingTestSupport.layout(text, 192, [new LineBreakSpan(ResultTools.propagate(TextRange.create(0, text.length)), ProgressiveTechnical)]));
        final syllableOffsets = EmergencyGraphemeTrackingTestSupport.breakOffsetsForTier(result.debug.breakOpportunityDecisions, "Syllable");
        var none = true;
        for (i in 0...syllableOffsets.length) {
            if (syllableOffsets[i] > hashStart && syllableOffsets[i] < text.length) {
                none = false;
                break;
            }
        }
        Test.ok(none, EmergencyGraphemeTrackingTestSupport.renderInts(syllableOffsets));
        var allZero = true;
        for (i in 0...result.lines.length) {
            if (result.lines[i].hyphenAdvance != 0) {
                allZero = false;
                break;
            }
        }
        Test.ok(allZero);
    
        return Ok(true);
    }

    @:test public static function longAllCapsWesternWordDoesNotBecomeTrackingEligible():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("EmergencyGraphemeTrackingTest");
        t.section("longAllCapsWesternWordDoesNotBecomeTrackingEligible");
        final text = "SUPERCALIFRAGILISTICEXPIALIDOCIOUS";
        final result = ResultTools.propagate(EmergencyGraphemeTrackingTestSupport.layout(text, 101));
        Test.ok(result.debug.emergencyTrackingEligibilityDecisions.length == 0);
        final trackAllocs = EmergencyGraphemeTrackingTestSupport.allocationsForKind(result.debug.justificationDecisions, "EmergencyGraphemeTracking");
        Test.ok(!(trackAllocs.length > 0));
    
        return Ok(true);
    }

    @:test public static function ordinaryWesternProseIsNeverInferredAsTrackingEligible():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("EmergencyGraphemeTrackingTest");
        t.section("ordinaryWesternProseIsNeverInferredAsTrackingEligible");
        final text = "ordinary Western paragraphs keep their natural word spacing";
        final result = ResultTools.propagate(EmergencyGraphemeTrackingTestSupport.layout(text, 137));
        Test.ok(result.debug.emergencyTrackingEligibilityDecisions.length == 0);
        final trackAllocs = EmergencyGraphemeTrackingTestSupport.allocationsForKind(result.debug.justificationDecisions, "EmergencyGraphemeTracking");
        Test.ok(!(trackAllocs.length > 0));
        var anyDeficit = false;
        for (i in 0...result.debug.justificationDecisions.length) {
            if (result.debug.justificationDecisions[i].deficitAfter > 0) {
                anyDeficit = true;
                break;
            }
        }
        Test.ok(anyDeficit, "ordinary Western lines may remain ragged after bounded word-space adjustment");
    
        return Ok(true);
    }

    @:test public static function plainOpaqueHardBreakKeepsCombiningGraphemeIntact():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("EmergencyGraphemeTrackingTest");
        t.section("plainOpaqueHardBreakKeepsCombiningGraphemeIntact");
        final prefix = "abc123e";
        final combiningMark = "\u0301";
        final text = prefix + combiningMark + "def456ghi";
        final combiningMarkOffset = prefix.length;
        final result = ResultTools.propagate(EmergencyGraphemeTrackingTestSupport.layout(text, 64));
        Test.ok(result.clusters.length > 1, EmergencyGraphemeTrackingTestSupport.renderClusters(result.clusters));
        var none = true;
        final ranges:Array<TextRange> = [];
        for (i in 0...result.clusters.length) {
            final r = result.clusters[i].range;
            ranges.push(r);
            if (r.start == combiningMarkOffset || r.end == combiningMarkOffset) {
                none = false;
            }
        }
        Test.ok(none, EmergencyGraphemeTrackingTestSupport.joinTextRanges(ranges));
    
        return Ok(true);
    }

    @:test public static function rejectedLetterDigitStructuralOffsetsRemainAvailableAsEmergencyCuts():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("EmergencyGraphemeTrackingTest");
        t.section("rejectedLetterDigitStructuralOffsetsRemainAvailableAsEmergencyCuts");
        final text = "Machine2Machine";
        final result = ResultTools.propagate(EmergencyGraphemeTrackingTestSupport.layout(text, 120, [new LineBreakSpan(ResultTools.propagate(TextRange.create(0, text.length)), ProgressiveTechnical)]));
        final emergency = EmergencyGraphemeTrackingTestSupport.breakOffsetsForTier(result.debug.breakOpportunityDecisions, "Emergency");
        var has7 = false;
        var has8 = false;
        for (i in 0...emergency.length) {
            if (emergency[i] == 7)
                has7 = true;
            if (emergency[i] == 8)
                has8 = true;
        }
        Test.ok(has7, EmergencyGraphemeTrackingTestSupport.renderInts(emergency));
        Test.ok(has8, EmergencyGraphemeTrackingTestSupport.renderInts(emergency));
        var allZero = true;
        for (i in 0...result.lines.length) {
            if (result.lines[i].hyphenAdvance != 0) {
                allZero = false;
                break;
            }
        }
        Test.ok(allZero);
    
        return Ok(true);
    }

    @:test public static function repeatedPlainTokenGetsNarrowNonLexicalAuthorization():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("EmergencyGraphemeTrackingTest");
        t.section("repeatedPlainTokenGetsNarrowNonLexicalAuthorization");
        final text = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
        final result = ResultTools.propagate(EmergencyGraphemeTrackingTestSupport.layout(text, 101));
        var any = false;
        for (i in 0...result.debug.emergencyTrackingEligibilityDecisions.length) {
            final d = result.debug.emergencyTrackingEligibilityDecisions[i];
            if (d.range.start == 0 && d.range.end == text.length && d.reason == "LongRepeatedLetterRun") {
                any = true;
                break;
            }
        }
        Test.ok(any);
        for (i in 0...result.lines.length) {
            if (result.lines[i].endReason == AutoWrap) {
                Test.equalsFloat(101, result.lines[i].visualWidth, 0.001);
            }
        }
    
        return Ok(true);
    }

    @:test public static function standaloneTechnicalHashUsesTrackingToFillEveryAutoWrappedLine():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("EmergencyGraphemeTrackingTest");
        t.section("standaloneTechnicalHashUsesTrackingToFillEveryAutoWrappedLine");
        final text = "deadbeefcafebabefeedfaceabcdefabcdef";
        final result = ResultTools.propagate(EmergencyGraphemeTrackingTestSupport.layout(text, 101, [new LineBreakSpan(ResultTools.propagate(TextRange.create(0, text.length)), ProgressiveTechnical)]));
        var autoCount = 0;
        for (i in 0...result.lines.length) {
            if (result.lines[i].endReason == AutoWrap)
                autoCount++;
        }
        Test.ok(autoCount > 0);
        for (i in 0...result.lines.length) {
            if (result.lines[i].endReason == AutoWrap) {
                Test.equalsFloat(101, result.lines[i].visualWidth, 0.001);
            }
        }
        var found = false;
        final allocs = EmergencyGraphemeTrackingTestSupport.allocationsForKind(result.debug.justificationDecisions, "EmergencyGraphemeTracking");
        for (i in 0...allocs.length) {
            if (allocs[i].reason == "TerminalTechnicalEmergencyTracking:ProgressiveTechnicalSpan") {
                found = true;
                break;
            }
        }
        Test.ok(found);
    
        return Ok(true);
    }

    @:test public static function technicalIdentifierRelabelsLooseLetterDigitBoundaryAsEmergency():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("EmergencyGraphemeTrackingTest");
        t.section("technicalIdentifierRelabelsLooseLetterDigitBoundaryAsEmergency");
        final text = "Machine2Machine";
        final result = ResultTools.propagate(EmergencyGraphemeTrackingTestSupport.layoutWithShaper(text, 85, new UniformAdvanceShaper(),
            [new LineBreakSpan(ResultTools.propagate(TextRange.create(0, text.length)), ProgressiveTechnical)]));
        EmergencyGraphemeTrackingTestSupport.assertEqualsTextRange(ResultTools.propagate(TextRange.create(0, 8)), result.lines[0].range);
        var foundNote = false;
        final notes = result.debug.lineDecisions[0].notes;
        for (i in 0...notes.length) {
            if (notes[i].indexOf("technical-break:Emergency") >= 0) {
                foundNote = true;
                break;
            }
        }
        Test.ok(foundNote);
        Test.equals(0.0, result.lines[0].hyphenAdvance);
    
        return Ok(true);
    }

    @:test public static function technicalTrackingDoesNotOpenEdgesTouchingInlineObjectsOrZeroWidthControls():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("EmergencyGraphemeTrackingTest");
        t.section("technicalTrackingDoesNotOpenEdgesTouchingInlineObjectsOrZeroWidthControls");
        final objectAs = "aaaaaaaaaaaa";
        final objectBs = "bbbbbbbbbbbb";
        final objectText = objectAs + "\uFFFC" + objectBs;
        final objectRange = ResultTools.propagate(TextRange.create(objectAs.length, objectAs.length + 1));
        final objectLen = objectAs.length + 1 + objectBs.length;
        final objectResult = ResultTools.propagate(EmergencyGraphemeTrackingTestSupport.layoutWithObjects(objectText, 300, [new InlineObjectSpan(objectRange, 16, 12, 4)],
            [new LineBreakSpan(ResultTools.propagate(TextRange.create(0, objectLen)), ProgressiveTechnical)]));
        final objectAllocations = EmergencyGraphemeTrackingTestSupport.allocationsForKind(objectResult.debug.justificationDecisions,
            "EmergencyGraphemeTracking");
        Test.ok(objectAllocations.length > 0);
        var none = true;
        for (i in 0...objectAllocations.length) {
            final cr = objectAllocations[i].clusterRange;
            if (cr.end == objectRange.start || (cr.start == objectRange.start && cr.end == objectRange.end)) {
                none = false;
            }
        }
        Test.ok(none, EmergencyGraphemeTrackingTestSupport.renderAllocations(objectAllocations));

        final zeroWidthAs = "aaaaaaaaaaaa";
        final zeroWidthBs = "bbbbbbbbbbbb";
        final zeroWidthText = zeroWidthAs + "\u200B" + zeroWidthBs;
        final zeroWidthRange = ResultTools.propagate(TextRange.create(zeroWidthAs.length, zeroWidthAs.length + 1));
        final zeroWidthLen = zeroWidthAs.length + 1 + zeroWidthBs.length;
        final zeroWidthResult = ResultTools.propagate(EmergencyGraphemeTrackingTestSupport.layoutWithObjects(zeroWidthText, 300, [],
            [new LineBreakSpan(ResultTools.propagate(TextRange.create(0, zeroWidthLen)), ProgressiveTechnical)]));
        final zeroWidthAllocations = EmergencyGraphemeTrackingTestSupport.allocationsForKind(zeroWidthResult.debug.justificationDecisions,
            "EmergencyGraphemeTracking");
        Test.ok(zeroWidthAllocations.length > 0);
        var noneZ = true;
        for (i in 0...zeroWidthAllocations.length) {
            final cr = zeroWidthAllocations[i].clusterRange;
            if (cr.end == zeroWidthRange.start || (cr.start == zeroWidthRange.start && cr.end == zeroWidthRange.end)) {
                noneZ = false;
            }
        }
        Test.ok(noneZ, EmergencyGraphemeTrackingTestSupport.renderAllocations(zeroWidthAllocations));
    
        return Ok(true);
    }

    @:test public static function unannotatedUrlDoesNotAuthorizeTrackingAcrossOrdinaryPathComponents():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("EmergencyGraphemeTrackingTest");
        t.section("unannotatedUrlDoesNotAuthorizeTrackingAcrossOrdinaryPathComponents");
        final identity = "abc123def456ghi789";
        final text = "https://example.com/path/to/" + identity;
        final identityStart = text.indexOf(identity);
        final result = ResultTools.propagate(EmergencyGraphemeTrackingTestSupport.layout(text, 160));
        final actualRanges:Array<TextRange> = [];
        for (i in 0...result.debug.emergencyTrackingEligibilityDecisions.length) {
            actualRanges.push(result.debug.emergencyTrackingEligibilityDecisions[i].range);
        }
        {
            final _exp = [ResultTools.propagate(TextRange.create(identityStart, text.length))];
            final _act = actualRanges;
            Test.equals(_exp.length, _act.length);
            var _i = 0;
            while (_i < _exp.length) {
                Test.equals(_exp[_i].start, _act[_i].start);
                Test.equals(_exp[_i].end, _act[_i].end);
                _i += 1;
            }
        };
        final trackAllocations = EmergencyGraphemeTrackingTestSupport.allocationsForKind(result.debug.justificationDecisions, "EmergencyGraphemeTracking");
        var allGte = true;
        for (i in 0...trackAllocations.length) {
            if (trackAllocations[i].clusterRange.start < identityStart) {
                allGte = false;
                break;
            }
        }
        Test.ok(allGte);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("EmergencyGraphemeTrackingTest");
    }
}
