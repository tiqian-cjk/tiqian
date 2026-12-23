package org.tiqian.layout;
import org.tiqian.core.*;
import org.tiqian.layout.PunctuationModel.PunctuationAtomBuilder;
import org.tiqian.layout.PunctuationModel.PunctuationAtom;
import org.tiqian.layout.PunctuationModel.Glue;
import org.tiqian.clreq.PunctuationGluePlacement;
import org.tiqian.clreq.PunctuationWidthPolicy;
import org.tiqian.layout.PunctuationModel.PunctuationSpacingCompressor;
import org.tiqian.layout.PunctuationModel.PunctuationSpacingAdjustment;
import org.tiqian.layout.PunctuationModel.PunctuationSpacingCompressionResult;
import org.tiqian.layout.PunctuationModel.PunctuationInkInput;
import org.tiqian.test.trace.*;
import std.SortedMap;
import std.SortedSet;

import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import org.tiqian.layout.LineOptimization.LineCandidate;
import std.Result;
import std.Test;
import org.tiqian.test.TestHelpers;
using std.RecordCopy;

@:test class PunctuationGeometryLedgerCoverageTest {
    @:test public static function budgetsResolveAdvancesThroughRemainingGlue():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("budgetsResolveAdvancesThroughRemainingGlue");
        var x = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["。", "「", "中"]));
        var resolved = x.resolveClusters();
        Test.equals(8.0, resolved[0].advance);
        Test.equals(16.0, resolved[1].advance);
        Test.equals(16.0, resolved[2].advance);
        Test.ok(resolved[2] == x.resolveClusters()[2]);
    
        return Ok(true);
    }

    @:test public static function glueCapacitiesReportSidesAndPairing():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("glueCapacitiesReportSidesAndPairing");
        var m = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["。", "「"])).glueCapacities();
        var ek = SortedSet.builder();
        ek.put(1);
        var ak = SortedSet.builder();
        for (i in 0...m.size())
            ak.put(m.keyAt(i));
        Test.equals(TestHelpers.intSetValues(ek.build()), TestHelpers.intSetValues(ak.build()));
        Test.equals(8.0, m.get(1).leading);
        Test.equals(0.0, m.get(1).trailing);
        Test.equals("false", m.get(1).paired ? "true" : "false");
    
        return Ok(true);
    }

    @:test public static function sideConsumptionIsCappedAndSkipsNonPositiveAmounts():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("sideConsumptionIsCappedAndSkipsNonPositiveAmounts");
        var x = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["。", "「"]))
            .consumeLeadingByCluster(PunctuationGeometryLedgerCoverageSupport.budgetAt([1], 4.0))
            .consumeLeadingByCluster(PunctuationGeometryLedgerCoverageSupport.budgetAt([1], 0.0))
            .consumeTrailingByCluster(PunctuationGeometryLedgerCoverageSupport.budgetAt([1], -1.0))
            .consumeLeadingByCluster(PunctuationGeometryLedgerCoverageSupport.budgetAt([99], 8.0))
            .glueCapacities();
        Test.equals(4.0, x.get(1).leading);
        var y = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["。", "「"]))
            .consumeLeadingByCluster(PunctuationGeometryLedgerCoverageSupport.budgetAt([1], 100.0));
        Test.ok(!y.glueCapacities().has(1));
    
        return Ok(true);
    }

    @:test public static function justificationDeltasAndStructuralChannelsFeedResolvedAdvance():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("justificationDeltasAndStructuralChannelsFeedResolvedAdvance");
        var base = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["「", "中"]));
        Test.equals(16.0, base.resolveClusters()[0].advance);
        var b = SortedMap.builder();
        b.put(0, 1.5);
        var justified = base.addJustificationDeltas(b.build());
        Test.equals(17.5, justified.resolveClusters()[0].advance);
        Test.equals(1.5, justified.toDecisionInfo()[0].justificationDelta);
        Test.equals(0.0, base.toDecisionInfo()[0].justificationDelta);
        var s = SortedMap.builder();
        s.put(0, 2.0);
        var spread = base.withRubySpread(s.build());
        Test.equals(18.0, spread.resolveClusters()[0].advance);
        Test.equals(2.0, spread.toDecisionInfo()[0].rubySpread);
        var r = SortedMap.builder();
        r.put(0, 3.0);
        var trimmed = base.withRawEdgeTrims(r.build());
        Test.equals(13.0, trimmed.resolveClusters()[0].advance);
        var r2 = SortedMap.builder();
        r2.put(0, 20.0);
        var trimmedTwice = trimmed.withRawEdgeTrims(r2.build());
        Test.equals(0.0, trimmedTwice.resolveClusters()[0].advance);
        var empty = SortedMap.builder().build();
        Test.ok(base.withRubySpread(empty) == base);
        Test.ok(base.withRawEdgeTrims(empty) == base);
        Test.ok(base.withInlineBoxAdvances(empty) == base);
        var box = SortedMap.builder();
        box.put(0, 4.0);
        var boxed = base.withInlineBoxAdvances(box.build());
        Test.equals(20.0, boxed.resolveClusters()[0].advance);
    
        return Ok(true);
    }

    @:test public static function geometryWithoutBudgetFallsBackToBodyWidth():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("geometryWithoutBudgetFallsBackToBodyWidth");
        var x = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["「", "中"]));
        var e = SortedMap.builder().build();
        var y = new PunctuationGeometryLedger(x.naturalClusters, x.geometries, e);
        Test.equals(8.0, y.resolveClusters()[0].advance);
        var d = y.addJustificationDeltas(PunctuationGeometryLedgerCoverageSupport.budgetAt([0], 1))
            .withRubySpread(PunctuationGeometryLedgerCoverageSupport.budgetAt([0], 2))
            .withRawEdgeTrims(PunctuationGeometryLedgerCoverageSupport.budgetAt([0], 1));
        Test.equals(10.0, d.resolveClusters()[0].advance);
    
        return Ok(true);
    }

    @:test public static function decisionInfoListsEveryGeometryWithBudgets():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("decisionInfoListsEveryGeometryWithBudgets");
        var i = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["。", "中"])).toDecisionInfo()[0];
        Test.equals(1, ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["。", "中"])).toDecisionInfo().length);
        Test.equals("TextRange(start=0, end=1)", i.range.toString());
        Test.equals("。", i.sourceText);
        Test.equals(16.0, i.baseAdvance);
        Test.equals(8.0, i.bodyWidth);
        Test.equals(0.0, i.leadingGlueNatural);
        Test.equals(8.0, i.trailingGlueNatural);
        Test.equals(16.0, i.resolvedAdvance);
        Test.equals("PunctuationGeometryLedger", i.source);
    
        return Ok(true);
    }

    @:test public static function spacingPlanAdjustmentsConsumeByTargetAndAnchor():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("spacingPlanAdjustmentsConsumeByTargetAndAnchor");
        var cs = [
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("「", 0)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("「", 1))
        ];
        var aa:Array<PunctuationAtom> = [];
        for (q in cs)
            for (atom in PunctuationGeometryStage.punctuationAtoms(q, PunctuationGeometryLedgerCoverageSupport.em,
                PunctuationGeometryLedgerCoverageSupport.builder, [], PunctuationGluePlacement.MainlandSimplified, new PunctuationWidthPolicy()))
                aa.push(atom);
        var stray = new PunctuationSpacingAdjustment(ResultTools.propagate(TextRange.create(90, 91)), ResultTools.propagate(TextRange.create(90, 91)), "。", "「", 8, 0, 8, "stray");
        var ek = SortedSet.builder();
        ek.put(0);
        ek.put(1);
        var ak = SortedSet.builder();
        var sm = PunctuationGeometryLedger.from(cs, aa, new PunctuationSpacingCompressionResult([stray])).glueCapacities();
        for (i in 0...sm.size())
            ak.put(sm.keyAt(i));
        Test.equals(TestHelpers.intSetValues(ek.build()), TestHelpers.intSetValues(ak.build()));
        var a = new PunctuationSpacingAdjustment(ResultTools.propagate(TextRange.create(0, 1)), ResultTools.propagate(TextRange.create(0, 1)), "「", "「", 8, 4, 4, "leading-side");
        var y = PunctuationGeometryLedger.from(cs, aa, new PunctuationSpacingCompressionResult([a]));
        Test.equals(4.0, y.glueCapacities().get(0).leading);
        Test.equals(8.0, y.glueCapacities().get(1).leading);
        var atom:PunctuationAtom = PunctuationGeometryLedgerCoverageSupport.requireAtom(PunctuationGeometryLedgerCoverageSupport.builder.build('·', ResultTools.propagate(TextRange.create(0, 1)), PunctuationGeometryLedgerCoverageSupport.em,
            new PunctuationInkInput(16, new Rect(2, 4, 10, 12), 8, -2)));
        var ca = [
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("·", 0)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("中", 1))
        ];
        var ct = new PunctuationSpacingAdjustment(ResultTools.propagate(TextRange.create(0, 1)), ResultTools.propagate(TextRange.create(0, 1)), "·", "中", 8, 2, 6, "centred");
        var cy = PunctuationGeometryLedger.from(ca, [atom], new PunctuationSpacingCompressionResult([ct]));
        var cap = cy.glueCapacities().get(0);
        Test.ok(cap.paired);
        Test.equals(0.0, cap.leading);
        Test.equals(4.0, cap.trailing);
    
        return Ok(true);
    }

    @:test public static function attachedInlineBoundariesRequireAlignmentAndRunOnlyWithAttachments():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("attachedInlineBoundariesRequireAlignmentAndRunOnlyWithAttachments");
        var x = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["。", "中"]));
        Test.expectErr(x.resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None], [], PunctuationGeometryLedgerCoverageSupport.em));
        var r = ResultTools.propagate(x.resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.None], [], PunctuationGeometryLedgerCoverageSupport.em));
        Test.ok(r.decisions.length == 0);
        Test.ok(r.trailingGlueByCluster.size() == 0);
        var p = ResultTools.propagate(ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["中", "中"]))
            .resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.Previous], [], PunctuationGeometryLedgerCoverageSupport.em));
        Test.ok(p.decisions.length == 0);
        return Ok(true);
    }

    @:test public static function attachedInlineBoundaryAtLineEndConsumesTrailingGlue():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("attachedInlineBoundaryAtLineEndConsumesTrailingGlue");
        var x = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["」", "ref"]));
        var r = ResultTools.propagate(x.resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.Previous], [],
            PunctuationGeometryLedgerCoverageSupport.em));
        Test.equals("TextRange(start=0, end=4)", r.decisions[0].range.toString());
        Test.equals("」", r.decisions[0].leftChar);
        Test.equals("\u0000", r.decisions[0].rightChar);
        Test.equals("AttachedInlineVirtualPunctuationBoundary:line-end", r.decisions[0].reason);
        Test.equals(8.0, r.decisions[0].reduction);
        Test.equals(8.0, r.geometry.resolveClusters()[0].advance);
        Test.ok(r.trailingGlueByCluster.size() == 0);
    
        return Ok(true);
    }

    @:test public static function attachedInlineBoundaryAdjacentPunctuationHalvesTheVirtualGlue():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("attachedInlineBoundaryAdjacentPunctuationHalvesTheVirtualGlue");
        var cs = [
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("」", 0)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("ref", 1)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("「", 4))
        ];
        var atoms:Array<PunctuationAtom> = [];
        for (q in cs)
            for (a in PunctuationGeometryStage.punctuationAtoms(q, PunctuationGeometryLedgerCoverageSupport.em,
                PunctuationGeometryLedgerCoverageSupport.builder, [], PunctuationGluePlacement.MainlandSimplified, new PunctuationWidthPolicy()))
                atoms.push(a);
        var r = ResultTools.propagate(PunctuationGeometryLedger.from(cs, atoms, new PunctuationSpacingCompressionResult([]))
            .resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None], atoms,
                PunctuationGeometryLedgerCoverageSupport.em));
        Test.equals("AttachedInlineVirtualPunctuationBoundary:adjacent-punctuation", r.decisions[0].reason);
        Test.equals(16.0, r.decisions[0].naturalInnerGlue);
        Test.equals(8.0, r.decisions[0].adjustedInnerGlue);
        Test.equals(8.0, r.decisions[0].reduction);
        Test.equals("TextRange(start=0, end=5)", r.decisions[0].range.toString());
        var pre = PunctuationGeometryLedger.from(cs, atoms, new PunctuationSpacingCompressionResult([]))
            .consumeTrailingByCluster(PunctuationGeometryLedgerCoverageSupport.budgetAt([0], 4));
        var b = ResultTools.propagate(pre.resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None], atoms,
            PunctuationGeometryLedgerCoverageSupport.em));
        Test.equals(12.0, b.decisions[0].naturalInnerGlue);
        Test.equals(4.0, b.decisions[0].adjustedInnerGlue);
        Test.ok(b.trailingGlueByCluster.size() == 0);
        Test.equals(4.0, b.geometry.glueCapacities().get(2).leading);
    
        return Ok(true);
    }

    @:test public static function attachedInlineBoundaryBeforeAsciiPointMarkCollapsesLikeAdjacent():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("attachedInlineBoundaryBeforeAsciiPointMarkCollapsesLikeAdjacent");
        var cs = [
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("」", 0)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("ref", 1)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c(",", 4))
        ];
        var atoms:Array<PunctuationAtom> = PunctuationGeometryStage.punctuationAtoms(cs[0], PunctuationGeometryLedgerCoverageSupport.em,
            PunctuationGeometryLedgerCoverageSupport.builder, [], PunctuationGluePlacement.MainlandSimplified, new PunctuationWidthPolicy());
        var r = ResultTools.propagate(PunctuationGeometryLedger.from(cs, atoms, new PunctuationSpacingCompressionResult([]))
            .resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None], atoms,
                PunctuationGeometryLedgerCoverageSupport.em));
        Test.equals("AttachedInlineVirtualPunctuationBoundary:ascii-point-mark", r.decisions[0].reason);
        Test.equals(8.0, r.decisions[0].naturalInnerGlue);
        Test.equals(0.0, r.decisions[0].adjustedInnerGlue);
        Test.equals(",", r.decisions[0].rightChar);
    
        return Ok(true);
    }

    @:test public static function attachedInlineBoundarySkipsMandatoryBreakNeighbour():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("attachedInlineBoundarySkipsMandatoryBreakNeighbour");
        var cs:Array<Cluster> = [
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("」", 0)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("ref", 1, 16, "latin")),
            new Cluster(ResultTools.propagate(TextRange.create(3, 4)), "\n", "mandatory-break", 0, "")
        ];
        var atoms:Array<PunctuationAtom> = PunctuationGeometryStage.punctuationAtoms(cs[0], PunctuationGeometryLedgerCoverageSupport.em,
            PunctuationGeometryLedgerCoverageSupport.builder, [], PunctuationGluePlacement.MainlandSimplified, new PunctuationWidthPolicy());
        var x = PunctuationGeometryLedger.from(cs, atoms, new PunctuationSpacingCompressionResult([]));
        var r = ResultTools.propagate(x.resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None], atoms,
            PunctuationGeometryLedgerCoverageSupport.em));
        Test.equals("AttachedInlineVirtualPunctuationBoundary:line-end", r.decisions[0].reason);
    
        return Ok(true);
    }

    @:test public static function attachedInlineBoundaryWithoutGlueEmitsNoDecision():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("attachedInlineBoundaryWithoutGlueEmitsNoDecision");
        var cs = [
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("「", 0)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("ref", 1, 16, "latin")),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("中", 2))
        ];
        var aa:Array<PunctuationAtom> = [];
        for (q in cs)
            for (atom in PunctuationGeometryStage.punctuationAtoms(q, PunctuationGeometryLedgerCoverageSupport.em,
                PunctuationGeometryLedgerCoverageSupport.builder, [], PunctuationGluePlacement.MainlandSimplified, new PunctuationWidthPolicy()))
                aa.push(atom);
        var r = ResultTools.propagate(PunctuationGeometryLedger.from(cs, aa, new PunctuationSpacingCompressionResult([]))
            .resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None], aa,
                PunctuationGeometryLedgerCoverageSupport.em));
        Test.ok(r.decisions.length == 0);
        var ccs = [
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("」", 0)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("ref", 1, 16, "latin")),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("中", 2))
        ];
        var caa:Array<PunctuationAtom> = [];
        for (q in ccs)
            for (atom in PunctuationGeometryStage.punctuationAtoms(q, PunctuationGeometryLedgerCoverageSupport.em,
                PunctuationGeometryLedgerCoverageSupport.builder, [], PunctuationGluePlacement.MainlandSimplified, new PunctuationWidthPolicy()))
                caa.push(atom);
        var n = ResultTools.propagate(PunctuationGeometryLedger.from(ccs, caa, new PunctuationSpacingCompressionResult([]))
            .resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None], caa,
                PunctuationGeometryLedgerCoverageSupport.em));
        Test.equals("AttachedInlineVirtualPunctuationBoundary:natural", n.decisions[0].reason);
        Test.equals(8.0, n.decisions[0].naturalInnerGlue);
        Test.equals(8.0, n.decisions[0].adjustedInnerGlue);
        var wide:Array<PunctuationAtom> = [];
        for (atom in caa)
            wide.push(atom.char == "」" ? atom.copy(trailingGlue = ResultTools.propagate(Glue.create(atom.trailingGlue.kind, atom.trailingGlue.min, 12, 12, atom.trailingGlue.priority, atom.trailingGlue.penalty))) : atom);
        var w = ResultTools.propagate(PunctuationGeometryLedger.from(ccs, wide, new PunctuationSpacingCompressionResult([]))
            .resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None], wide,
                PunctuationGeometryLedgerCoverageSupport.em));
        Test.equals(1, w.trailingGlueByCluster.size());
        Test.equals(1, w.trailingGlueByCluster.keyAt(0));
        final trailingGlue1 = w.trailingGlueByCluster.get(1);
        if (trailingGlue1 != null) {
            Test.equalsFloat(12.0, trailingGlue1, 0.001);
        } else {
            Test.fail("expected trailing glue at cluster 1");
            return Ok(false);
        }
        Test.equals(28.0, w.geometry.resolveClusters()[1].advance);
    
        return Ok(true);
    }

    @:test public static function lineEdgeTrimConsumesHalfWidthAtEdgesAndSkipsEmptyInputs():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("lineEdgeTrimConsumesHalfWidthAtEdgesAndSkipsEmptyInputs");
        var x = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["」", "中"]));
        Test.ok(x.consumeLineEdgeGlue([]).decisions.length == 0);
        var plain = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["中", "中"]));
        Test.ok(plain.consumeLineEdgeGlue([ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.line(0, 1))]).decisions.length == 0);
        Test.ok(x.consumeLineEdgeGlue([ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.line(1, 0))]).decisions.length == 0);
        var r = x.consumeLineEdgeGlue([ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.line(0, 0))]);
        Test.equals("trailing", r.decisions[0].side);
        Test.equals(8.0, r.decisions[0].trimAmount);
        Test.equals(8.0, r.decisions[0].naturalGlue);
        Test.equals("LineEndHalfWidthPunctuation", r.decisions[0].reason);
        Test.equals("TextRange(start=0, end=1)", r.decisions[0].clusterRange.toString());
        Test.equals(8.0, r.geometry.resolveClusters()[0].advance);
        var relaxed = x.consumeLineEdgeGlue([ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.line(0, 0))], false);
        Test.ok(relaxed.decisions.length == 0);
        Test.equals(16.0, relaxed.geometry.resolveClusters()[0].advance);
    
        return Ok(true);
    }

    @:test public static function lineEdgeTrimConsumesCentredPunctuationOncePerLine():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("lineEdgeTrimConsumesCentredPunctuationOncePerLine");
        var atom:PunctuationAtom = PunctuationGeometryLedgerCoverageSupport.requireAtom(PunctuationGeometryLedgerCoverageSupport.builder.build('·', ResultTools.propagate(TextRange.create(0, 1)),
            PunctuationGeometryLedgerCoverageSupport.em, new PunctuationInkInput(16, new Rect(2, 4, 10, 12), 8, -2)));
        var x = PunctuationGeometryLedger.from([ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("·", 0))], [atom], new PunctuationSpacingCompressionResult([]));
        var r = x.consumeLineEdgeGlue([ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.line(0, 0))]);
        Test.equals("both", r.decisions[0].side);
        Test.equals(4.0, r.decisions[0].trimAmount);
        Test.equals(8.0, r.decisions[0].naturalGlue);
        Test.equals("LineEndCenteredPunctuationPairedCompression", r.decisions[0].reason);
        var cap = r.geometry.glueCapacities().get(0);
        if (cap == null) {
            Test.fail("expected glue capacity at 0");
            return Ok(false);
        }
        Test.equals(0.0, cap.leading);
        Test.equals(4.0, cap.trailing);
    
        return Ok(true);
    }

    @:test public static function clusterIndexRangeFindCoveredClusters():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("clusterIndexRangeFindCoveredClusters");
        var cs = [
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("中", 0)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("中", 1)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("中", 2))
        ];
        Test.ok(PunctuationGeometryLedger.clusterIndexRangeFor([], ResultTools.propagate(TextRange.create(0, 3))) == null);
        var a = PunctuationGeometryLedger.clusterIndexRangeFor(cs, ResultTools.propagate(TextRange.create(0, 3)));
        if (a == null) {
            Test.fail("expected range a");
            return Ok(false);
        }
        Test.equals((new IntRange(0, 2)).start, a.start);
        Test.equals((new IntRange(0, 2)).end, a.end);
        var b = PunctuationGeometryLedger.clusterIndexRangeFor(cs, ResultTools.propagate(TextRange.create(1, 2)));
        if (b == null) {
            Test.fail("expected range b");
            return Ok(false);
        }
        Test.equals((new IntRange(1, 1)).start, b.start);
        Test.equals((new IntRange(1, 1)).end, b.end);
        var nil = PunctuationGeometryLedger.clusterIndexRangeFor(cs, ResultTools.propagate(TextRange.create(5, 6)));
        Test.equals("-", nil == null ? "-" : PunctuationGeometryLedgerCoverageSupport.intRangeText(nil));
        var d = PunctuationGeometryLedger.clusterIndexRangeFor(cs, ResultTools.propagate(TextRange.create(0, 1)));
        if (d == null) {
            Test.fail("expected range d");
            return Ok(false);
        }
        Test.equals((new IntRange(0, 0)).start, d.start);
        Test.equals((new IntRange(0, 0)).end, d.end);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("PunctuationGeometryLedgerCoverageTest");
    }
}

/** Shared fixtures and cluster builders for PunctuationGeometryLedgerCoverageTest; the Kotlin test-class lowering admits test functions only. */
class PunctuationGeometryLedgerCoverageSupport {
    public static final em:Float = 16;
    public static final builder = new PunctuationAtomBuilder();

    public static function requireAtom(atom:Null<PunctuationAtom>):PunctuationAtom {
        Test.ok(atom != null);
        return atom;
    }

    public static function start(n:String):Void
        new TestTraceRecorder("PunctuationGeometryLedgerCoverageTest").section(n);

    public static function c(text:String, start:Int, ?advance:Float = 16, ?font:String = "cjk"):Result<Cluster, TiqianError>
        return Ok(new Cluster(ResultTools.propagate(TextRange.create(start, start + text.length)), text, font, advance, text));

    public static function ledger(texts:Array<String>):Result<PunctuationGeometryLedger, TiqianError> {
        var cs:Array<Cluster> = [];
        var atoms:Array<PunctuationAtom> = [];
        var i = 0;
        var pos = 0;
        while (i < texts.length) {
            var x = ResultTools.propagate(c(texts[i], pos));
            cs.push(x);
            var aa = PunctuationGeometryStage.punctuationAtoms(x, em, builder, [], PunctuationGluePlacement.MainlandSimplified, new PunctuationWidthPolicy());
            for (a in aa)
                atoms.push(a);
            pos += texts[i].length;
            i++;
        }
        return Ok(PunctuationGeometryLedger.from(cs, atoms, new PunctuationSpacingCompressor().compress(atoms, em)));
    }

    public static function floatMapText(m:SortedMap<Int, Float>):String {
        var s = "{";
        for (i in 0...m.size()) {
            if (i > 0)
                s += ", ";
            s += m.keyAt(i) + "=" + m.get(m.keyAt(i));
        }
        return s + "}";
    }

    public static function intRangeText(r:IntRange):String {
        var s = "[";
        var i = r.start;
        while (i <= r.end) {
            if (i > r.start)
                s += ", ";
            s += i;
            i++;
        }
        return s + "]";
    }

    public static function budgetAt(entries:Array<Int>, value:Float):SortedMap<Int, Float> {
        var b = SortedMap.builder();
        for (k in entries)
            b.put(k, value);
        return b.build();
    }

    public static function line(s:Int, e:Int):Result<LineOptimization.LineCandidate, TiqianError>
        return Ok(ResultTools.propagate(LineCandidate.create(new IntRange(s, e), ResultTools.propagate(TextRange.create(s, e + 1)), 32, 32)));
}
