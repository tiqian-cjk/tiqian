// Prepared-DOM value-style rendering (ADR 0053 batch 6). Moved verbatim
// from the package root; root paths remain as compatibility re-export shims.
//
// The lowering itself (string markup, evidence overlays, the prepared paragraph
// artifact) is generated from Haxe into the @tiqian/shared package. This module keeps
// what the generated layer cannot hold: plan wire parsing and validation,
// semantic normalization, live-source and inline-object DOM swaps, the
// value-style registry, and the typed-to-wire artifact serialization.

import {
  LAYOUT_REVISION,
  RENDER_REVISION,
  SNAPSHOT_SCHEMA,
} from "./snapshot-schema.js";
import {
  normalizeLiveSemantics,
  normalizeSnapshotSemantics,
} from "./snapshot-source.js";
import type {
  LiveSemanticSpan,
  SnapshotSemanticSpan,
} from "./snapshot-source.js";
import type { PlanCell, PlanEmphasisRange, PlanLine } from "@tiqian/protocol/org/tiqian/protocol/Plan";
import { EvidenceDecorationKind } from "@tiqian/shared/org/tiqian/shared/prepared_dom/EvidenceDecorationKind";
import { PreparedArtifact } from "@tiqian/shared/org/tiqian/shared/prepared_dom/PreparedArtifact";
import { PreparedDom as GeneratedPreparedDom } from "@tiqian/shared/org/tiqian/shared/prepared_dom/PreparedDom";
import type { AttributeEntry as GeneratedAttributeEntry } from "@tiqian/shared/org/tiqian/shared/prepared_dom/AttributeEntry";
import type { BopomofoZone as GeneratedBopomofoZone } from "@tiqian/shared/org/tiqian/shared/prepared_dom/BopomofoZone";
import type { EvidenceDecorationSegment as GeneratedEvidenceDecorationSegment } from "@tiqian/shared/org/tiqian/shared/prepared_dom/EvidenceDecorationSegment";
import type { EvidenceEmphasisDot as GeneratedEvidenceEmphasisDot } from "@tiqian/shared/org/tiqian/shared/prepared_dom/EvidenceEmphasisDot";
import type { MarkupArtifact as GeneratedMarkupArtifact } from "@tiqian/shared/org/tiqian/shared/prepared_dom/MarkupArtifact";
import type { PreparedArtifactOptions as GeneratedPreparedArtifactOptions } from "@tiqian/shared/org/tiqian/shared/prepared_dom/PreparedArtifactOptions";
import type { PreparedArtifactResult as GeneratedPreparedArtifactResult } from "@tiqian/shared/org/tiqian/shared/prepared_dom/PreparedArtifactResult";
import type { PreparedPlan as GeneratedPreparedPlan } from "@tiqian/shared/org/tiqian/shared/prepared_dom/PreparedPlan";
import type { PreparedPlanCell as GeneratedPreparedPlanCell } from "@tiqian/shared/org/tiqian/shared/prepared_dom/PreparedPlanCell";
import type { PreparedPlanLine as GeneratedPreparedPlanLine } from "@tiqian/shared/org/tiqian/shared/prepared_dom/PreparedPlanLine";
import type { PreparedRenderTextSpan as GeneratedPreparedRenderTextSpan } from "@tiqian/shared/org/tiqian/shared/prepared_dom/PreparedRenderTextSpan";
import type { PreparedSemanticSpan as GeneratedPreparedSemanticSpan } from "@tiqian/shared/org/tiqian/shared/prepared_dom/PreparedSemanticSpan";
import type { RubyAnnotation as GeneratedRubyAnnotation } from "@tiqian/shared/org/tiqian/shared/prepared_dom/RubyAnnotation";
import type { StyleDelta as GeneratedStyleDelta } from "@tiqian/shared/org/tiqian/shared/prepared_dom/StyleDelta";
import type { EnhancedElementContext } from "../../engine/context/enhance-context.js";
import {
  preparedStyleState,
  registerRuntimePreparedValueStyle,
  removePreparedStyleState,
  syncPreparedValueStyles,
} from "./prepared-value-styles.js";
export {
  installPreparedValueStyles,
  releasePreparedParagraphStyles,
  releasePreparedStyleState,
  releasePreparedValueStyleRoot,
} from "./prepared-value-styles.js";
export type { PreparedStyleState } from "./prepared-value-styles.js";

// --- Internal types ---

/** Wire artifact node shape produced by the lowering and serialized here. */
export type PreparedWireArtifact =
  | readonly [string, string]
  | readonly [string, readonly (readonly [string, string])[], readonly PreparedWireArtifact[]];

/** Ruby decision on the plan wire; numeric fields are Number()-mapped. */
interface RubyAnnotation {
  fontSize: number;
  ascent?: number | null;
  fontFamilies?: string[];
  text: string;
  fontWeight?: number | null;
  centerX: number;
  baselineY: number;
}

/** One bopomofo glyph placement on the plan wire. */
interface BopomofoPlacement {
  text: string;
  role: string;
  left: number;
  top: number;
  width: number;
  height: number;
}

/** Bopomofo zone on the plan wire. */
interface BopomofoZone {
  text: string;
  fontWeight: number;
  fontFamilies?: string[];
  placements?: BopomofoPlacement[];
}

/** Interlinear decoration segment on the plan wire. */
interface EvidenceDecorationSegment {
  left: number;
  top: number;
  right: number;
  kind: string;
}

/** Emphasis dot on the plan wire. */
interface EvidenceEmphasisDot {
  clusterRangeStart: number;
  anchorX: number;
  anchorY: number;
  dotDiameter: number;
}


/** Style owner key: either a host Element or the snapshot sentinel marker. */

/** Style delta from the prepared layout plan cell. */
interface StyleDelta {
  fontSize?: number;
  fontWeight?: number;
  italic?: boolean;
}

/** Inline edge entry from the prepared layout plan. */
interface InlineEdgeEntry {
  offset: number;
  inlineStart?: number;
  inlineEnd?: number;
}

/** QuerySelectorAll function signature. */
type QuerySelectorAllFn = (sel: string) => NodeListOf<Element>;

/** Host element shape for applying prepared markup. */
interface PreparedParagraphHost extends Element {
  innerHTML: string;
  querySelectorAll: QuerySelectorAllFn;
}

/** Bridge candidate shape for revision probing. */
interface BridgeCandidateShape {
  version?: unknown;
  semanticReplayRevision?: unknown;
}

/** Style class mapper callback. */
type StyleClassForFn = (declaration: string) => string;

/** Semantic range received from either snapshot or live-source replay. */
interface SnapshotSemanticOption {
  start: number;
  end: number;
  sourceIndex?: number;
  tagName: string;
  attributes?: readonly (readonly [string, string])[];
  order?: number;
}

/** Emphasis dot color resolver callback. */
type EmphasisDotColorFn = (offset: number) => string | null;

/** Overlay options carried by the options bag (wire shape). */
interface EvidenceOverlayOptions {
  emphasisDotColor?: EmphasisDotColorFn | null;
}

export {};


/** Spacing classification for a prepared run. */
interface PreparedSpacingResult {
  kind: string;
  px: number;
}

/** Cell properties read from snapshot JSON and the generated runtime plan. */
interface PreparedLayoutPlanCell {
  rangeStart: number;
  rangeEnd: number;
  source: string;
  display: string;
  drawX: number;
  naturalWidth: number;
  shapingBoundary?: boolean;
  openTypeFeatures?: string[];
  style?: StyleDelta | null;
  styleDelta?: PlanCell["styleDelta"];
  latin?: boolean;
  dashStrategy?: string | null;
  shapingLanguage?: string | null;
  resolvedFace?: string | null;
  glyphIds?: string | null;
  shapingEvidence?: string | null;
  punctuationInkFloor?: number | null;
  punctuationBodyWidth?: number | null;
  renderFontFamily?: string | null;
  inlineObject?: number | null;
  advance?: number | null;
  leadingLayoutAdvance?: number;
}

/** Line properties read from snapshot JSON and the generated runtime plan. */
interface PreparedLayoutPlanLine {
  cells: PreparedLayoutPlanCell[];
  top: number;
  bottom: number;
  baseline: number;
  indent: number;
  visualWidth: number;
  hyphenAdvance: number;
  endReason: string | PlanLine["endReason"];
  rangeStart: number;
  rangeEnd: number;
}

/** Ruby annotation with plan-specific base range. */
interface PlanRubyAnnotation extends RubyAnnotation {
  baseRangeEnd: number;
}

/** Bopomofo zone with plan-specific base range. */
interface PlanBopomofoZone extends BopomofoZone {
  baseRangeEnd: number;
}

/** U+00A0 spacing carrier advance for the cells inside one shaped segment range. */
interface PlanSpacingCarrierAdvance {
  rangeStart: number;
  rangeEnd: number;
  advance: number;
}

/** The plan properties consumed by the prepared DOM renderer. */
interface PreparedLayoutPlan {
  schema: number;
  layoutRevision: string;
  height: number;
  lines: PreparedLayoutPlanLine[];
  emphasisRanges?: ([number, number] | PlanEmphasisRange)[];
  rubyDecisions?: PlanRubyAnnotation[];
  bopomofoDecisions?: PlanBopomofoZone[];
  inlineEdges?: InlineEdgeEntry[];
  decorationSegments?: EvidenceDecorationSegment[];
  emphasisDots?: EvidenceEmphasisDot[];
  spacingCarrierAdvances?: PlanSpacingCarrierAdvance[];
  fontSize?: number;
  overlayWidth?: number;
}

/** Options bag for renderPreparedParagraphArtifact and renderPreparedParagraphInto. */
interface PreparedParagraphRenderOptions {
  styleClassFor?: StyleClassForFn | null;
  semanticReplay?: string;
  sourceText?: string;
  semantics?: readonly SnapshotSemanticOption[];
  liveSemanticElements?: Element[];
  renderTextSpans?: RenderTextSpanEntry[];
  cjkStrongSemantics?: CjkStrongSemanticEntry[];
  inlineBoxes?: InlineBoxEntry[];
  emphasisDotColor?: EmphasisDotColorFn | null;
  inlineObjects?: InlineObjectOptionEntry[];
  evidenceOverlay?: EvidenceOverlayOptions;
}

/** Return value of renderPreparedParagraphArtifact. */
interface PreparedParagraphArtifactResult {
  readonly html: string;
  readonly artifact: PreparedWireArtifact[];
  readonly liveSemanticCount: number;
  readonly inlineObjectCount: number;
  readonly markerCount: number;
}

/** Return value of renderPreparedParagraphInto. */
interface PreparedParagraphIntoResult {
  readonly html: string;
  readonly markers: Element[];
}

/** Run object built during prepared paragraph rendering. */
interface PreparedRun {
  rangeStart: number;
  rangeEnd: number;
  source: string;
  display: string;
  drawX: number;
  naturalWidth: number;
  shapingBoundary: boolean;
  openTypeFeatures?: string[];
  renderFontFamilies: string[];
  trailingGap: number;
  spacing: PreparedSpacingResult;
  semanticPath: (SnapshotSemanticSpan | LiveSemanticSpan)[];
  styleDelta: StyleDelta | null;
  italicEffect: boolean;
  dashStrategy: string | null;
  shapingLanguage: string | null;
  resolvedFace: string | null;
  glyphIds: string | null;
  shapingEvidence: string | null;
  punctuationInkFloor: number | null;
  punctuationBodyWidth: number | null;
  evidenceRenderFontFamily: string | null;
  inlineObjectAdvance: number | null;
  bopomofoAdvanceWidth: number;
  styleSignature: string;
  punctuationSignature: string;
  semanticSignature?: string;
}

/** Inline box entry from plan or options. */
interface InlineBoxEntry {
  start: number;
  end: number;
  inlineStartPx: number;
  inlineEndPx: number;
}

/** Render text span entry from options. */
interface RenderTextSpanEntry {
  start: number;
  end: number;
  fontFamilies: string[];
}

/** CJK strong emphasis entry. */
interface CjkStrongSemanticEntry {
  start: number;
  end: number;
  weight: number;
}

/** Inline object entry from options. */
interface InlineObjectOptionEntry {
  start: number;
  end: number;
  element?: Element;
  marginRight?: number;
}

// --- Single-sourced constants (generated from Haxe) ---

const DEFAULT_LOCALE = GeneratedPreparedDom.DEFAULT_LOCALE;
const LINE_MARKER_SELECTOR = GeneratedPreparedDom.LINE_MARKER_SELECTOR;
const ROOT_SELECTOR = GeneratedPreparedDom.ROOT_SELECTOR;
const LIVE_SEMANTIC_INDEX_ATTRIBUTE = GeneratedPreparedDom.LIVE_SEMANTIC_INDEX_ATTRIBUTE;

// A single Latin letter or digit can lack a shaping boundary in a compact plan.
const SINGLE_LATIN_CELL = /^[\p{Script=Latin}0-9]$/u;
const LATIN_CELL_START = /^[\p{Script=Latin}0-9]/u;
const LATIN_CELL_END = /[\p{Script=Latin}0-9]$/u;

function preparedPlan(value: string | PreparedLayoutPlan): PreparedLayoutPlan {
  return typeof value === "string" ? JSON.parse(value) : value;
}

function preparedLocale(value: string | Record<string, unknown>): string {
  if (typeof value === "string") return value;
  return String(value?.locale ?? DEFAULT_LOCALE);
}

// --- Wire mapping into the generated lowering ---

function toTypedStyleDelta(style: StyleDelta | PlanCell["styleDelta"] | undefined): GeneratedStyleDelta | null {
  if (style == null) return null;
  return {
    fontSize: style.fontSize == null ? null : Number(style.fontSize),
    fontWeight: style.fontWeight == null ? null : Number(style.fontWeight),
    italic: style.italic == null ? null : style.italic === true,
  };
}

function toTypedCell(cell: PreparedLayoutPlanCell, index: number, cells: PreparedLayoutPlanCell[]): GeneratedPreparedPlanCell {
  // PlanJson writes the generated styleDelta under the key style.
  const style = cell.style ?? cell.styleDelta ?? null;
  // Keep adjacent letters and digits eligible for the shared run merger.
  const previous = cells[index - 1];
  const next = cells[index + 1];
  const isolatedLatinCell = SINGLE_LATIN_CELL.test(cell.display) &&
    !(previous?.rangeEnd === cell.rangeStart && LATIN_CELL_END.test(previous.display)) &&
    !(next?.rangeStart === cell.rangeEnd && LATIN_CELL_START.test(next.display));
  return {
    rangeStart: Number(cell.rangeStart),
    rangeEnd: Number(cell.rangeEnd),
    source: String(cell.source),
    display: String(cell.display),
    drawX: Number(cell.drawX),
    naturalWidth: Number(cell.naturalWidth),
    leadingLayoutAdvance: Number(cell.leadingLayoutAdvance),
    advance: cell.advance == null ? null : Number(cell.advance),
    shapingBoundary: cell.shapingBoundary === true || isolatedLatinCell,
    openTypeFeatures: cell.openTypeFeatures == null ? null : Array.from(cell.openTypeFeatures, String),
    style: toTypedStyleDelta(style),
    styleSignature: JSON.stringify(style),
    punctuationSignature: JSON.stringify([
      cell.punctuationInkFloor ?? null,
      cell.punctuationBodyWidth ?? null,
    ]),
    latin: cell.latin === true,
    dashStrategy: cell.dashStrategy ?? null,
    shapingLanguage: cell.shapingLanguage ?? null,
    resolvedFace: cell.resolvedFace ?? null,
    glyphIds: cell.glyphIds ?? null,
    shapingEvidence: cell.shapingEvidence ?? null,
    punctuationInkFloor: cell.punctuationInkFloor ?? null,
    punctuationBodyWidth: cell.punctuationBodyWidth ?? null,
    renderFontFamily: cell.renderFontFamily ?? null,
    inlineObject: cell.inlineObject ?? null,
  };
}

function toTypedLine(line: PreparedLayoutPlanLine): GeneratedPreparedPlanLine {
  // The generated enum carries the same reason name in its kind field.
  const reason = line.endReason;
  return {
    cells: line.cells.map(toTypedCell),
    top: Number(line.top),
    bottom: Number(line.bottom),
    baseline: Number(line.baseline),
    indent: Number(line.indent),
    visualWidth: Number(line.visualWidth),
    hyphenAdvance: Number(line.hyphenAdvance),
    endReason: typeof reason === "object" && reason != null ? reason.tag : String(reason),
    rangeStart: Number(line.rangeStart),
    rangeEnd: Number(line.rangeEnd),
  };
}

function toTypedDecorationSegment(segment: EvidenceDecorationSegment): GeneratedEvidenceDecorationSegment {
  const kind = String(segment.kind);
  if (kind === "ProperNoun") {
    return {
      left: Number(segment.left),
      top: Number(segment.top),
      right: Number(segment.right),
      kind: EvidenceDecorationKind.ProperNoun,
    };
  }
  if (kind === "BookTitle") {
    return {
      left: Number(segment.left),
      top: Number(segment.top),
      right: Number(segment.right),
      kind: EvidenceDecorationKind.BookTitle,
    };
  }
  throw new Error("UnsupportedPreparedDecorationSegment:" + kind);
}

function toTypedEmphasisDot(dot: EvidenceEmphasisDot): GeneratedEvidenceEmphasisDot {
  return {
    clusterRangeStart: Number(dot.clusterRangeStart),
    anchorX: Number(dot.anchorX),
    anchorY: Number(dot.anchorY),
    dotDiameter: Number(dot.dotDiameter),
  };
}

function toTypedRuby(ruby: PlanRubyAnnotation): GeneratedRubyAnnotation {
  return {
    fontSize: Number(ruby.fontSize),
    ascent: Number(ruby.ascent),
    fontFamilies: Array.from(ruby.fontFamilies ?? [], String),
    text: String(ruby.text),
    fontWeight: Number(ruby.fontWeight),
    centerX: Number(ruby.centerX),
    baselineY: Number(ruby.baselineY),
  };
}

function toTypedBopomofoZone(zone: PlanBopomofoZone): GeneratedBopomofoZone {
  const placements = Array.from(zone.placements ?? [], (placement) => ({
    text: String(placement.text),
    role: String(placement.role),
    left: Number(placement.left),
    top: Number(placement.top),
    width: Number(placement.width),
    height: Number(placement.height),
  }));
  return {
    text: String(zone.text),
    fontWeight: Number(zone.fontWeight),
    fontFamilies: Array.from(zone.fontFamilies ?? [], String),
    placements,
  };
}

function toTypedPlan(plan: PreparedLayoutPlan): GeneratedPreparedPlan {
  const rubyDecisions = Array.from(plan.rubyDecisions ?? [], (ruby) => {
    const typed = toTypedRuby(ruby);
    return {
      fontSize: typed.fontSize,
      ascent: typed.ascent,
      fontFamilies: typed.fontFamilies,
      text: typed.text,
      fontWeight: typed.fontWeight,
      centerX: typed.centerX,
      baselineY: typed.baselineY,
      baseRangeEnd: Number(ruby.baseRangeEnd),
    };
  });
  const bopomofoDecisions = Array.from(plan.bopomofoDecisions ?? [], (zone) => {
    const typed = toTypedBopomofoZone(zone);
    return {
      text: typed.text,
      fontWeight: typed.fontWeight,
      fontFamilies: typed.fontFamilies,
      placements: typed.placements,
      baseRangeEnd: Number(zone.baseRangeEnd),
    };
  });
  return {
    height: Number(plan.height),
    lines: plan.lines.map(toTypedLine),
    emphasisRanges: Array.from(plan.emphasisRanges ?? [], (range) =>
      Array.isArray(range) ? { start: Number(range[0]), end: Number(range[1]) } : range),
    rubyDecisions,
    bopomofoDecisions,
    inlineEdges: Array.from(plan.inlineEdges ?? [], (edge) => ({
      offset: Number(edge.offset),
      inlineStart: edge.inlineStart == null ? null : Number(edge.inlineStart),
      inlineEnd: edge.inlineEnd == null ? null : Number(edge.inlineEnd),
    })),
    decorationSegments: plan.decorationSegments == null
      ? null
      : Array.from(plan.decorationSegments, toTypedDecorationSegment),
    emphasisDots: plan.emphasisDots == null
      ? null
      : Array.from(plan.emphasisDots, toTypedEmphasisDot),
    spacingCarrierAdvances: plan.spacingCarrierAdvances == null
      ? null
      : Array.from(plan.spacingCarrierAdvances, (entry) => ({
        rangeStart: Number(entry.rangeStart),
        rangeEnd: Number(entry.rangeEnd),
        advance: Number(entry.advance),
      })),
    fontSize: Number(plan.fontSize),
    overlayWidth: Number(plan.overlayWidth),
  };
}

function toTypedAttribute(entry: readonly [string, string]): GeneratedAttributeEntry {
  return { name: String(entry[0]), value: String(entry[1]) };
}

function toTypedSemantics(
  semantics: readonly (SnapshotSemanticSpan | LiveSemanticSpan)[],
): GeneratedPreparedSemanticSpan[] {
  return semantics.map((span, index) => ({
    index,
    start: Number(span.start),
    end: Number(span.end),
    tagName: String(span.tagName),
    sourceIndex: "sourceIndex" in span ? Number(span.sourceIndex) : 0,
    attributes: "attributes" in span
      ? Array.from(span.attributes, toTypedAttribute)
      : [],
    signature: JSON.stringify(span),
  }));
}

function toTypedRenderTextSpans(
  spans: readonly RenderTextSpanEntry[],
): GeneratedPreparedRenderTextSpan[] {
  return Array.from(spans, (span) => {
    const fontFamilies = Array.from(span.fontFamilies, String);
    return {
      start: Number(span.start),
      end: Number(span.end),
      fontFamilies,
      signature: JSON.stringify(fontFamilies),
    };
  });
}

/** Serializes one typed markup artifact back to the nested wire arrays. */
function artifactToWire(artifact: GeneratedMarkupArtifact): PreparedWireArtifact {
  if (artifact.tag === "Text") {
    return ["#", artifact.text] as const;
  }
  const entries = artifact.entries.map((entry) => [entry.name, entry.value] as const);
  return [
    artifact.tag_,
    entries,
    artifact.children.map(artifactToWire),
  ] as const;
}

function lowerPreparedParagraph(
  planOrJson: string | PreparedLayoutPlan,
  typographyOrLocale: string | Record<string, unknown>,
  options: PreparedParagraphRenderOptions,
): GeneratedPreparedArtifactResult {
  const plan = preparedPlan(planOrJson);
  const locale = preparedLocale(typographyOrLocale);
  const styleClassFor = typeof options.styleClassFor === "function" ? options.styleClassFor : null;
  if (plan?.schema !== SNAPSHOT_SCHEMA || plan?.layoutRevision !== LAYOUT_REVISION) {
    throw new Error("UnsupportedPreparedLayoutRevision");
  }
  const paragraphHeight = Number(plan.height);
  if (!Number.isFinite(paragraphHeight) || paragraphHeight < 0 || !Array.isArray(plan.lines)) {
    throw new Error("InvalidPreparedParagraphGeometry");
  }
  // Runtime commits already have the source of the paragraph.
  const sourceText = options.sourceText ??
    plan.lines.flatMap((line) => line.cells).map((cell) => cell.source).join("");
  const semanticReplay = options.semanticReplay ?? "snapshot-safe";
  if (semanticReplay !== "snapshot-safe" && semanticReplay !== "live-source") {
    throw new Error("UnsupportedPreparedSemanticReplay:" + semanticReplay);
  }
  const liveSource = semanticReplay === "live-source";
  const liveSemanticElements = Array.from(options.liveSemanticElements ?? []);
  const liveSemantics = liveSource
    ? normalizeLiveSemantics(sourceText, options.semantics ?? [])
    : null;
  const semantics = liveSemantics ??
    normalizeSnapshotSemantics(sourceText, options.semantics ?? []);
  if (liveSemantics) {
    const seenSourceIndices = new Set<number>();
    for (const semantic of liveSemantics) {
      const sourceElement = liveSemanticElements[semantic.sourceIndex];
      if (!sourceElement || typeof sourceElement.cloneNode !== "function" ||
          String(sourceElement.tagName ?? "").toLowerCase() !== semantic.tagName) {
        throw new Error(
          "LiveSemanticSourceMismatch:" + semantic.sourceIndex + ":" + semantic.tagName,
        );
      }
      if (seenSourceIndices.has(semantic.sourceIndex)) {
        throw new Error("DuplicateLiveSemanticSource:" + semantic.sourceIndex);
      }
      seenSourceIndices.add(semantic.sourceIndex);
    }
  }
  const renderTextSpans = Array.from(options.renderTextSpans ?? [], (span) => {
    const start = Number(span?.start);
    const end = Number(span?.end);
    const fontFamilies = Array.from(span?.fontFamilies ?? [], String)
      .map((family) => family.trim())
      .filter(Boolean);
    if (!Number.isSafeInteger(start) || !Number.isSafeInteger(end) || start < 0 || end <= start ||
        end > sourceText.length || fontFamilies.length === 0) {
      throw new Error("InvalidPreparedRenderTextSpan");
    }
    return { start, end, fontFamilies };
  });
  const cjkStrongSemantics = Array.from(options.cjkStrongSemantics ?? []);
  const emphasisDotColorFn = typeof options.emphasisDotColor === "function"
    ? options.emphasisDotColor
    : null;
  // The generated option records carry function-valued fields whose nullability
  // is emitted on the return type rather than the function pointer (see the
  // boring TS emitter note), so the null case needs the documented cast.
  const typedOptions = {
    styleClassFor: styleClassFor == null
      ? null
      : { resolve: (declaration: string): string => styleClassFor(declaration) },
    liveSource,
    semantics: toTypedSemantics(semantics),
    renderTextSpans: toTypedRenderTextSpans(renderTextSpans),
    cjkStrongSemantics: Array.from(cjkStrongSemantics, (entry) => ({
      start: Number(entry.start),
      end: Number(entry.end),
      weight: Number(entry.weight),
    })),
    inlineBoxes: Array.from(options.inlineBoxes ?? [], (box) => ({
      start: Number(box.start),
      end: Number(box.end),
      inlineStartPx: Number(box.inlineStartPx),
      inlineEndPx: Number(box.inlineEndPx),
    })),
    emphasisDotColor: emphasisDotColorFn == null
      ? null
      : {
          resolve: (offset: number): string => {
            const color = emphasisDotColorFn(offset);
            return color == null ? "" : String(color);
          },
        },
  };
  // Keep the plain Error contract of the browser and artifact entry points.
  try {
    const rendered = PreparedArtifact.renderPreparedParagraphArtifact(toTypedPlan(plan), locale, typedOptions);
    if (rendered.ok) return rendered.value;
    switch (rendered.error.tag) {
      case "UnsupportedOpenTypeFeatures":
        throw new Error("UnsupportedPreparedOpenTypeFeatures: " + String(rendered.error.signature ?? ""));
      case "InvalidPreparedOverlayGeometry":
        throw new Error("InvalidPreparedOverlayGeometry");
      case "SnapshotRenderFlowMismatch":
        throw new Error("SnapshotRenderFlowMismatch:" + String(rendered.error.detail ?? ""));
      case "ConflictingPreparedRenderTextSpan":
        throw new Error("ConflictingPreparedRenderTextSpan");
    }
  } catch (error) {
    // D3: the generated core throws its enum-carrying exception; the API keeps
    // the plain Error contract callers already handle.
    if (error !== null && typeof error === "object" && "payload" in error) {
      const payload = (error as { payload?: { kind?: unknown; detail?: unknown; signature?: unknown } }).payload;
      if (payload !== null && payload !== undefined && typeof payload === "object") {
        switch (payload.kind) {
          case "UnsupportedOpenTypeFeatures":
            throw new Error("UnsupportedPreparedOpenTypeFeatures: " + String(payload.signature ?? ""));
          case "InvalidPreparedOverlayGeometry":
            throw new Error("InvalidPreparedOverlayGeometry");
          case "SnapshotRenderFlowMismatch":
            throw new Error("SnapshotRenderFlowMismatch:" + String(payload.detail ?? ""));
          case "ConflictingPreparedRenderTextSpan":
            throw new Error("ConflictingPreparedRenderTextSpan");
        }
      }
    }
    throw error instanceof Error ? new Error(error.message) : error;
  }
}

/** Returns both the canonical HTML and the nested wire artifact. */
export function renderPreparedParagraphArtifact(
  planOrJson: string | PreparedLayoutPlan,
  typographyOrLocale: string | Record<string, unknown> = DEFAULT_LOCALE,
  options: PreparedParagraphRenderOptions = {},
): PreparedParagraphArtifactResult {
  const lowered = lowerPreparedParagraph(planOrJson, typographyOrLocale, options);
  return Object.freeze({
    html: lowered.html,
    artifact: lowered.artifact.map(artifactToWire),
    liveSemanticCount: lowered.liveSemanticCount,
    inlineObjectCount: lowered.inlineObjectCount,
    markerCount: lowered.markerCount,
  });
}

export function renderPreparedParagraph(planOrJson: string | PreparedLayoutPlan, typographyOrLocale: string | Record<string, unknown> = DEFAULT_LOCALE) {
  return lowerPreparedParagraph(planOrJson, typographyOrLocale, {}).html;
}

/**
 * LiveSourceSemanticReplay: replace inert placeholder spans with shallow clones
 * of the current source elements. Host attributes and CSS behavior never pass
 * through snapshot HTML, while Worker-owned geometry stays intact.
 */
function restoreLiveSemanticElements(
  host: Element,
  sourceElements: Element[],
  expectedCount: number,
  semantics: readonly SnapshotSemanticOption[] = [],
  cjkStrongSemantics: CjkStrongSemanticEntry[] = [],
) {
  if (expectedCount === 0) return;
  const placeholders = Array.from(host.querySelectorAll(`[${LIVE_SEMANTIC_INDEX_ATTRIBUTE}]`));
  if (placeholders.length !== expectedCount) {
    throw new Error(
      `LiveSemanticMarkerCountMismatch:expected=${expectedCount};actual=${placeholders.length}`,
    );
  }
  const seen = new Set();
  const cjkStrongList = Array.from(cjkStrongSemantics ?? []);
  const cjkBySourceIndex = new Map();
  if (cjkStrongList.length > 0) {
    for (const semantic of semantics) {
      const match = cjkStrongList.find(
        (entry) => Number(entry?.start) === semantic.start && Number(entry?.end) === semantic.end,
      );
      if (match != null) {
        const sourceIndex = Number.isSafeInteger(Number(semantic.sourceIndex))
          ? Number(semantic.sourceIndex)
          : semantics.indexOf(semantic);
        cjkBySourceIndex.set(sourceIndex, match);
      }
    }
  }
  for (const placeholder of placeholders) {
    const sourceIndex = Number(placeholder.getAttribute(LIVE_SEMANTIC_INDEX_ATTRIBUTE));
    const source = sourceElements[sourceIndex];
    if (!Number.isSafeInteger(sourceIndex) || seen.has(sourceIndex) ||
        !source || typeof source.cloneNode !== "function") {
      throw new Error(`LiveSemanticSourceUnavailable:${sourceIndex}`);
    }
    seen.add(sourceIndex);
    const clone = source.cloneNode(false) as HTMLElement;
    clone.setAttribute("data-tq-source-semantic", "true");
    const spacingEnd = placeholder.getAttribute("data-tq-spacing-end");
    if (spacingEnd !== null) clone.setAttribute("data-tq-spacing-end", spacingEnd);
    const cjkStrong = cjkBySourceIndex.get(sourceIndex);
    if (cjkStrong != null) {
      clone.setAttribute("data-tq-cjk-emphasis", "true");
      clone.style.setProperty("font-weight", String(cjkStrong.weight), "important");
    }
    while (placeholder.firstChild) clone.appendChild(placeholder.firstChild);
    placeholder.replaceWith(clone);
  }
}

/**
 * InlineObjectCloneSwap (ADR 0053 B7.3): replace pending placeholders with
 * deep clones of the caller's live inline elements, mirroring the renderer's
 * appendInlineObject: data-tq-inline-object="true", data-tq-object-range, and
 * margin-right = marginRight + trailingGap applied as important only in the
 * trailing-margin branch. Elements cannot ride the Worker plan, so the caller
 * supplies them per range, exactly as it supplies liveSemanticElements.
 */
function swapInlineObjectClones(host: Element, inlineObjects: InlineObjectOptionEntry[]) {
  const placeholders = Array.from(host.querySelectorAll('[data-tq-inline-object="pending"]'));
  if (placeholders.length === 0) return 0;
  const byRange = new Map();
  for (const entry of inlineObjects) {
    const key = `${Number(entry.start)}-${Number(entry.end)}`;
    if (byRange.has(key)) throw new Error(`ConflictingInlineObjectRange:${key}`);
    byRange.set(key, entry);
  }
  for (const placeholder of placeholders) {
    const key = placeholder.getAttribute("data-tq-object-range");
    const entry = byRange.get(key);
    if (!entry || !entry.element || typeof entry.element.cloneNode !== "function") {
      throw new Error(`InlineObjectSourceUnavailable:${key}`);
    }
    const clone = entry.element.cloneNode(true);
    clone.setAttribute("data-tq-inline-object", "true");
    clone.setAttribute("data-tq-object-range", key);
    const trailingMargin = placeholder.getAttribute("data-tq-object-trailing-margin");
    if (trailingMargin != null) {
      const margin = Number(entry.marginRight ?? 0) + Number(trailingMargin);
      clone.style.setProperty("margin-right", `${margin}px`, "important");
    }
    placeholder.replaceWith(clone);
  }
  return placeholders.length;
}

function appendPlainPreparedNodes(
  document: Document,
  parent: Element | DocumentFragment,
  artifacts: GeneratedMarkupArtifact[],
): boolean {
  for (const artifact of artifacts) {
    // Match the parser's text-node merging. Leave input preprocessing to the
    // parser when the text contains carriage returns or null characters.
    if (artifact.tag === "Text") {
      if (/[\r\0]/u.test(artifact.text)) return false;
      const previous = parent.lastChild;
      if (previous?.nodeType === 3) (previous as Text).appendData(artifact.text);
      else if (artifact.text !== "") parent.appendChild(document.createTextNode(artifact.text));
      continue;
    }

    // Plain layout contributes span and break elements in the HTML namespace.
    const { tag_: tag, entries, children } = artifact;
    if (tag !== "span" && tag !== "br" && tag !== "wbr") return false;
    if (tag !== "span" && children.length > 0) return false;
    const node = document.createElement(tag);
    for (const { name, value } of entries) {
      if (/[\r\0]/u.test(value)) return false;
      node.setAttribute(name, value);
    }
    if (!appendPlainPreparedNodes(document, node, children)) return false;
    parent.appendChild(node);
  }
  return true;
}

function applyPlainPreparedNodes(host: Element, artifacts: GeneratedMarkupArtifact[]): boolean {
  // Use a fragment so an unexpected node can fall back without touching the host.
  const document = host.ownerDocument;
  if (document?.contentType !== "text/html" || host.namespaceURI !== "http://www.w3.org/1999/xhtml" ||
      (host.localName !== "p" && host.localName !== "li") ||
      host.getAttribute("data-tq-canonical-plain") !== "true" ||
      typeof host.replaceChildren !== "function") return false;
  const fragment = document.createDocumentFragment();
  if (!appendPlainPreparedNodes(document, fragment, artifacts)) return false;
  host.replaceChildren(fragment);
  return true;
}

/**
 * Replays prepared markup in a browser host. The HTML parser handles markup
 * outside the plain-paragraph subset, as it does for SSR snapshot templates.
 */
export function applyPreparedParagraphInto(
  host: PreparedParagraphHost,
  planOrJson: string | PreparedLayoutPlan,
  typographyOrLocale: string | Record<string, unknown> = DEFAULT_LOCALE,
  options: PreparedParagraphRenderOptions = {},
  context: EnhancedElementContext,
) {
  if (host == null || !("innerHTML" in Object(host)) || typeof host.querySelectorAll !== "function") {
    throw new Error("InvalidPreparedParagraphHost");
  }
  const root = host.closest?.(ROOT_SELECTOR) ?? host;
  const state = preparedStyleState(root, context);
  const emphasisDotColor = options.emphasisDotColor ?? (
    options.semantics && options.liveSemanticElements && typeof globalThis.getComputedStyle === "function"
      ? (offset) => {
          if (!Number.isFinite(offset)) return null;
          let maxOrder = -Infinity;
          let selected = null;
          for (const semantic of options.semantics!) {
            const start = Number(semantic.start);
            const end = Number(semantic.end);
            if (offset >= start && offset < end) {
              const order = Number(semantic.order ?? 0);
              if (order > maxOrder) {
                maxOrder = order;
                selected = semantic;
              }
            }
          }
          if (selected?.sourceIndex == null) return null;
          const element = options.liveSemanticElements![selected.sourceIndex];
          if (!element) return null;
          try {
            const color = globalThis.getComputedStyle(element)?.color;
            return typeof color === "string" && color.trim().length > 0 ? color.trim() : null;
          } catch {
            return null;
          }
        }
      : null
  );
  let lowered;
  try {
    lowered = lowerPreparedParagraph(planOrJson, typographyOrLocale, {
      ...options,
      emphasisDotColor,
      styleClassFor: state
        ? (declaration: string) => registerRuntimePreparedValueStyle(state, declaration)
        : null,
    });
  } catch (error) {
    if (state?.owners.size === 0) removePreparedStyleState(state, context);
    throw error;
  }
  // Install the rules before exposing the parsed markup in the paragraph.
  if (state) {
    state.owners.add(host);
    syncPreparedValueStyles(state);
  }
  if (lowered.liveSemanticCount > 0 || lowered.inlineObjectCount > 0 ||
      options.semantics?.length || !applyPlainPreparedNodes(host, lowered.artifact)) {
    host.innerHTML = lowered.html;
  }
  if (lowered.liveSemanticCount > 0) {
    restoreLiveSemanticElements(
      host,
      Array.from(options.liveSemanticElements ?? []),
      lowered.liveSemanticCount,
      options.semantics,
      Array.from(options.cjkStrongSemantics ?? []),
    );
  }
  // A plan without inline objects cannot produce pending inline-object nodes.
  const swappedInlineObjects = lowered.inlineObjectCount > 0
    ? swapInlineObjectClones(host, Array.from(options.inlineObjects ?? []))
    : 0;
  const markers = host.querySelectorAll(LINE_MARKER_SELECTOR);
  if (markers.length !== lowered.markerCount) {
    throw new Error(
      `PreparedDomMarkerCountMismatch:expected=${lowered.markerCount};actual=${markers.length}`,
    );
  }
  return {
    html: lowered.html,
    markers,
    replacedPlaceholders: lowered.liveSemanticCount > 0 || swappedInlineObjects > 0,
  };
}

/** Returns the committed markup and markers to callers that need them. */
export function renderPreparedParagraphInto(
  host: PreparedParagraphHost,
  planOrJson: string | PreparedLayoutPlan,
  typographyOrLocale: string | Record<string, unknown> = DEFAULT_LOCALE,
  options: PreparedParagraphRenderOptions = {},
  context: EnhancedElementContext,
): PreparedParagraphIntoResult {
  const { html, markers, replacedPlaceholders } = applyPreparedParagraphInto(
    host, planOrJson, typographyOrLocale, options, context,
  );
  return Object.freeze({
    html: replacedPlaceholders ? host.innerHTML : html,
    markers: Array.from(markers),
  });
}


export const version = 1;
export const semanticReplayRevision = 1;
