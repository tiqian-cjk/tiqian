import { PreparedDom as GeneratedPreparedDom } from "@tiqian/shared/org/tiqian/shared/prepared_dom/PreparedDom";
import type { EnhancedElementContext } from "../../engine/context/enhance-context.js";

const VALUE_STYLE_SCOPE_ATTRIBUTE = GeneratedPreparedDom.VALUE_STYLE_SCOPE_ATTRIBUTE;
const VALUE_STYLE_ELEMENT_ATTRIBUTE = GeneratedPreparedDom.VALUE_STYLE_ELEMENT_ATTRIBUTE;
const SNAPSHOT_STYLE_OWNER = GeneratedPreparedDom.SNAPSHOT_STYLE_OWNER;

type StyleOwner = Element | typeof SNAPSHOT_STYLE_OWNER;

interface SyncedPreparedValueStyles {
  sheet: CSSStyleSheet | null;
  declarationCount: number;
  snapshotValuesActive: boolean;
  runtimeValuesActive: boolean;
}

/** Prepared style scope state held per root element. */
export interface PreparedStyleState {
  root: Element;
  scope: string;
  styleElement: HTMLStyleElement;
  originalScope: string | null;
  declarations: string[];
  indexes: Map<string, number>;
  runtimeClasses: string[];
  owners: Set<StyleOwner>;
  syncedStyles: SyncedPreparedValueStyles | null;
}

// RuntimeValueStyleContentAddressing: runtime lowering must mint the same
// class name for the same declaration in every session, so a fresh one-shot
// enhance over a root reproduces the coordinated DOM byte for byte even
// though the coordinated registry still holds declarations from earlier
// widths. The snapshot namespace (tqv-) stays index based because frozen
// snapshot tables persist those indexes across builds. Two independent
// FNV-1a hashes make the name a pure function of the declaration string with
// collision odds far below any realistic declaration count, so no probe or
// registry state participates in naming.
function runtimeValueStyleKey(declaration: string) {
  let a = 0x811c9dc5;
  let b = 0x01000193;
  for (let i = 0; i < declaration.length; i++) {
    const code = declaration.charCodeAt(i);
    a ^= code;
    a = Math.imul(a, 0x01000193);
    b ^= code + i;
    b = Math.imul(b, 0x811c9dc5);
  }
  a >>>= 0;
  b >>>= 0;
  return `${a.toString(36)}${b.toString(36)}`;
}

function runtimeValueStyleClass(state: PreparedStyleState, index: number): string {
  return state.runtimeClasses[index] ??=
    GeneratedPreparedDom.runtimeValueStyleClass(runtimeValueStyleKey(state.declarations[index]));
}

function createPreparedStyleState(root: Element, context: EnhancedElementContext) {
  const documentObject = root?.ownerDocument ?? globalThis.document;
  const parent = documentObject?.head ?? documentObject?.documentElement ?? documentObject?.body;
  if (!documentObject?.createElement || !parent?.appendChild || !root?.setAttribute) return null;
  const styleElement = documentObject.createElement("style");
  const scope = context.scope;
  styleElement.setAttribute(VALUE_STYLE_ELEMENT_ATTRIBUTE, scope);
  const originalScope = root.getAttribute(VALUE_STYLE_SCOPE_ATTRIBUTE);
  root.setAttribute(VALUE_STYLE_SCOPE_ATTRIBUTE, scope);
  parent.appendChild(styleElement);
  // Track the declarations already installed in this root's stylesheet.
  const state: PreparedStyleState = {
    root,
    scope,
    styleElement,
    originalScope,
    declarations: [],
    indexes: new Map(),
    runtimeClasses: [],
    owners: new Set(),
    syncedStyles: null,
  };
  context.preparedStyle = state;
  return state;
}

export function preparedStyleState(root: Element, context: EnhancedElementContext) {
  if (context.preparedStyle) return context.preparedStyle;
  return createPreparedStyleState(root, context);
}

function registerPreparedValueStyle(state: PreparedStyleState, declaration: string) {
  const existing = state.indexes.get(declaration);
  if (existing != null) return existing;
  const index = state.declarations.length;
  state.declarations.push(declaration);
  state.indexes.set(declaration, index);
  return index;
}

export function registerRuntimePreparedValueStyle(state: PreparedStyleState, declaration: string): string {
  return runtimeValueStyleClass(state, registerPreparedValueStyle(state, declaration));
}

export function syncPreparedValueStyles(state: PreparedStyleState) {
  // The declaration indexes are append-only. The active namespaces determine
  // the selectors and order of the generated rules.
  const sheet = state.styleElement.sheet ?? null;
  const snapshotValuesActive = state.owners.has(SNAPSHOT_STYLE_OWNER);
  const runtimeValuesActive = state.owners.size > Number(snapshotValuesActive);
  const previous = state.syncedStyles;
  const sameRules = previous?.sheet === sheet &&
    previous.snapshotValuesActive === snapshotValuesActive &&
    previous.runtimeValuesActive === runtimeValuesActive;
  const declarationCount = state.declarations.length;

  // Preserve the installed prefix even after a partial insertion failure.
  // A namespace or stylesheet change starts again from the first declaration.
  const rulesPerDeclaration = Number(snapshotValuesActive) + Number(runtimeValuesActive);
  const previousRuleCount = sameRules ? previous.declarationCount * rulesPerDeclaration : 0;
  const existingRuleCount = sheet?.cssRules.length ?? 0;
  if (sameRules && previous.declarationCount === declarationCount &&
      (!sheet || existingRuleCount === previousRuleCount)) return;
  const preservePrefix = sheet != null && sameRules && existingRuleCount >= previousRuleCount;
  const firstDeclaration = preservePrefix ? previous.declarationCount : 0;
  const firstRule = preservePrefix ? previousRuleCount : 0;

  // Snapshot indexes and runtime hashes occupy independent class namespaces.
  const rootScope = `[${VALUE_STYLE_SCOPE_ATTRIBUTE}="${state.scope}"]`;
  const snapshotSelector = `${rootScope} [data-tq-rendered="true"]`;
  const runtimeSelector = `${rootScope}[${VALUE_STYLE_SCOPE_ATTRIBUTE}] [data-tq-rendered="true"]`;
  const rules: string[] = [];
  for (let index = firstDeclaration; index < declarationCount; index++) {
    const declaration = state.declarations[index];
    if (snapshotValuesActive) rules.push(`${snapshotSelector} .${GeneratedPreparedDom.snapshotValueStyleClass(index)}{${declaration}}`);
    if (runtimeValuesActive) rules.push(`${runtimeSelector} .${runtimeValueStyleClass(state, index)}{${declaration}}`);
  }

  // Detached/non-browser style elements retain the text-based fallback.
  if (sheet) {
    for (let index = existingRuleCount; index > firstRule; index--) sheet.deleteRule(firstRule);
    for (let index = 0; index < rules.length; index++) sheet.insertRule(rules[index], firstRule + index);
  } else {
    state.styleElement.textContent = rules.join("");
  }
  state.syncedStyles = { sheet, declarationCount, snapshotValuesActive, runtimeValuesActive };
}

export function removePreparedStyleState(state: PreparedStyleState, context: EnhancedElementContext) {
  context.preparedStyle = null;
  state.styleElement.remove?.();
  if (state.styleElement.parentNode) state.styleElement.parentNode.removeChild(state.styleElement);
  if (state.originalScope == null) state.root.removeAttribute(VALUE_STYLE_SCOPE_ATTRIBUTE);
  else state.root.setAttribute(VALUE_STYLE_SCOPE_ATTRIBUTE, state.originalScope);
}

/** Installs the compact snapshot's dynamic declarations before DOM adoption. */
export function installPreparedValueStyles(root: Element, context: EnhancedElementContext, declarations: string[], renderFontFamilies: string[] = []) {
  if (!Array.isArray(declarations)) throw new Error("InvalidPreparedValueStyles");
  if (!Array.isArray(renderFontFamilies) || renderFontFamilies.some((family) =>
    typeof family !== "string" || !family.trim())) throw new Error("InvalidPreparedRenderFontFamilies");
  releasePreparedValueStyleRoot(root, context);
  if (declarations.length === 0) return false;
  const state = preparedStyleState(root, context);
  if (!state) throw new Error("PreparedValueStyleHostUnavailable");
  try {
    declarations.forEach((declaration, expectedIndex) => {
      if (typeof declaration !== "string" || !declaration) {
        throw new Error("InvalidPreparedValueStyleDeclaration");
      }
      const index = registerPreparedValueStyle(state, declaration);
      if (index !== expectedIndex) throw new Error("DuplicatePreparedValueStyleDeclaration");
    });
    state.owners.add(SNAPSHOT_STYLE_OWNER);
    syncPreparedValueStyles(state);
    return true;
  } catch (error) {
    removePreparedStyleState(state, context);
    throw error;
  }
}

export function releasePreparedParagraphStyles(host: Element, context: EnhancedElementContext) {
  const state = context.preparedStyle;
  if (!state) return false;
  state.owners.delete(host);
  if (state.owners.size === 0) removePreparedStyleState(state, context);
  return true;
}

export function releasePreparedValueStyleRoot(root: Element, context: EnhancedElementContext) {
  const state = context.preparedStyle;
  if (!state) return false;
  removePreparedStyleState(state, context);
  return true;
}

export function releasePreparedStyleState(state: PreparedStyleState, context: EnhancedElementContext): void {
  removePreparedStyleState(state, context);
}
