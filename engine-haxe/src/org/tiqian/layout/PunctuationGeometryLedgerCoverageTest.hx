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
using std.RecordCopy;

@:test class PunctuationGeometryLedgerCoverageTest {
    @:test public static function budgetsResolveAdvancesThroughRemainingGlue():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("budgetsResolveAdvancesThroughRemainingGlue");
        var x = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["。", "「", "中"]));
        var resolved = x.resolveClusters();
        TracedAssertions.assertEqualsFloat(8, resolved[0].advance);
        TracedAssertions.assertEqualsFloat(16, resolved[1].advance);
        TracedAssertions.assertEqualsFloat(16, resolved[2].advance);
        TracedAssertions.assertTrue(resolved[2] == x.resolveClusters()[2]);
    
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
        TracedAssertions.assertEqualsIntSet(ek.build(), ak.build());
        TracedAssertions.assertEqualsFloat(8, m.get(1).leading);
        TracedAssertions.assertEqualsFloat(0, m.get(1).trailing);
        TracedAssertions.assertEqualsRendered("false", m.get(1).paired ? "true" : "false");
    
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
        TracedAssertions.assertEqualsFloat(4, x.get(1).leading);
        var y = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["。", "「"]))
            .consumeLeadingByCluster(PunctuationGeometryLedgerCoverageSupport.budgetAt([1], 100.0));
        TracedAssertions.assertTrue(!y.glueCapacities().has(1));
    
        return Ok(true);
    }

    @:test public static function justificationDeltasAndStructuralChannelsFeedResolvedAdvance():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("justificationDeltasAndStructuralChannelsFeedResolvedAdvance");
        var base = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["「", "中"]));
        TracedAssertions.assertEqualsFloat(16, base.resolveClusters()[0].advance);
        var b = SortedMap.builder();
        b.put(0, 1.5);
        var justified = base.addJustificationDeltas(b.build());
        TracedAssertions.assertEqualsFloat(17.5, justified.resolveClusters()[0].advance);
        TracedAssertions.assertEqualsFloat(1.5, justified.toDecisionInfo()[0].justificationDelta);
        TracedAssertions.assertEqualsFloat(0, base.toDecisionInfo()[0].justificationDelta);
        var s = SortedMap.builder();
        s.put(0, 2.0);
        var spread = base.withRubySpread(s.build());
        TracedAssertions.assertEqualsFloat(18, spread.resolveClusters()[0].advance);
        TracedAssertions.assertEqualsFloat(2, spread.toDecisionInfo()[0].rubySpread);
        var r = SortedMap.builder();
        r.put(0, 3.0);
        var trimmed = base.withRawEdgeTrims(r.build());
        TracedAssertions.assertEqualsFloat(13, trimmed.resolveClusters()[0].advance);
        var r2 = SortedMap.builder();
        r2.put(0, 20.0);
        var trimmedTwice = trimmed.withRawEdgeTrims(r2.build());
        TracedAssertions.assertEqualsFloat(0, trimmedTwice.resolveClusters()[0].advance);
        var empty = SortedMap.builder().build();
        TracedAssertions.assertTrue(base.withRubySpread(empty) == base);
        TracedAssertions.assertTrue(base.withRawEdgeTrims(empty) == base);
        TracedAssertions.assertTrue(base.withInlineBoxAdvances(empty) == base);
        var box = SortedMap.builder();
        box.put(0, 4.0);
        var boxed = base.withInlineBoxAdvances(box.build());
        TracedAssertions.assertEqualsFloat(20, boxed.resolveClusters()[0].advance);
    
        return Ok(true);
    }

    @:test public static function geometryWithoutBudgetFallsBackToBodyWidth():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("geometryWithoutBudgetFallsBackToBodyWidth");
        var x = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["「", "中"]));
        var e = SortedMap.builder().build();
        var y = new PunctuationGeometryLedger(x.naturalClusters, x.geometries, e);
        TracedAssertions.assertEqualsFloat(8, y.resolveClusters()[0].advance);
        var d = y.addJustificationDeltas(PunctuationGeometryLedgerCoverageSupport.budgetAt([0], 1))
            .withRubySpread(PunctuationGeometryLedgerCoverageSupport.budgetAt([0], 2))
            .withRawEdgeTrims(PunctuationGeometryLedgerCoverageSupport.budgetAt([0], 1));
        TracedAssertions.assertEqualsFloat(10, d.resolveClusters()[0].advance);
    
        return Ok(true);
    }

    @:test public static function decisionInfoListsEveryGeometryWithBudgets():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("decisionInfoListsEveryGeometryWithBudgets");
        var i = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["。", "中"])).toDecisionInfo()[0];
        TracedAssertions.assertEqualsInt(1, ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["。", "中"])).toDecisionInfo().length);
        TracedAssertions.assertEqualsRendered("TextRange(start=0, end=1)", i.range.toString());
        TracedAssertions.assertEqualsString("。", i.sourceText);
        TracedAssertions.assertEqualsFloat(16, i.baseAdvance);
        TracedAssertions.assertEqualsFloat(8, i.bodyWidth);
        TracedAssertions.assertEqualsFloat(0, i.leadingGlueNatural);
        TracedAssertions.assertEqualsFloat(8, i.trailingGlueNatural);
        TracedAssertions.assertEqualsFloat(16, i.resolvedAdvance);
        TracedAssertions.assertEqualsString("PunctuationGeometryLedger", i.source);
    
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
        TracedAssertions.assertEqualsIntSet(ek.build(), ak.build());
        var a = new PunctuationSpacingAdjustment(ResultTools.propagate(TextRange.create(0, 1)), ResultTools.propagate(TextRange.create(0, 1)), "「", "「", 8, 4, 4, "leading-side");
        var y = PunctuationGeometryLedger.from(cs, aa, new PunctuationSpacingCompressionResult([a]));
        TracedAssertions.assertEqualsFloat(4, y.glueCapacities().get(0).leading);
        TracedAssertions.assertEqualsFloat(8, y.glueCapacities().get(1).leading);
        var atom:PunctuationAtom = PunctuationGeometryLedgerCoverageSupport.requireAtom(PunctuationGeometryLedgerCoverageSupport.builder.build('·', ResultTools.propagate(TextRange.create(0, 1)), PunctuationGeometryLedgerCoverageSupport.em,
            new PunctuationInkInput(16, new Rect(2, 4, 10, 12), 8, -2)));
        var ca = [
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("·", 0)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("中", 1))
        ];
        var ct = new PunctuationSpacingAdjustment(ResultTools.propagate(TextRange.create(0, 1)), ResultTools.propagate(TextRange.create(0, 1)), "·", "中", 8, 2, 6, "centred");
        var cy = PunctuationGeometryLedger.from(ca, [atom], new PunctuationSpacingCompressionResult([ct]));
        var cap = cy.glueCapacities().get(0);
        TracedAssertions.assertTrue(cap.paired);
        TracedAssertions.assertEqualsFloat(0, cap.leading);
        TracedAssertions.assertEqualsFloat(4, cap.trailing);
    
        return Ok(true);
    }

    @:test public static function attachedInlineBoundariesRequireAlignmentAndRunOnlyWithAttachments():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("attachedInlineBoundariesRequireAlignmentAndRunOnlyWithAttachments");
        var x = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["。", "中"]));
        TracedAssertions.assertFailsWith(null,
            function() return x.resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None], [], PunctuationGeometryLedgerCoverageSupport.em));
        var r = ResultTools.propagate(x.resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.None], [], PunctuationGeometryLedgerCoverageSupport.em));
        TracedAssertions.assertTrue(r.decisions.length == 0);
        TracedAssertions.assertTrue(r.trailingGlueByCluster.size() == 0);
        var p = ResultTools.propagate(ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["中", "中"]))
            .resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.Previous], [], PunctuationGeometryLedgerCoverageSupport.em));
        TracedAssertions.assertTrue(p.decisions.length == 0);
        return Ok(true);
    }

    @:test public static function attachedInlineBoundaryAtLineEndConsumesTrailingGlue():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("attachedInlineBoundaryAtLineEndConsumesTrailingGlue");
        var x = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["」", "ref"]));
        var r = ResultTools.propagate(x.resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.Previous], [],
            PunctuationGeometryLedgerCoverageSupport.em));
        TracedAssertions.assertEqualsRendered("TextRange(start=0, end=4)", r.decisions[0].range.toString());
        TracedAssertions.assertEqualsString("」", r.decisions[0].leftChar);
        TracedAssertions.assertEqualsString("\u0000", r.decisions[0].rightChar);
        TracedAssertions.assertEqualsString("AttachedInlineVirtualPunctuationBoundary:line-end", r.decisions[0].reason);
        TracedAssertions.assertEqualsFloat(8, r.decisions[0].reduction);
        TracedAssertions.assertEqualsFloat(8, r.geometry.resolveClusters()[0].advance);
        TracedAssertions.assertTrue(r.trailingGlueByCluster.size() == 0);
    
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
        TracedAssertions.assertEqualsString("AttachedInlineVirtualPunctuationBoundary:adjacent-punctuation", r.decisions[0].reason);
        TracedAssertions.assertEqualsFloat(16, r.decisions[0].naturalInnerGlue);
        TracedAssertions.assertEqualsFloat(8, r.decisions[0].adjustedInnerGlue);
        TracedAssertions.assertEqualsFloat(8, r.decisions[0].reduction);
        TracedAssertions.assertEqualsRendered("TextRange(start=0, end=5)", r.decisions[0].range.toString());
        var pre = PunctuationGeometryLedger.from(cs, atoms, new PunctuationSpacingCompressionResult([]))
            .consumeTrailingByCluster(PunctuationGeometryLedgerCoverageSupport.budgetAt([0], 4));
        var b = ResultTools.propagate(pre.resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None], atoms,
            PunctuationGeometryLedgerCoverageSupport.em));
        TracedAssertions.assertEqualsFloat(12, b.decisions[0].naturalInnerGlue);
        TracedAssertions.assertEqualsFloat(4, b.decisions[0].adjustedInnerGlue);
        TracedAssertions.assertTrue(b.trailingGlueByCluster.size() == 0);
        TracedAssertions.assertEqualsFloat(4, b.geometry.glueCapacities().get(2).leading);
    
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
        TracedAssertions.assertEqualsString("AttachedInlineVirtualPunctuationBoundary:ascii-point-mark", r.decisions[0].reason);
        TracedAssertions.assertEqualsFloat(8, r.decisions[0].naturalInnerGlue);
        TracedAssertions.assertEqualsFloat(0, r.decisions[0].adjustedInnerGlue);
        TracedAssertions.assertEqualsString(",", r.decisions[0].rightChar);
    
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
        TracedAssertions.assertEqualsString("AttachedInlineVirtualPunctuationBoundary:line-end", r.decisions[0].reason);
    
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
        TracedAssertions.assertTrue(r.decisions.length == 0);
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
        TracedAssertions.assertEqualsString("AttachedInlineVirtualPunctuationBoundary:natural", n.decisions[0].reason);
        TracedAssertions.assertEqualsFloat(8, n.decisions[0].naturalInnerGlue);
        TracedAssertions.assertEqualsFloat(8, n.decisions[0].adjustedInnerGlue);
        var wide:Array<PunctuationAtom> = [];
        for (atom in caa)
            wide.push(atom.char == "」" ? atom.copy(trailingGlue = ResultTools.propagate(Glue.create(atom.trailingGlue.kind, atom.trailingGlue.min, 12, 12, atom.trailingGlue.priority, atom.trailingGlue.penalty))) : atom);
        var w = ResultTools.propagate(PunctuationGeometryLedger.from(ccs, wide, new PunctuationSpacingCompressionResult([]))
            .resolveAttachedInlinePunctuationBoundaries([InlineAttachment.None, InlineAttachment.Previous, InlineAttachment.None], wide,
                PunctuationGeometryLedgerCoverageSupport.em));
        TracedAssertions.assertEqualsRendered("{1=12}", PunctuationGeometryLedgerCoverageSupport.floatMapText(w.trailingGlueByCluster));
        TracedAssertions.assertEqualsFloat(28, w.geometry.resolveClusters()[1].advance);
    
        return Ok(true);
    }

    @:test public static function lineEdgeTrimConsumesHalfWidthAtEdgesAndSkipsEmptyInputs():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("lineEdgeTrimConsumesHalfWidthAtEdgesAndSkipsEmptyInputs");
        var x = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["」", "中"]));
        TracedAssertions.assertTrue(x.consumeLineEdgeGlue([]).decisions.length == 0);
        var plain = ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.ledger(["中", "中"]));
        TracedAssertions.assertTrue(plain.consumeLineEdgeGlue([ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.line(0, 1))]).decisions.length == 0);
        TracedAssertions.assertTrue(x.consumeLineEdgeGlue([ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.line(1, 0))]).decisions.length == 0);
        var r = x.consumeLineEdgeGlue([ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.line(0, 0))]);
        TracedAssertions.assertEqualsString("trailing", r.decisions[0].side);
        TracedAssertions.assertEqualsFloat(8, r.decisions[0].trimAmount);
        TracedAssertions.assertEqualsFloat(8, r.decisions[0].naturalGlue);
        TracedAssertions.assertEqualsString("LineEndHalfWidthPunctuation", r.decisions[0].reason);
        TracedAssertions.assertEqualsRendered("TextRange(start=0, end=1)", r.decisions[0].clusterRange.toString());
        TracedAssertions.assertEqualsFloat(8, r.geometry.resolveClusters()[0].advance);
        var relaxed = x.consumeLineEdgeGlue([ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.line(0, 0))], false);
        TracedAssertions.assertTrue(relaxed.decisions.length == 0);
        TracedAssertions.assertEqualsFloat(16, relaxed.geometry.resolveClusters()[0].advance);
    
        return Ok(true);
    }

    @:test public static function lineEdgeTrimConsumesCentredPunctuationOncePerLine():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("lineEdgeTrimConsumesCentredPunctuationOncePerLine");
        var atom:PunctuationAtom = PunctuationGeometryLedgerCoverageSupport.requireAtom(PunctuationGeometryLedgerCoverageSupport.builder.build('·', ResultTools.propagate(TextRange.create(0, 1)),
            PunctuationGeometryLedgerCoverageSupport.em, new PunctuationInkInput(16, new Rect(2, 4, 10, 12), 8, -2)));
        var x = PunctuationGeometryLedger.from([ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("·", 0))], [atom], new PunctuationSpacingCompressionResult([]));
        var r = x.consumeLineEdgeGlue([ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.line(0, 0))]);
        TracedAssertions.assertEqualsString("both", r.decisions[0].side);
        TracedAssertions.assertEqualsFloat(4, r.decisions[0].trimAmount);
        TracedAssertions.assertEqualsFloat(8, r.decisions[0].naturalGlue);
        TracedAssertions.assertEqualsString("LineEndCenteredPunctuationPairedCompression", r.decisions[0].reason);
        var cap = r.geometry.glueCapacities().get(0);
        TracedAssertions.assertEqualsFloat(0, cap.leading);
        TracedAssertions.assertEqualsFloat(4, cap.trailing);
    
        return Ok(true);
    }

    @:test public static function clusterIndexRangeFindCoveredClusters():Result<Bool, TiqianError> {
        PunctuationGeometryLedgerCoverageSupport.start("clusterIndexRangeFindCoveredClusters");
        var cs = [
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("中", 0)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("中", 1)),
            ResultTools.propagate(PunctuationGeometryLedgerCoverageSupport.c("中", 2))
        ];
        TracedAssertions.assertTrue(PunctuationGeometryLedger.clusterIndexRangeFor([], ResultTools.propagate(TextRange.create(0, 3))) == null);
        var a = PunctuationGeometryLedger.clusterIndexRangeFor(cs, ResultTools.propagate(TextRange.create(0, 3)));
        TracedAssertions.assertEqualsIntRange(new IntRange(0, 2), a);
        var b = PunctuationGeometryLedger.clusterIndexRangeFor(cs, ResultTools.propagate(TextRange.create(1, 2)));
        TracedAssertions.assertEqualsIntRange(new IntRange(1, 1), b);
        var nil = PunctuationGeometryLedger.clusterIndexRangeFor(cs, ResultTools.propagate(TextRange.create(5, 6)));
        TracedAssertions.assertEqualsRendered("-", nil == null ? "-" : PunctuationGeometryLedgerCoverageSupport.intRangeText(nil));
        var d = PunctuationGeometryLedger.clusterIndexRangeFor(cs, ResultTools.propagate(TextRange.create(0, 1)));
        TracedAssertions.assertEqualsIntRange(new IntRange(0, 0), d);
    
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
        TracedAssertions.assertTrue(atom != null);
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
