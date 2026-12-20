package org.tiqian.shared.prepared_dom;

import std.Result;

/**
 * Prepared paragraph artifact lowering (prepared-dom.ts:641-1024), the shared
 * web/TS-only surface behind the prepared DOM snapshot and the browser
 * renderer.
 *
 * Everything that needs the wire form stays in the glue: JSON parsing, schema
 * and revision checks, semantic normalization, live-element validation,
 * render-text-span validation and the final nested-array serialization. This
 * module consumes the already validated typed plan and returns typed markup
 * nodes, so its arithmetic and emitted strings are byte-identical to the TS
 * oracle.
 *
 * The merge pass compares three signature strings per cell. The oracle derives
 * them with JSON.stringify over the parsed wire object; those strings are
 * computed by the glue and carried on the typed cell (see PreparedPlanCell), so
 * no JSON writer is needed here and the comparison stays identical.
 */
@:mainOnly
class PreparedArtifact {

    /**
     * Lowers one prepared plan to the sparse DOM wire (prepared-dom.ts
     * renderPreparedParagraphArtifact, minus the glue-owned validation and
     * serialization).
     */
    public static function renderPreparedParagraphArtifact(plan:PreparedPlan, locale:String, options:PreparedArtifactOptions):Result<PreparedArtifactResult, PreparedDomError> {
        final semantics = options.semantics;
        final renderTextSpans = options.renderTextSpans;
        final emphasisRanges = plan.emphasisRanges;
        final inlineBoxes = inlineBoxesFor(plan.inlineEdges, options.inlineBoxes);
        final spacingCarrierAdvances:Array<PreparedSpacingCarrierAdvance> = plan.spacingCarrierAdvances == null ? [] : plan.spacingCarrierAdvances;
        final root = Markup.renderedContainer("", []);
        final openSemantics:Array<OpenSemanticContainer> = [];
        final styleClassFor = options.styleClassFor;
        var inlineObjectCount = 0;
        var dustEpsilon = PreparedDom.SPACING_DUST_EPSILON;
        var lineIndex = 0;
        while (lineIndex < plan.lines.length) {
            final line = plan.lines[lineIndex];
            final height = line.bottom - line.top;
            final first:Null<PreparedPlanCell> = line.cells.length > 0 ? line.cells[0] : null;
            final flowStart = first != null ? first.drawX - first.leadingLayoutAdvance : 0.0;
            final firstInlineStart = first != null ? inlineStartAt(inlineBoxes, first.rangeStart) : 0.0;
            if (first != null && Math.abs(first.leadingLayoutAdvance - firstInlineStart) > PreparedDom.RENDER_FLOW_EPSILON_PX) {
                return Err(SnapshotRenderFlowMismatch("line=" + lineIndex + ";leading-layout-advance"));
            }
            final cells:Array<PreparedRunTyped> = [];
            var cellIndex = 0;
            while (cellIndex < line.cells.length) {
                final cell = line.cells[cellIndex];
                final next:Null<PreparedPlanCell> = cellIndex + 1 < line.cells.length ? line.cells[cellIndex + 1] : null;
                final trailingInlineEdge = inlineEndAt(inlineBoxes, cell.rangeEnd);
                final nextLeadingInlineEdge = next != null ? inlineStartAt(inlineBoxes, next.rangeStart) : 0.0;
                final rawTrailingGap = next != null
                    ? next.drawX - cell.drawX - cell.naturalWidth - trailingInlineEdge - nextLeadingInlineEdge
                    : line.hyphenAdvance > 0
                        ? 0.0
                        : line.indent + line.visualWidth - cell.drawX - cell.naturalWidth - trailingInlineEdge;
                final layoutTrailingGap = Math.abs(rawTrailingGap) < dustEpsilon ? 0.0 : rawTrailingGap;
                final bopomofoHere = bopomofoAt(plan.bopomofoDecisions, cell.rangeEnd);
                final hasBopomofo = bopomofoHere.length > 0;
                final naturalAdvance:Float = cell.advance != null ? cell.advance : cell.naturalWidth;
                final bopomofoAdvanceWidth = !hasBopomofo
                    ? 0.0
                    : next != null
                        ? Math.max(layoutTrailingGap, 0.0)
                        : Math.max(naturalAdvance - cell.naturalWidth - trailingInlineEdge, 0.0);
                final trailingGap = hasBopomofo ? 0.0 : layoutTrailingGap;
                final styleItalic = cell.style != null && cell.style.italic == true;
                final carrierAdvance = inlineCarrierEligible(next != null, cell.renderFontFamily != null)
                    ? spacingCarrierAdvanceFor(spacingCarrierAdvances, cell.rangeStart, cell.rangeEnd)
                    : null;
                var cellRenderFontFamilies:Array<String> = [];
                var familiesErr:Null<PreparedDomError> = null;
                switch (renderFontFamiliesFor(renderTextSpans, cell.rangeStart, cell.rangeEnd)) {
                    case Ok(families): cellRenderFontFamilies = families;
                    case Err(err): familiesErr = err;
                }
                if (familiesErr != null)
                    return Err(familiesErr);
                final run:PreparedRunTyped = {
                    rangeStart: cell.rangeStart,
                    rangeEnd: cell.rangeEnd,
                    source: cell.source,
                    display: cell.display,
                    drawX: cell.drawX,
                    naturalWidth: cell.naturalWidth,
                    shapingBoundary: cell.shapingBoundary,
                    openTypeFeatures: cell.openTypeFeatures,
                    renderFontFamilies: cellRenderFontFamilies,
                    trailingGap: trailingGap,
                    spacing: PreparedDom.preparedSpacing(trailingGap, dustEpsilon),
                    semanticPath: semanticsFor(semantics, cell.rangeStart, cell.rangeEnd),
                    styleDelta: cell.style,
                    italicEffect: styleItalic || (cell.latin && rangeContains(emphasisRanges, cell.rangeStart)),
                    dashStrategy: cell.dashStrategy,
                    shapingLanguage: cell.shapingLanguage,
                    resolvedFace: cell.resolvedFace,
                    glyphIds: cell.glyphIds,
                    shapingEvidence: cell.shapingEvidence,
                    punctuationInkFloor: cell.punctuationInkFloor,
                    punctuationBodyWidth: cell.punctuationBodyWidth,
                    spacingCarrierAdvance: carrierAdvance,
                    evidenceRenderFontFamily: cell.renderFontFamily,
                    inlineObjectAdvance: cell.inlineObject,
                    bopomofoAdvanceWidth: bopomofoAdvanceWidth,
                    styleSignature: cell.styleSignature,
                    punctuationSignature: cell.punctuationSignature,
                    semanticSignature: null
                };
                cells.push(run);
                cellIndex += 1;
            }
            var signatureIndex = 0;
            while (signatureIndex < cells.length) {
                cells[signatureIndex].semanticSignature = pathSignature(cells[signatureIndex].semanticPath);
                signatureIndex += 1;
            }
            final children:Array<PreparedLineChild> = [];
            var pending:Null<PreparedRunTyped> = null;
            var childIndex = 0;
            while (childIndex < cells.length) {
                final cell = cells[childIndex];
                if (cell.inlineObjectAdvance != null) {
                    if (pending != null) {
                        children.push(runChild(pending));
                        pending = null;
                    }
                    children.push(inlineObjectChild(cell));
                    childIndex += 1;
                    continue;
                }
                if (pending != null) {
                                    final pendingSignature:PreparedRunSignature = {
                    rangeStart: pending.rangeStart,
                    rangeEnd: pending.rangeEnd,
                    source: pending.source,
                    display: pending.display,
                    naturalWidth: pending.naturalWidth,
                    trailingGap: pending.trailingGap,
                    shapingBoundary: pending.shapingBoundary,
                    openTypeFeatures: pending.openTypeFeatures == null ? null : pending.openTypeFeatures.copy(),
                    renderFontFamilies: pending.renderFontFamilies.copy(),
                    spacing: pending.spacing,
                    italicEffect: pending.italicEffect,
                    dashStrategy: pending.dashStrategy,
                    evidenceRenderFontFamily: pending.evidenceRenderFontFamily,
                    styleSignature: pending.styleSignature,
                    punctuationSignature: pending.punctuationSignature,
                    semanticSignature: pending.semanticSignature
                };
                                    final cellSignature:PreparedRunSignature = {
                    rangeStart: cell.rangeStart,
                    rangeEnd: cell.rangeEnd,
                    source: cell.source,
                    display: cell.display,
                    naturalWidth: cell.naturalWidth,
                    trailingGap: cell.trailingGap,
                    shapingBoundary: cell.shapingBoundary,
                    openTypeFeatures: cell.openTypeFeatures == null ? null : cell.openTypeFeatures.copy(),
                    renderFontFamilies: cell.renderFontFamilies.copy(),
                    spacing: cell.spacing,
                    italicEffect: cell.italicEffect,
                    dashStrategy: cell.dashStrategy,
                    evidenceRenderFontFamily: cell.evidenceRenderFontFamily,
                    styleSignature: cell.styleSignature,
                    punctuationSignature: cell.punctuationSignature,
                    semanticSignature: cell.semanticSignature
                };
                    if (PreparedDom.canMergePreparedRun(pendingSignature, cellSignature)) {
                        pending = mergeRunInto(pending, cellSignature);
                    } else {
                        children.push(runChild(pending));
                        pending = cell;
                    }
                } else {
                    pending = cell;
                }
                final rubyAtEnd = rubyAt(plan.rubyDecisions, cell.rangeEnd);
                final bopomofoAtEnd = bopomofoAt(plan.bopomofoDecisions, cell.rangeEnd);
                if (rubyAtEnd != null || bopomofoAtEnd.length > 0) {
                    if (pending != null) {
                        children.push(runChild(pending));
                        pending = null;
                    }
                }
                if (rubyAtEnd != null) {
                    final ruby:PlanRubyAnnotation = rubyAtEnd;
                    children.push(rubyChild(ruby, line.top, cell.semanticPath));
                }
                var zoneIndex = 0;
                while (zoneIndex < bopomofoAtEnd.length) {
                    final zone:PlanBopomofoZone = bopomofoAtEnd[zoneIndex];
                    children.push(bopomofoChild(zone, cell.bopomofoAdvanceWidth, line.top, line.bottom - line.top, cell.semanticPath));
                    zoneIndex += 1;
                }
                childIndex += 1;
            }
            if (pending != null) {
                children.push(runChild(pending));
                pending = null;
            }
            final last:Null<PreparedPlanCell> = line.cells.length > 0 ? line.cells[line.cells.length - 1] : null;
            final flowEnd = last != null ? last.drawX + last.naturalWidth + inlineEndAt(inlineBoxes, last.rangeEnd) : 0.0;
            final hyphenLeadingGap = line.hyphenAdvance > 0 ? line.indent + line.visualWidth - flowEnd : 0.0;
            var inlineEdgeWidth = 0.0;
            var edgeIndex = 0;
            while (edgeIndex < line.cells.length) {
                inlineEdgeWidth += inlineStartAt(inlineBoxes, line.cells[edgeIndex].rangeStart)
                    + inlineEndAt(inlineBoxes, line.cells[edgeIndex].rangeEnd);
                edgeIndex += 1;
            }
            var childFlow = 0.0;
            var flowIndex = 0;
            while (flowIndex < children.length) {
                final child = children[flowIndex];
                if (child.kind == "run") {
                    final run:PreparedRunTyped = child.run;
                    childFlow += run.naturalWidth + run.trailingGap;
                } else if (child.kind == "inlineObject") {
                    final cell:PreparedRunTyped = child.cell;
                    childFlow += cell.naturalWidth
                        + (Math.abs(child.carrierMargin) >= PreparedDom.SPACING_EPSILON ? child.carrierMargin : 0.0);
                } else if (child.kind == "bopomofo") {
                    childFlow += child.width;
                }
                flowIndex += 1;
            }
            final expectedFlowWidth = flowStart + inlineEdgeWidth + childFlow + hyphenLeadingGap + line.hyphenAdvance;
            final coreLineWidth = line.indent + line.visualWidth + line.hyphenAdvance;
            if (Math.abs(expectedFlowWidth - coreLineWidth) > PreparedDom.RENDER_FLOW_EPSILON_PX) {
                // Rebuild the same line before adding any nodes to the paragraph.
                if (dustEpsilon == PreparedDom.SPACING_DUST_EPSILON) {
                    dustEpsilon = PreparedDom.FALLBACK_SPACING_DUST_EPSILON;
                    continue;
                }
                return Err(SnapshotRenderFlowMismatch("line=" + lineIndex));
            }
            dustEpsilon = PreparedDom.SPACING_DUST_EPSILON;
            final markerStyles:Array<String> = [
                "--tq-line-height:" + Markup.px(height) + "!important",
                "--tq-line-baseline-offset:" + Markup.px(-(line.bottom - line.baseline)) + "!important"
            ];
            if (Math.abs(flowStart) >= PreparedDom.SPACING_EPSILON) {
                markerStyles.push("--tq-line-flow-start:" + Markup.px(flowStart) + "!important");
            }
            final markerAttributes:Array<AttributeEntry> = [];
            Markup.setAttribute(markerAttributes, "aria-hidden", "true");
            Markup.setAttribute(markerAttributes, "class", "tq-line");
            Markup.setAttribute(markerAttributes, "data-tq-copy-ignore", "true");
            Markup.setAttribute(markerAttributes, "data-tq-geometry", "true");
            Markup.setAttribute(markerAttributes, "data-tq-line-empty", "" + (line.cells.length == 0));
            Markup.setAttribute(markerAttributes, "data-tq-line-end", line.endReason);
            Markup.setAttribute(markerAttributes, "data-tq-line-top", Markup.geometryNumber(line.top));
            Markup.setAttribute(markerAttributes, "data-tq-line-bottom", Markup.geometryNumber(line.bottom));
            Markup.setAttribute(markerAttributes, "data-tq-line-baseline", Markup.geometryNumber(line.baseline));
            Markup.setAttribute(markerAttributes, "data-tq-line-flow-width", Markup.geometryNumber(expectedFlowWidth));
            Markup.setAttribute(markerAttributes, "data-tq-line-index", "" + lineIndex);
            Markup.setAttribute(markerAttributes, "data-tq-line-range", "" + line.rangeStart + "-" + line.rangeEnd);
            if (Math.abs(flowStart) >= PreparedDom.SPACING_EPSILON) {
                Markup.setAttribute(markerAttributes, "data-tq-line-shift", "true");
            }
            Markup.setAttribute(markerAttributes, "data-tq-line-width", Markup.geometryNumber(coreLineWidth));
            Markup.setAttribute(markerAttributes, "data-tq-paragraph-height", Markup.geometryNumber(plan.height));
            Markup.applyDynamicStyles(markerAttributes, markerStyles, styleClassFor);
            currentContainer(root, openSemantics).appendChild(Markup.renderedElement("span", markerAttributes, null, false));

            var renderIndex = 0;
            while (renderIndex < children.length) {
                final child = children[renderIndex];
                final container = semanticContainerFor(root, openSemantics, child.semanticPath, options.cjkStrongSemantics, options.liveSource);
                if (child.kind == "run") {
                    final run:PreparedRunTyped = child.run;
                    final spacingBoundary = run.spacing.px > 0 ? markSpacingEnds(openSemantics, run.rangeEnd, run.spacing.px) : "";
                    final renderInput:PreparedRunRenderInput = {
                        source: run.source,
                        display: run.display,
                        drawX: run.drawX,
                        naturalWidth: run.naturalWidth,
                        shapingBoundary: run.shapingBoundary,
                        openTypeFeatures: run.openTypeFeatures,
                        renderFontFamilies: run.renderFontFamilies,
                        trailingGap: run.trailingGap,
                        spacing: run.spacing,
                        styleDelta: run.styleDelta,
                        italicEffect: run.italicEffect,
                        dashStrategy: run.dashStrategy,
                        shapingLanguage: run.shapingLanguage,
                        resolvedFace: run.resolvedFace,
                        glyphIds: run.glyphIds,
                        shapingEvidence: run.shapingEvidence,
                        punctuationInkFloor: run.punctuationInkFloor,
                        punctuationBodyWidth: run.punctuationBodyWidth,
                        spacingCarrierAdvance: run.spacingCarrierAdvance,
                        evidenceRenderFontFamily: run.evidenceRenderFontFamily
                    };
                    switch (PreparedDom.renderRun(renderInput, styleClassFor, spacingBoundary)) {
                        case Ok(node): container.appendChild(node);
                        case Err(err): return Err(err);
                    }
                } else if (child.kind == "inlineObject") {
                    final cell:PreparedRunTyped = child.cell;
                    final placeholder:InlineObjectPlaceholderCell = {
                        naturalWidth: cell.naturalWidth,
                        rangeStart: cell.rangeStart,
                        rangeEnd: cell.rangeEnd,
                        drawX: cell.drawX
                    };
                    container.appendChild(Evidence.inlineObjectPlaceholder(placeholder, child.carrierMargin, styleClassFor));
                    inlineObjectCount += 1;
                } else if (child.kind == "ruby") {
                    final ruby:PlanRubyAnnotation = child.ruby;
                    final annotation:RubyAnnotation = {
                        fontSize: ruby.fontSize,
                        ascent: ruby.ascent,
                        fontFamilies: ruby.fontFamilies,
                        text: ruby.text,
                        fontWeight: ruby.fontWeight,
                        centerX: ruby.centerX,
                        baselineY: ruby.baselineY
                    };
                    container.appendChild(Evidence.rubyAnnotationSpan(annotation, child.lineTop, styleClassFor));
                } else {
                    final zone:PlanBopomofoZone = child.zone;
                    final zoneInput:BopomofoZone = {
                        text: zone.text,
                        fontWeight: zone.fontWeight,
                        fontFamilies: zone.fontFamilies,
                        placements: zone.placements
                    };
                    container.appendChild(Evidence.bopomofoAnnotationSpan(zoneInput, child.width, child.lineTop, child.lineHeight, styleClassFor));
                }
                renderIndex += 1;
            }

            if (line.hyphenAdvance > 0) {
                final hyphenAttributes:Array<AttributeEntry> = [];
                Markup.setAttribute(hyphenAttributes, "aria-hidden", "true");
                Markup.setAttribute(hyphenAttributes, "data-tq-advance", Markup.geometryNumber(line.hyphenAdvance));
                Markup.setAttribute(hyphenAttributes, "data-tq-copy-ignore", "true");
                Markup.setAttribute(hyphenAttributes, "data-tq-engine-hyphen", "true");
                Markup.setAttribute(hyphenAttributes, "data-tq-geometry", "true");
                Markup.setAttribute(hyphenAttributes, "data-tq-x", Markup.geometryNumber(line.indent + line.visualWidth));
                Markup.setAttribute(hyphenAttributes, "lang", locale);
                final hyphenStyles:Array<String> = [];
                if (Math.abs(hyphenLeadingGap) >= PreparedDom.SPACING_EPSILON) {
                    hyphenStyles.push("margin-left:" + Markup.px(hyphenLeadingGap) + "!important");
                }
                Markup.applyDynamicStyles(hyphenAttributes, hyphenStyles, styleClassFor);
                currentContainer(root, openSemantics).appendChild(Markup.renderedElement("span", hyphenAttributes, "-", false));
            }
            final crossing = crossingSpans(semantics, line.rangeEnd);
            final boundaryContainer = semanticContainerFor(root, openSemantics, crossing, options.cjkStrongSemantics, options.liveSource);
            final sentinelAttributes:Array<AttributeEntry> = [];
            Markup.setAttribute(sentinelAttributes, "aria-hidden", "true");
            Markup.setAttribute(sentinelAttributes, "data-tq-copy-ignore", "true");
            Markup.setAttribute(sentinelAttributes, "data-tq-geometry", "true");
            Markup.setAttribute(sentinelAttributes, "data-tq-line-end-sentinel", "" + lineIndex);
            boundaryContainer.appendChild(Markup.renderedElement("span", sentinelAttributes, null, false));
            if (line.endReason == "MandatoryBreak") {
                final hardBreakAttributes:Array<AttributeEntry> = [];
                Markup.setAttribute(hardBreakAttributes, "data-tq-geometry", "true");
                Markup.setAttribute(hardBreakAttributes, "data-tq-hard-break", "true");
                Markup.setAttribute(hardBreakAttributes, "data-tq-src", "\n");
                boundaryContainer.appendChild(Markup.renderedElement("span", hardBreakAttributes, null, false));
            }
            if (lineIndex < plan.lines.length - 1) {
                final breakAttributes:Array<AttributeEntry> = [];
                Markup.setAttribute(breakAttributes, "data-tq-engine-break", line.endReason);
                if (line.endReason != "MandatoryBreak") {
                    Markup.setAttribute(breakAttributes, "aria-hidden", "true");
                    Markup.setAttribute(breakAttributes, "data-tq-copy-ignore", "true");
                }
                boundaryContainer.appendChild(Markup.renderedElement("br", breakAttributes, null, true));
            }
            lineIndex += 1;
        }
        closeContainers(root, openSemantics, 0);
        final nodes = root.children;
        if (plan.lines.length > 0) {
            final endAttributes:Array<AttributeEntry> = [];
            Markup.setAttribute(endAttributes, "aria-hidden", "true");
            Markup.setAttribute(endAttributes, "data-tq-copy-ignore", "true");
            Markup.setAttribute(endAttributes, "data-tq-selection-end", "true");
            nodes.push(Markup.renderedElement("span", endAttributes, "\u200B", false));
        }
        final overlayPlan:EvidenceOverlayPlan = {
            decorationSegments: plan.decorationSegments,
            emphasisDots: plan.emphasisDots,
            fontSize: plan.fontSize,
            overlayWidth: plan.overlayWidth,
            height: plan.height
        };
        final overlayOptions:EvidenceOverlayOptions = { emphasisDotColor: options.emphasisDotColor };
        var overlayErr:Null<PreparedDomError> = null;
        switch (Evidence.appendEvidenceOverlays(nodes, overlayPlan, overlayOptions)) {
            case Ok(_): overlayErr = null;
            case Err(err): overlayErr = err;
        }
        if (overlayErr != null)
            return Err(overlayErr);
        final artifacts:Array<MarkupArtifact> = [];
        var htmlOut = "";
        var nodeIndex = 0;
        while (nodeIndex < nodes.length) {
            final node = nodes[nodeIndex];
            htmlOut += node.html;
            artifacts.push(node.artifact);
            nodeIndex += 1;
        }
        return Ok({
            html: htmlOut,
            artifact: artifacts,
            liveSemanticCount: options.liveSource ? semantics.length : 0,
            inlineObjectCount: inlineObjectCount,
            markerCount: plan.lines.length
        });
    }

    private static function currentContainer(root:RenderedMarkupContainer, open:Array<OpenSemanticContainer>):RenderedMarkupContainer {
        return open.length == 0 ? root : open[open.length - 1].node;
    }

    /** Attach closed elements inside out, after the last run has set their boundary attributes. */
    private static function closeContainers(root:RenderedMarkupContainer, open:Array<OpenSemanticContainer>, depth:Int):Void {
        while (open.length > depth) {
            final node = open[open.length - 1].node;
            open.pop();
            currentContainer(root, open).appendChild(node);
        }
    }

    /**
     * Keeps the common prefix of the semantic path open across runs and lines.
     * Span indices are the identities assigned during semantic normalization.
     */
    private static function semanticContainerFor(root:RenderedMarkupContainer, open:Array<OpenSemanticContainer>,
        path:Array<PreparedSemanticSpan>, cjkStrong:Array<PreparedCjkStrongSemantic>, liveSource:Bool):RenderedMarkupContainer {
        final limit = open.length < path.length ? open.length : path.length;
        var common = 0;
        while (common < limit && open[common].spanIndex == path[common].index) {
            common += 1;
        }
        closeContainers(root, open, common);

        // Build attributes only for newly opened elements.
        var pathIndex = common;
        while (pathIndex < path.length) {
            final semantic = path[pathIndex];
            var cjkWeight:Null<Float> = null;
            var strongIndex = 0;
            while (strongIndex < cjkStrong.length) {
                final strong = cjkStrong[strongIndex];
                if (strong.start == semantic.start && strong.end == semantic.end) {
                    cjkWeight = strong.weight;
                    break;
                }
                strongIndex += 1;
            }
            final attributes:Array<AttributeEntry> = [];
            var wrapper:RenderedMarkupContainer;
            if (liveSource) {
                Markup.setAttribute(attributes, PreparedDom.LIVE_SEMANTIC_INDEX_ATTRIBUTE, "" + semantic.sourceIndex);
                wrapper = Markup.renderedContainer("span", attributes);
            } else {
                var attrIndex = 0;
                while (attrIndex < semantic.attributes.length) {
                    attributes.push({ name: semantic.attributes[attrIndex].name, value: semantic.attributes[attrIndex].value });
                    attrIndex += 1;
                }
                Markup.setAttribute(attributes, "data-tq-source-semantic", "true");
                if (cjkWeight != null) {
                    final weight:Float = cjkWeight;
                    Markup.setAttribute(attributes, "data-tq-cjk-emphasis", "true");
                    Markup.setAttribute(attributes, "style", "font-weight:" + weight + "!important");
                }
                wrapper = Markup.renderedContainer(semantic.tagName, attributes);
            }
            open.push({ spanIndex: semantic.index, end: semantic.end, tagName: semantic.tagName, node: wrapper });
            pathIndex += 1;
        }
        return currentContainer(root, open);
    }

    /** Plan inline edges win over caller boxes (prepared-dom.ts:708). */
    private static function inlineBoxesFor(edges:Array<InlineEdgeEntry>, optionBoxes:Array<InlineBoxEntry>):Array<InlineBoxEntry> {
        if (edges.length == 0) {
            return optionBoxes;
        }
        final entries:Array<InlineBoxEntry> = [];
        var index = 0;
        while (index < edges.length) {
            final edge = edges[index];
            if (edge.inlineStart != null) {
                final startPx:Float = edge.inlineStart;
                entries.push({ start: edge.offset, end: edge.offset, inlineStartPx: startPx, inlineEndPx: 0.0 });
            }
            if (edge.inlineEnd != null) {
                final endPx:Float = edge.inlineEnd;
                entries.push({ start: edge.offset, end: edge.offset, inlineStartPx: 0.0, inlineEndPx: endPx });
            }
            index += 1;
        }
        return entries;
    }

    /** InlineCarrierEligibility: a line-end cell and a cell drawn in its evidence face keep the block carrier. */
    private static function inlineCarrierEligible(hasNextCell:Bool, drawnInEvidenceFace:Bool):Bool {
        return hasNextCell && !drawnInEvidenceFace;
    }

    /** U+00A0 advance of the shaped segment that contains the cell range, or null when no segment does. */
    private static function spacingCarrierAdvanceFor(advances:Array<PreparedSpacingCarrierAdvance>, start:Float, end:Float):Null<Float> {
        for (entry in advances) {
            if (entry.rangeStart <= start && end <= entry.rangeEnd) return entry.advance;
        }
        return null;
    }

    /** Summed inline-start width at one offset (prepared-dom.ts:721). */
    private static function inlineStartAt(boxes:Array<InlineBoxEntry>, offset:Float):Float {
        var sum = 0.0;
        var index = 0;
        while (index < boxes.length) {
            if (boxes[index].start == offset) {
                sum += boxes[index].inlineStartPx;
            }
            index += 1;
        }
        return sum;
    }

    /** Summed inline-end width at one offset (prepared-dom.ts:722). */
    private static function inlineEndAt(boxes:Array<InlineBoxEntry>, offset:Float):Float {
        var sum = 0.0;
        var index = 0;
        while (index < boxes.length) {
            if (boxes[index].end == offset) {
                sum += boxes[index].inlineEndPx;
            }
            index += 1;
        }
        return sum;
    }

    /** First ruby decision whose base range ends here (Map first-write-wins). */
    private static function rubyAt(rubies:Array<PlanRubyAnnotation>, end:Float):Null<PlanRubyAnnotation> {
        var index = 0;
        while (index < rubies.length) {
            if (rubies[index].baseRangeEnd == end) {
                return rubies[index];
            }
            index += 1;
        }
        return null;
    }

    /** All bopomofo zones whose base range ends here, in plan order. */
    private static function bopomofoAt(zones:Array<PlanBopomofoZone>, end:Float):Array<PlanBopomofoZone> {
        final matches:Array<PlanBopomofoZone> = [];
        var index = 0;
        while (index < zones.length) {
            if (zones[index].baseRangeEnd == end) {
                matches.push(zones[index]);
            }
            index += 1;
        }
        return matches;
    }

    /** Semantics fully containing the cell range (prepared-dom.ts:727). */
    private static function semanticsFor(semantics:Array<PreparedSemanticSpan>, rangeStart:Float, rangeEnd:Float):Array<PreparedSemanticSpan> {
        final matches:Array<PreparedSemanticSpan> = [];
        var index = 0;
        while (index < semantics.length) {
            final span = semantics[index];
            if (rangeStart >= span.start && rangeEnd <= span.end) {
                matches.push(span);
            }
            index += 1;
        }
        return matches;
    }

    /** Mark both sides of a semantic boundary while keeping the run advance intact. */
    private static function markSpacingEnds(open:Array<OpenSemanticContainer>, rangeEnd:Float, gap:Float):String {
        final tags:Array<String> = [];
        for (index in 0...open.length) {
            final frame = open[index];
            if (frame.end != rangeEnd) continue;
            tags.push(frame.tagName);
            frame.node.setAttribute("data-tq-spacing-end", Markup.px(gap));
        }
        return tags.join(" ");
    }

    /** Semantics strictly crossing the line boundary (prepared-dom.ts:729). */
    private static function crossingSpans(semantics:Array<PreparedSemanticSpan>, offset:Float):Array<PreparedSemanticSpan> {
        final matches:Array<PreparedSemanticSpan> = [];
        var index = 0;
        while (index < semantics.length) {
            final span = semantics[index];
            if (offset > span.start && offset < span.end) {
                matches.push(span);
            }
            index += 1;
        }
        return matches;
    }

    /** Font families of the innermost render-text span owner (prepared-dom.ts:731). */
    private static function renderFontFamiliesFor(spans:Array<PreparedRenderTextSpan>, rangeStart:Float, rangeEnd:Float):Result<Array<String>, PreparedDomError> {
        final owners:Array<PreparedRenderTextSpan> = [];
        var index = 0;
        while (index < spans.length) {
            final span = spans[index];
            if (rangeStart >= span.start && rangeEnd <= span.end) {
                owners.push(span);
            }
            index += 1;
        }
        if (owners.length == 0) {
            return Ok([]);
        }
        final signature = owners[0].signature;
        var ownerIndex = 1;
        while (ownerIndex < owners.length) {
            if (owners[ownerIndex].signature != signature) {
                return Err(ConflictingPreparedRenderTextSpan);
            }
            ownerIndex += 1;
        }
        return Ok(owners[0].fontFamilies);
    }

    /** Whether offset falls inside one emphasis range. */
    private static function rangeContains(ranges:Array<PreparedEmphasisRange>, offset:Float):Bool {
        var index = 0;
        while (index < ranges.length) {
            if (offset >= ranges[index].start && offset < ranges[index].end) {
                return true;
            }
            index += 1;
        }
        return false;
    }

    /** JSON.stringify over a semantic path (the merge key, prepared-dom.ts:843). */
    private static function pathSignature(path:Array<PreparedSemanticSpan>):String {
        var out = "[";
        var index = 0;
        while (index < path.length) {
            if (index > 0) {
                out += ",";
            }
            out += path[index].signature;
            index += 1;
        }
        return out + "]";
    }

    private static function mergeRunInto(run:PreparedRunTyped, cell:PreparedRunSignature):PreparedRunTyped {
        final merged:PreparedRunTyped = run;
        merged.rangeEnd = cell.rangeEnd;
        merged.source += cell.source;
        merged.display += cell.display;
        merged.naturalWidth += cell.naturalWidth;
        merged.trailingGap += cell.trailingGap;
        return merged;
    }

    private static function runChild(run:PreparedRunTyped):PreparedLineChild {
        final semanticPath = run.semanticPath.copy();
        return {
            kind: "run",
            run: run,
            cell: null,
            carrierMargin: 0.0,
            ruby: null,
            zone: null,
            width: 0.0,
            lineTop: 0.0,
            lineHeight: 0.0,
            semanticPath: semanticPath
        };
    }

    private static function inlineObjectChild(cell:PreparedRunTyped):PreparedLineChild {
        final semanticPath = cell.semanticPath.copy();
        final carrierMargin = cell.trailingGap;
        return {
            kind: "inlineObject",
            run: null,
            cell: cell,
            carrierMargin: carrierMargin,
            ruby: null,
            zone: null,
            width: 0.0,
            lineTop: 0.0,
            lineHeight: 0.0,
            semanticPath: semanticPath
        };
    }

    private static function rubyChild(ruby:PlanRubyAnnotation, lineTop:Float, semanticPath:Array<PreparedSemanticSpan>):PreparedLineChild {
        return {
            kind: "ruby",
            run: null,
            cell: null,
            carrierMargin: 0.0,
            ruby: ruby,
            zone: null,
            width: 0.0,
            lineTop: lineTop,
            lineHeight: 0.0,
            semanticPath: semanticPath.copy()
        };
    }

    private static function bopomofoChild(zone:PlanBopomofoZone, width:Float, lineTop:Float, lineHeight:Float, semanticPath:Array<PreparedSemanticSpan>):PreparedLineChild {
        return {
            kind: "bopomofo",
            run: null,
            cell: null,
            carrierMargin: 0.0,
            ruby: null,
            zone: zone,
            width: width,
            lineTop: lineTop,
            lineHeight: lineHeight,
            semanticPath: semanticPath.copy()
        };
    }
}
