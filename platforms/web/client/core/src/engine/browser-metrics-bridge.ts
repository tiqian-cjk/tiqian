// Browser metrics bridge adapter (TsHost runtime port, Slice 4a part 4).
// Adapts the canvas font metrics resolver and canvas text shaper to the
// engine's typed host callbacks. No JSON crosses this seam.
//
// ES module: exports createBrowserMetricsBridge as a named binding. The
// shaper and resolver factories come from the named exports of
// canvas-shaping.js and canvas-metrics.js.
//
// Embedding constraint: the generator wraps this file in a Kotlin raw string,
// so the source must contain no dollar sign and no triple double-quote

import type { WebFontFamiliesInstance } from "./canvas-fonts.js";
import type { CanvasShapingEnv, CjkDashCapability } from "./canvas-shaping.js";
import { createMetricsResolver } from "./canvas-metrics.js";
import { createTextShaper } from "./canvas-shaping.js";
import { toEngineFontMetrics, toEngineShapingResult } from "./host-result.js";
import type { EngineCallbacks } from "./prepared-paragraph.js";
import { globalServices } from "../services/global-services.js";
import type { ShapingInput } from "@tiqian/engine/org/tiqian/shaping/TextShaper";
import { recordedShape } from "../measurement/browser-font-replay.js";

export interface BrowserMetricsBridgeOptions {
  snapshotSessionId?: string | null;
  fonts: WebFontFamiliesInstance;
  cjkDashCapability?: CjkDashCapability | null;
  env: CanvasShapingEnv;
}

/**
 * Create a browser metrics bridge instance that implements the engine's host
 * callbacks: the canvas shaper answers the shaping callback and the canvas
 * resolver answers the font-metrics callback.
 */
export function createBrowserMetricsBridge(options: BrowserMetricsBridgeOptions): EngineCallbacks {
  const fonts = options.fonts;
  const cjkDashCapability = options.cjkDashCapability != null ? options.cjkDashCapability : null;
  const env = options.env;

  const shaper = createTextShaper(fonts, cjkDashCapability, env);
  const measurement = globalServices().coordination.measurement;
  // Clearing the shared measurements replaces the per-font probe records.
  const fontMeasurementGeneration = () => measurement.canvasAdvanceParityByFont;
  let resolver = createMetricsResolver(fonts, env.createCanvasContext);
  let resolverGeneration = fontMeasurementGeneration();

  return {
    fontMeasurementGeneration,
    shape(input: ShapingInput) {
      const fontDecision = input.fontDecision;
      // Dash evidence is keyed by the shaping input, independent of line width.
      if (options.snapshotSessionId && fontDecision.role.kind === "CjkPunctuation" &&
          (input.displayText === "\u2e3a" || input.displayText === "\u2014\u2014")) {
        const replay = recordedShape(options.snapshotSessionId, input);
        if (replay) return replay;
      }

      const result = shaper.shape({
        text: input.text,
        range: { start: input.range.start, end: input.range.end },
        style: {
          fontSize: input.style.fontSize,
          fontWeight: input.style.fontWeight,
          italic: input.style.italic,
          fontFamilies: [...input.style.fontFamilies],
          locale: input.style.locale,
        },
        fontDecision: {
          role: fontDecision.role.kind,
          candidate: { key: fontDecision.candidate.key },
        },
        displayText: input.displayText,
      });
      return toEngineShapingResult(result);
    },
    resolve(request) {
      // The CSS font string can resolve to a different face after a font load.
      const generation = fontMeasurementGeneration();
      if (resolverGeneration !== generation) {
        resolver = createMetricsResolver(fonts, env.createCanvasContext);
        resolverGeneration = generation;
      }
      return toEngineFontMetrics(resolver.resolve({
        role: request.role.kind,
        fontSize: request.fontSize,
        fontWeight: request.fontWeight,
        italic: request.italic,
        locale: request.locale,
        fontKey: request.fontKey,
        fontFamilies: [...request.fontFamilies],
        faceSelectionText: request.faceSelectionText,
      }));
    },
  };
}
