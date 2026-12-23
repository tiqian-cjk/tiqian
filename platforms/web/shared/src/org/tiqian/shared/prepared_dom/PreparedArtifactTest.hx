package org.tiqian.shared.prepared_dom;

import std.Test;
import std.Result;

/**
 * Pins the artifact lowering to the committed prepared-dom corpus bytes: every
 * expected html / artifact / count is read from
 * platforms/web/client/web-component/tests/prepared-dom-corpus.fixture.json,
 * the fixture the Rust port and the browser module are verified against.
 */
class PreparedArtifactTest {

    @:test
    public static function plainMergeMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planPlainMerge();
        final options = PreparedArtifactTestSupport.optionsPlainMerge();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"24\" data-tq-line-bottom=\"32\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"48\" data-tq-line-index=\"0\" data-tq-line-range=\"0-3\" data-tq-line-top=\"0\" data-tq-line-width=\"48\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span>排版引<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "plain-merge html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"24\"],[\"data-tq-line-bottom\",\"32\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"48\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-3\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"48\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"#\",\"排版引\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "plain-merge artifact");
        Test.equals(0, result.liveSemanticCount, "plain-merge live count");
        Test.equals(1, result.markerCount, "plain-merge marker count");
        return Ok(true);
    }

    @:test
    public static function smallGapsAreKeptWhenLineWidthNeedsThem():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planPlainMerge();
        final line = plan.lines[0];
        final gap = 0.00006103515625;
        final cellCount = 200;

        // Build a line where each gap is below 1e-4 but their sum exceeds 0.01 px.
        line.cells = [];
        for (index in 0...cellCount) {
            line.cells.push({
                rangeStart: index, rangeEnd: index + 1, source: "字", display: "字",
                drawX: index * (2.0 + gap), naturalWidth: 2.0, leadingLayoutAdvance: 0, advance: null,
                shapingBoundary: false, openTypeFeatures: null, style: null, styleSignature: "null",
                punctuationSignature: "[null,null]", latin: false, dashStrategy: null, shapingLanguage: null,
                resolvedFace: null, glyphIds: null, shapingEvidence: null, punctuationInkFloor: null,
                punctuationBodyWidth: null, renderFontFamily: null, inlineObject: null
            });
        }

        // Check that the retry preserves the flow width and renders the spacing.
        line.rangeEnd = cellCount;
        line.visualWidth = 2.0 * cellCount + gap * (cellCount - 1);
        final options = PreparedArtifactTestSupport.optionsPlainMerge();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.ok(result.html.indexOf('data-tq-line-flow-width="400.01214599609375"') >= 0, "line flow width");
        Test.ok(result.html.indexOf("inline-size:0.00006px!important") >= 0, "retained spacing");

        // The same gap can still be omitted when the accumulated loss is small.
        line.cells.splice(3, cellCount - 3);
        line.rangeEnd = 3;
        line.visualWidth = 6.0 + 2.0 * gap;
        final shortResult = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.ok(shortResult.html.indexOf('data-tq-line-flow-width="6"') >= 0, "short line flow width");
        Test.ok(shortResult.html.indexOf("letter-spacing:") < 0, "omitted short line spacing");
        return Ok(true);
    }

    @:test
    public static function trailingLetterCarrierMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planTrailingLetterCarrier();
        final options = PreparedArtifactTestSupport.optionsTrailingLetterCarrier();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"24\" data-tq-line-bottom=\"32\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"16.4\" data-tq-line-index=\"0\" data-tq-line-range=\"0-2\" data-tq-line-top=\"0\" data-tq-line-width=\"16.4\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span><span data-tq-advance=\"16.4\" data-tq-geometry=\"true\" data-tq-x=\"0\">排版<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-spacing-carrier=\"true\" style=\"display:inline-block!important;inline-size:0.4px!important;height:0!important;line-height:0!important;word-spacing:0.4px!important;overflow:hidden!important;vertical-align:baseline!important;white-space:pre!important\"> </span></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "trailing-letter-carrier html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"24\"],[\"data-tq-line-bottom\",\"32\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"16.4\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-2\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"16.4\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"span\",[[\"data-tq-advance\",\"16.4\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-x\",\"0\"]],[[\"#\",\"排版\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-spacing-carrier\",\"true\"],[\"style\",\"display:inline-block!important;inline-size:0.4px!important;height:0!important;line-height:0!important;word-spacing:0.4px!important;overflow:hidden!important;vertical-align:baseline!important;white-space:pre!important\"]],[[\"#\",\" \"]]]]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "trailing-letter-carrier artifact");
        Test.equals(0, result.liveSemanticCount, "trailing-letter-carrier live count");
        Test.equals(1, result.markerCount, "trailing-letter-carrier marker count");
        return Ok(true);
    }

    @:test
    public static function semanticsNestedMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planSemanticsNested();
        final options = PreparedArtifactTestSupport.optionsSemanticsNested();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"24\" data-tq-line-bottom=\"32\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"80\" data-tq-line-index=\"0\" data-tq-line-range=\"0-5\" data-tq-line-top=\"0\" data-tq-line-width=\"80\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span><strong data-tq-source-semantic=\"true\">强<em data-tq-source-semantic=\"true\">大的</em>排版</strong><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "semantics-nested html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"24\"],[\"data-tq-line-bottom\",\"32\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"80\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-5\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"80\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"strong\",[[\"data-tq-source-semantic\",\"true\"]],[[\"#\",\"强\"],[\"em\",[[\"data-tq-source-semantic\",\"true\"]],[[\"#\",\"大的\"]]],[\"#\",\"排版\"]]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "semantics-nested artifact");
        Test.equals(0, result.liveSemanticCount, "semantics-nested live count");
        Test.equals(1, result.markerCount, "semantics-nested marker count");
        return Ok(true);
    }

    @:test
    public static function semanticAnchorAttributesMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planSemanticAnchorAttributes();
        final options = PreparedArtifactTestSupport.optionsSemanticAnchorAttributes();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"24\" data-tq-line-bottom=\"32\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"48\" data-tq-line-index=\"0\" data-tq-line-range=\"0-3\" data-tq-line-top=\"0\" data-tq-line-width=\"48\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span>入<a class=\"x\" data-tq-source-semantic=\"true\" href=\"/entry\" title=\"入口\">口</a>在<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "semantic-anchor-attributes html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"24\"],[\"data-tq-line-bottom\",\"32\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"48\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-3\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"48\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"#\",\"入\"],[\"a\",[[\"class\",\"x\"],[\"data-tq-source-semantic\",\"true\"],[\"href\",\"/entry\"],[\"title\",\"入口\"]],[[\"#\",\"口\"]]],[\"#\",\"在\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "semantic-anchor-attributes artifact");
        Test.equals(0, result.liveSemanticCount, "semantic-anchor-attributes live count");
        Test.equals(1, result.markerCount, "semantic-anchor-attributes marker count");
        return Ok(true);
    }

    @:test
    public static function renderTextSpanProjectionMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planRenderTextSpanProjection();
        final options = PreparedArtifactTestSupport.optionsRenderTextSpanProjection();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"24\" data-tq-line-bottom=\"32\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"48\" data-tq-line-index=\"0\" data-tq-line-range=\"0-5\" data-tq-line-top=\"0\" data-tq-line-width=\"48\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span><span data-tq-advance=\"32\" data-tq-geometry=\"true\" data-tq-render-font-projection=\"true\" data-tq-x=\"0\" style=\"font-family:&quot;Fira Code&quot;,&quot;Mono&quot;!important\">code</span>排<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "render-text-span-projection html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"24\"],[\"data-tq-line-bottom\",\"32\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"48\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-5\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"48\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"span\",[[\"data-tq-advance\",\"32\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-render-font-projection\",\"true\"],[\"data-tq-x\",\"0\"],[\"style\",\"font-family:\\\"Fira Code\\\",\\\"Mono\\\"!important\"]],[[\"#\",\"code\"]]],[\"#\",\"排\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "render-text-span-projection artifact");
        Test.equals(0, result.liveSemanticCount, "render-text-span-projection live count");
        Test.equals(1, result.markerCount, "render-text-span-projection marker count");
        return Ok(true);
    }

    @:test
    public static function inlineBoxEdgesMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planInlineBoxEdges();
        final options = PreparedArtifactTestSupport.optionsInlineBoxEdges();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"24\" data-tq-line-bottom=\"32\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"25\" data-tq-line-index=\"0\" data-tq-line-range=\"0-4\" data-tq-line-shift=\"true\" data-tq-line-top=\"0\" data-tq-line-width=\"25\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important;--tq-line-flow-start:-3px!important\"></span><span data-tq-advance=\"13\" data-tq-geometry=\"true\" data-tq-x=\"0\">甲<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-spacing-carrier=\"true\" style=\"display:inline-block!important;inline-size:3px!important;height:0!important;line-height:0!important;word-spacing:3px!important;overflow:hidden!important;vertical-align:baseline!important;white-space:pre!important\"> </span></span>乙<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "inline-box-edges html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"24\"],[\"data-tq-line-bottom\",\"32\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"25\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-4\"],[\"data-tq-line-shift\",\"true\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"25\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important;--tq-line-flow-start:-3px!important\"]],[]],[\"span\",[[\"data-tq-advance\",\"13\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-x\",\"0\"]],[[\"#\",\"甲\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-spacing-carrier\",\"true\"],[\"style\",\"display:inline-block!important;inline-size:3px!important;height:0!important;line-height:0!important;word-spacing:3px!important;overflow:hidden!important;vertical-align:baseline!important;white-space:pre!important\"]],[[\"#\",\" \"]]]]],[\"#\",\"乙\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "inline-box-edges artifact");
        Test.equals(0, result.liveSemanticCount, "inline-box-edges live count");
        Test.equals(1, result.markerCount, "inline-box-edges marker count");
        return Ok(true);
    }

    @:test
    public static function hyphenLocaleGapMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planHyphenLocaleGap();
        final options = PreparedArtifactTestSupport.optionsHyphenLocaleGap();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hant", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"24\" data-tq-line-bottom=\"32\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"44\" data-tq-line-index=\"0\" data-tq-line-range=\"0-2\" data-tq-line-top=\"0\" data-tq-line-width=\"44\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span>示例<span aria-hidden=\"true\" data-tq-advance=\"8\" data-tq-copy-ignore=\"true\" data-tq-engine-hyphen=\"true\" data-tq-geometry=\"true\" data-tq-x=\"36\" lang=\"zh-Hant\" style=\"margin-left:4px!important\">-</span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "hyphen-locale-gap html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"24\"],[\"data-tq-line-bottom\",\"32\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"44\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-2\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"44\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"#\",\"示例\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-advance\",\"8\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-engine-hyphen\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-x\",\"36\"],[\"lang\",\"zh-Hant\"],[\"style\",\"margin-left:4px!important\"]],[[\"#\",\"-\"]]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "hyphen-locale-gap artifact");
        Test.equals(0, result.liveSemanticCount, "hyphen-locale-gap live count");
        Test.equals(1, result.markerCount, "hyphen-locale-gap marker count");
        return Ok(true);
    }

    @:test
    public static function mandatoryBreakMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planMandatoryBreak();
        final options = PreparedArtifactTestSupport.optionsMandatoryBreak();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"24\" data-tq-line-bottom=\"32\" data-tq-line-empty=\"false\" data-tq-line-end=\"MandatoryBreak\" data-tq-line-flow-width=\"32\" data-tq-line-index=\"0\" data-tq-line-range=\"0-2\" data-tq-line-top=\"0\" data-tq-line-width=\"32\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span>甲乙<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span data-tq-geometry=\"true\" data-tq-hard-break=\"true\" data-tq-src=\"\n\"></span><br data-tq-engine-break=\"MandatoryBreak\"><span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"56\" data-tq-line-bottom=\"64\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"16\" data-tq-line-index=\"1\" data-tq-line-range=\"2-3\" data-tq-line-top=\"32\" data-tq-line-width=\"16\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span>丙<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"1\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "mandatory-break html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"24\"],[\"data-tq-line-bottom\",\"32\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"MandatoryBreak\"],[\"data-tq-line-flow-width\",\"32\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-2\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"32\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"#\",\"甲乙\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"data-tq-geometry\",\"true\"],[\"data-tq-hard-break\",\"true\"],[\"data-tq-src\",\"\\n\"]],[]],[\"br\",[[\"data-tq-engine-break\",\"MandatoryBreak\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"56\"],[\"data-tq-line-bottom\",\"64\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"16\"],[\"data-tq-line-index\",\"1\"],[\"data-tq-line-range\",\"2-3\"],[\"data-tq-line-top\",\"32\"],[\"data-tq-line-width\",\"16\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"#\",\"丙\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"1\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "mandatory-break artifact");
        Test.equals(0, result.liveSemanticCount, "mandatory-break live count");
        Test.equals(2, result.markerCount, "mandatory-break marker count");
        return Ok(true);
    }

    @:test
    public static function crossingBoundaryMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planCrossingBoundary();
        final options = PreparedArtifactTestSupport.optionsCrossingBoundary();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"24\" data-tq-line-bottom=\"32\" data-tq-line-empty=\"false\" data-tq-line-end=\"AutoWrap\" data-tq-line-flow-width=\"32\" data-tq-line-index=\"0\" data-tq-line-range=\"0-2\" data-tq-line-top=\"0\" data-tq-line-width=\"32\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span><em data-tq-source-semantic=\"true\">甲乙<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><br aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-engine-break=\"AutoWrap\"><span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"56\" data-tq-line-bottom=\"64\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"32\" data-tq-line-index=\"1\" data-tq-line-range=\"2-4\" data-tq-line-top=\"32\" data-tq-line-width=\"32\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span>丙丁</em><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"1\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "crossing-boundary html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"24\"],[\"data-tq-line-bottom\",\"32\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"AutoWrap\"],[\"data-tq-line-flow-width\",\"32\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-2\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"32\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"em\",[[\"data-tq-source-semantic\",\"true\"]],[[\"#\",\"甲乙\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"br\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-engine-break\",\"AutoWrap\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"56\"],[\"data-tq-line-bottom\",\"64\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"32\"],[\"data-tq-line-index\",\"1\"],[\"data-tq-line-range\",\"2-4\"],[\"data-tq-line-top\",\"32\"],[\"data-tq-line-width\",\"32\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"#\",\"丙丁\"]]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"1\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "crossing-boundary artifact");
        Test.equals(0, result.liveSemanticCount, "crossing-boundary live count");
        Test.equals(2, result.markerCount, "crossing-boundary marker count");
        return Ok(true);
    }

    @:test
    public static function inlineObjectPlaceholderKeepsFlowMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planInlineObjectPlaceholderKeepsFlow();
        final options = PreparedArtifactTestSupport.optionsInlineObjectPlaceholderKeepsFlow();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"20\" data-tq-line-bottom=\"27\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"36\" data-tq-line-index=\"0\" data-tq-line-range=\"0-2\" data-tq-line-top=\"0\" data-tq-line-width=\"36\" data-tq-paragraph-height=\"27\" style=\"--tq-line-height:27px!important;--tq-line-baseline-offset:-7px!important\"></span><span data-tq-advance=\"18\" data-tq-geometry=\"true\" data-tq-inline-object=\"pending\" data-tq-object-range=\"0-1\" data-tq-x=\"0\" style=\"display:inline-block!important;box-sizing:border-box!important;inline-size:18px!important\"></span>字<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "inline-object-placeholder-keeps-flow html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"20\"],[\"data-tq-line-bottom\",\"27\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"36\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-2\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"36\"],[\"data-tq-paragraph-height\",\"27\"],[\"style\",\"--tq-line-height:27px!important;--tq-line-baseline-offset:-7px!important\"]],[]],[\"span\",[[\"data-tq-advance\",\"18\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-inline-object\",\"pending\"],[\"data-tq-object-range\",\"0-1\"],[\"data-tq-x\",\"0\"],[\"style\",\"display:inline-block!important;box-sizing:border-box!important;inline-size:18px!important\"]],[]],[\"#\",\"字\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "inline-object-placeholder-keeps-flow artifact");
        Test.equals(0, result.liveSemanticCount, "inline-object-placeholder-keeps-flow live count");
        Test.equals(1, result.markerCount, "inline-object-placeholder-keeps-flow marker count");
        return Ok(true);
    }

    @:test
    public static function planInlineEdgesPrecedenceMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planPlanInlineEdgesPrecedence();
        final options = PreparedArtifactTestSupport.optionsPlanInlineEdgesPrecedence();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"20\" data-tq-line-bottom=\"27\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"40\" data-tq-line-index=\"0\" data-tq-line-range=\"0-2\" data-tq-line-top=\"0\" data-tq-line-width=\"40\" data-tq-paragraph-height=\"27\" style=\"--tq-line-height:27px!important;--tq-line-baseline-offset:-7px!important\"></span>前后<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "plan-inline-edges-precedence html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"20\"],[\"data-tq-line-bottom\",\"27\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"40\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-2\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"40\"],[\"data-tq-paragraph-height\",\"27\"],[\"style\",\"--tq-line-height:27px!important;--tq-line-baseline-offset:-7px!important\"]],[]],[\"#\",\"前后\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "plan-inline-edges-precedence artifact");
        Test.equals(0, result.liveSemanticCount, "plan-inline-edges-precedence live count");
        Test.equals(1, result.markerCount, "plan-inline-edges-precedence marker count");
        return Ok(true);
    }

    @:test
    public static function rubyAnnotationMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planRubyAnnotation();
        final options = PreparedArtifactTestSupport.optionsRubyAnnotation();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"20\" data-tq-line-bottom=\"27\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"18\" data-tq-line-index=\"0\" data-tq-line-range=\"0-1\" data-tq-line-top=\"0\" data-tq-line-width=\"18\" data-tq-paragraph-height=\"27\" style=\"--tq-line-height:27px!important;--tq-line-baseline-offset:-7px!important\"></span>京<span data-tq-geometry=\"true\" data-tq-src=\"（Běijīng）\" style=\"color:currentColor!important;font-family:&quot;Ruby Face&quot;!important;font-size:10px!important;font-weight:500!important;left:9px!important;line-height:1!important;position:absolute!important;top:-3px!important;transform:translateX(-50%)!important;white-space:pre!important\">Běijīng</span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "ruby-annotation html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"20\"],[\"data-tq-line-bottom\",\"27\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"18\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-1\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"18\"],[\"data-tq-paragraph-height\",\"27\"],[\"style\",\"--tq-line-height:27px!important;--tq-line-baseline-offset:-7px!important\"]],[]],[\"#\",\"京\"],[\"span\",[[\"data-tq-geometry\",\"true\"],[\"data-tq-src\",\"（Běijīng）\"],[\"style\",\"color:currentColor!important;font-family:\\\"Ruby Face\\\"!important;font-size:10px!important;font-weight:500!important;left:9px!important;line-height:1!important;position:absolute!important;top:-3px!important;transform:translateX(-50%)!important;white-space:pre!important\"]],[[\"#\",\"Běijīng\"]]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "ruby-annotation artifact");
        Test.equals(0, result.liveSemanticCount, "ruby-annotation live count");
        Test.equals(1, result.markerCount, "ruby-annotation marker count");
        return Ok(true);
    }

    @:test
    public static function bopomofoAnnotationMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planBopomofoAnnotation();
        final options = PreparedArtifactTestSupport.optionsBopomofoAnnotation();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"20\" data-tq-line-bottom=\"27\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"24\" data-tq-line-index=\"0\" data-tq-line-range=\"0-1\" data-tq-line-top=\"0\" data-tq-line-width=\"24\" data-tq-paragraph-height=\"27\" style=\"--tq-line-height:27px!important;--tq-line-baseline-offset:-7px!important\"></span>只<span data-tq-geometry=\"true\" data-tq-src=\"（ㄓˇ）\" lang=\"zh-Hant-TW\" style=\"box-sizing:border-box!important;display:inline-block!important;height:27px!important;line-height:27px!important;overflow:visible!important;position:relative!important;user-select:all!important;vertical-align:top!important;-webkit-user-select:all!important;white-space:pre!important;width:6px!important\"><span data-tq-geometry=\"true\" lang=\"zh-Hant-TW\" style=\"color:currentColor!important;font-family:&quot;Bopomofo Face&quot;!important;font-feature-settings:'vert' 1, 'vrt2' 1!important;font-size:8px!important;font-style:normal!important;font-weight:500!important;left:0.66667px!important;line-height:6px!important;overflow:visible!important;pointer-events:none!important;position:absolute!important;top:2px!important;white-space:pre!important;display:inline-block!important;text-orientation:upright!important;writing-mode:vertical-rl!important\">ㄓ</span><span data-tq-geometry=\"true\" lang=\"zh-Hant-TW\" style=\"color:currentColor!important;font-family:&quot;Bopomofo Face&quot;!important;font-feature-settings:'vert' 1, 'vrt2' 1!important;font-size:4.99492px!important;font-style:normal!important;font-weight:500!important;left:6.66667px!important;line-height:4px!important;overflow:visible!important;pointer-events:none!important;position:absolute!important;top:3.50254px!important;white-space:pre!important;display:inline-block!important;text-orientation:upright!important;writing-mode:vertical-rl!important\">ˇ</span></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "bopomofo-annotation html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"20\"],[\"data-tq-line-bottom\",\"27\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"24\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-1\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"24\"],[\"data-tq-paragraph-height\",\"27\"],[\"style\",\"--tq-line-height:27px!important;--tq-line-baseline-offset:-7px!important\"]],[]],[\"#\",\"只\"],[\"span\",[[\"data-tq-geometry\",\"true\"],[\"data-tq-src\",\"（ㄓˇ）\"],[\"lang\",\"zh-Hant-TW\"],[\"style\",\"box-sizing:border-box!important;display:inline-block!important;height:27px!important;line-height:27px!important;overflow:visible!important;position:relative!important;user-select:all!important;vertical-align:top!important;-webkit-user-select:all!important;white-space:pre!important;width:6px!important\"]],[[\"span\",[[\"data-tq-geometry\",\"true\"],[\"lang\",\"zh-Hant-TW\"],[\"style\",\"color:currentColor!important;font-family:\\\"Bopomofo Face\\\"!important;font-feature-settings:'vert' 1, 'vrt2' 1!important;font-size:8px!important;font-style:normal!important;font-weight:500!important;left:0.66667px!important;line-height:6px!important;overflow:visible!important;pointer-events:none!important;position:absolute!important;top:2px!important;white-space:pre!important;display:inline-block!important;text-orientation:upright!important;writing-mode:vertical-rl!important\"]],[[\"#\",\"ㄓ\"]]],[\"span\",[[\"data-tq-geometry\",\"true\"],[\"lang\",\"zh-Hant-TW\"],[\"style\",\"color:currentColor!important;font-family:\\\"Bopomofo Face\\\"!important;font-feature-settings:'vert' 1, 'vrt2' 1!important;font-size:4.99492px!important;font-style:normal!important;font-weight:500!important;left:6.66667px!important;line-height:4px!important;overflow:visible!important;pointer-events:none!important;position:absolute!important;top:3.50254px!important;white-space:pre!important;display:inline-block!important;text-orientation:upright!important;writing-mode:vertical-rl!important\"]],[[\"#\",\"ˇ\"]]]]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "bopomofo-annotation artifact");
        Test.equals(0, result.liveSemanticCount, "bopomofo-annotation live count");
        Test.equals(1, result.markerCount, "bopomofo-annotation marker count");
        return Ok(true);
    }

    @:test
    public static function interlinearAndDotOverlaysMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planInterlinearAndDotOverlays();
        final options = PreparedArtifactTestSupport.optionsInterlinearAndDotOverlays();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"20\" data-tq-line-bottom=\"27\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"18\" data-tq-line-index=\"0\" data-tq-line-range=\"0-1\" data-tq-line-top=\"0\" data-tq-line-width=\"18\" data-tq-paragraph-height=\"27\" style=\"--tq-line-height:27px!important;--tq-line-baseline-offset:-7px!important\"></span>中<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span><svg aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" style=\"--tq-overlay-width:120px;--tq-overlay-height:27px\"><line data-tq-decoration-line=\"true\" stroke=\"currentColor\" stroke-linecap=\"butt\" stroke-width=\"1.6\" style=\"--tq-decoration-color:currentColor;--tq-decoration-stroke-width:1.6px\" x1=\"0\" x2=\"60\" y1=\"20\" y2=\"20\"></line><path d=\"M 60 20 Q 62 17.6 64 20 Q 66 22.4 68 20 Q 70 17.6 72 20 Q 74 22.4 76 20 Q 78 17.6 80 20 Q 82 22.4 84 20 Q 86 17.6 88 20 Q 90 22.4 92 20 Q 94 17.6 96 20 Q 98 22.4 100 20 Q 102 17.6 104 20 Q 106 22.4 108 20 Q 110 17.6 112 20 Q 114 22.4 116 20 Q 118 17.6 120 20\" data-tq-decoration-wave=\"true\" fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"butt\" stroke-linejoin=\"round\" stroke-width=\"1.6\" style=\"--tq-decoration-color:currentColor;--tq-decoration-stroke-width:1.6px\"></path></svg><svg aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" style=\"--tq-overlay-width:120px;--tq-overlay-height:27px\"><circle cx=\"10\" cy=\"25\" data-tq-decoration-dot=\"true\" fill=\"currentColor\" r=\"2.5\" style=\"--tq-decoration-color:currentColor\"></circle></svg>", result.html, "interlinear-and-dot-overlays html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"20\"],[\"data-tq-line-bottom\",\"27\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"18\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-1\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"18\"],[\"data-tq-paragraph-height\",\"27\"],[\"style\",\"--tq-line-height:27px!important;--tq-line-baseline-offset:-7px!important\"]],[]],[\"#\",\"中\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]],[\"svg\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"style\",\"--tq-overlay-width:120px;--tq-overlay-height:27px\"]],[[\"line\",[[\"data-tq-decoration-line\",\"true\"],[\"stroke\",\"currentColor\"],[\"stroke-linecap\",\"butt\"],[\"stroke-width\",\"1.6\"],[\"style\",\"--tq-decoration-color:currentColor;--tq-decoration-stroke-width:1.6px\"],[\"x1\",\"0\"],[\"x2\",\"60\"],[\"y1\",\"20\"],[\"y2\",\"20\"]],[]],[\"path\",[[\"d\",\"M 60 20 Q 62 17.6 64 20 Q 66 22.4 68 20 Q 70 17.6 72 20 Q 74 22.4 76 20 Q 78 17.6 80 20 Q 82 22.4 84 20 Q 86 17.6 88 20 Q 90 22.4 92 20 Q 94 17.6 96 20 Q 98 22.4 100 20 Q 102 17.6 104 20 Q 106 22.4 108 20 Q 110 17.6 112 20 Q 114 22.4 116 20 Q 118 17.6 120 20\"],[\"data-tq-decoration-wave\",\"true\"],[\"fill\",\"none\"],[\"stroke\",\"currentColor\"],[\"stroke-linecap\",\"butt\"],[\"stroke-linejoin\",\"round\"],[\"stroke-width\",\"1.6\"],[\"style\",\"--tq-decoration-color:currentColor;--tq-decoration-stroke-width:1.6px\"]],[]]]],[\"svg\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"style\",\"--tq-overlay-width:120px;--tq-overlay-height:27px\"]],[[\"circle\",[[\"cx\",\"10\"],[\"cy\",\"25\"],[\"data-tq-decoration-dot\",\"true\"],[\"fill\",\"currentColor\"],[\"r\",\"2.5\"],[\"style\",\"--tq-decoration-color:currentColor\"]],[]]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "interlinear-and-dot-overlays artifact");
        Test.equals(0, result.liveSemanticCount, "interlinear-and-dot-overlays live count");
        Test.equals(1, result.markerCount, "interlinear-and-dot-overlays marker count");
        return Ok(true);
    }

    @:test
    public static function emphasisDotColorMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planEmphasisDotColor();
        final options = PreparedArtifactTestSupport.optionsEmphasisDotColor();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"20\" data-tq-line-bottom=\"27\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"18\" data-tq-line-index=\"0\" data-tq-line-range=\"0-1\" data-tq-line-top=\"0\" data-tq-line-width=\"18\" data-tq-paragraph-height=\"27\" style=\"--tq-line-height:27px!important;--tq-line-baseline-offset:-7px!important\"></span>中<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span><svg aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" style=\"--tq-overlay-width:120px;--tq-overlay-height:27px\"><circle cx=\"10\" cy=\"25\" data-tq-decoration-dot=\"true\" fill=\"rgb(17, 34, 51)\" r=\"2.5\" style=\"--tq-decoration-color:rgb(17, 34, 51)\"></circle><circle cx=\"50\" cy=\"25\" data-tq-decoration-dot=\"true\" fill=\"rgb(17, 34, 51)\" r=\"2.5\" style=\"--tq-decoration-color:rgb(17, 34, 51)\"></circle></svg>", result.html, "emphasis-dot-color html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"20\"],[\"data-tq-line-bottom\",\"27\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"18\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-1\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"18\"],[\"data-tq-paragraph-height\",\"27\"],[\"style\",\"--tq-line-height:27px!important;--tq-line-baseline-offset:-7px!important\"]],[]],[\"#\",\"中\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]],[\"svg\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"style\",\"--tq-overlay-width:120px;--tq-overlay-height:27px\"]],[[\"circle\",[[\"cx\",\"10\"],[\"cy\",\"25\"],[\"data-tq-decoration-dot\",\"true\"],[\"fill\",\"rgb(17, 34, 51)\"],[\"r\",\"2.5\"],[\"style\",\"--tq-decoration-color:rgb(17, 34, 51)\"]],[]],[\"circle\",[[\"cx\",\"50\"],[\"cy\",\"25\"],[\"data-tq-decoration-dot\",\"true\"],[\"fill\",\"rgb(17, 34, 51)\"],[\"r\",\"2.5\"],[\"style\",\"--tq-decoration-color:rgb(17, 34, 51)\"]],[]]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "emphasis-dot-color artifact");
        Test.equals(0, result.liveSemanticCount, "emphasis-dot-color live count");
        Test.equals(1, result.markerCount, "emphasis-dot-color marker count");
        return Ok(true);
    }

    @:test
    public static function cjkEmphasisAttributeMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planCjkEmphasisAttribute();
        final options = PreparedArtifactTestSupport.optionsCjkEmphasisAttribute();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"24\" data-tq-line-bottom=\"32\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"32\" data-tq-line-index=\"0\" data-tq-line-range=\"0-2\" data-tq-line-top=\"0\" data-tq-line-width=\"32\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span><strong data-tq-cjk-emphasis=\"true\" data-tq-source-semantic=\"true\" style=\"font-weight:700!important\">排版</strong><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "cjk-emphasis-attribute html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"24\"],[\"data-tq-line-bottom\",\"32\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"32\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-2\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"32\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"strong\",[[\"data-tq-cjk-emphasis\",\"true\"],[\"data-tq-source-semantic\",\"true\"],[\"style\",\"font-weight:700!important\"]],[[\"#\",\"排版\"]]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "cjk-emphasis-attribute artifact");
        Test.equals(0, result.liveSemanticCount, "cjk-emphasis-attribute live count");
        Test.equals(1, result.markerCount, "cjk-emphasis-attribute marker count");
        return Ok(true);
    }

    @:test
    public static function styleDeltaThreeLinesMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planStyleDeltaThreeLines();
        final options = PreparedArtifactTestSupport.optionsStyleDeltaThreeLines();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"24\" data-tq-line-bottom=\"32\" data-tq-line-empty=\"false\" data-tq-line-end=\"AutoWrap\" data-tq-line-flow-width=\"16\" data-tq-line-index=\"0\" data-tq-line-range=\"0-1\" data-tq-line-top=\"0\" data-tq-line-width=\"16\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span><em data-tq-source-semantic=\"true\">甲<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><br aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-engine-break=\"AutoWrap\"><span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"56\" data-tq-line-bottom=\"64\" data-tq-line-empty=\"false\" data-tq-line-end=\"AutoWrap\" data-tq-line-flow-width=\"16\" data-tq-line-index=\"1\" data-tq-line-range=\"1-2\" data-tq-line-top=\"32\" data-tq-line-width=\"16\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span><span data-tq-advance=\"16\" data-tq-geometry=\"true\" data-tq-x=\"0\" style=\"font-size:12px!important;font-weight:700!important\">乙</span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"1\"></span><br aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-engine-break=\"AutoWrap\"><span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"88\" data-tq-line-bottom=\"96\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"16\" data-tq-line-index=\"2\" data-tq-line-range=\"2-3\" data-tq-line-top=\"64\" data-tq-line-width=\"16\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span>丙</em><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"2\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "style-delta-three-lines html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"24\"],[\"data-tq-line-bottom\",\"32\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"AutoWrap\"],[\"data-tq-line-flow-width\",\"16\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-1\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"16\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"em\",[[\"data-tq-source-semantic\",\"true\"]],[[\"#\",\"甲\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"br\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-engine-break\",\"AutoWrap\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"56\"],[\"data-tq-line-bottom\",\"64\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"AutoWrap\"],[\"data-tq-line-flow-width\",\"16\"],[\"data-tq-line-index\",\"1\"],[\"data-tq-line-range\",\"1-2\"],[\"data-tq-line-top\",\"32\"],[\"data-tq-line-width\",\"16\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"span\",[[\"data-tq-advance\",\"16\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-x\",\"0\"],[\"style\",\"font-size:12px!important;font-weight:700!important\"]],[[\"#\",\"乙\"]]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"1\"]],[]],[\"br\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-engine-break\",\"AutoWrap\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"88\"],[\"data-tq-line-bottom\",\"96\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"16\"],[\"data-tq-line-index\",\"2\"],[\"data-tq-line-range\",\"2-3\"],[\"data-tq-line-top\",\"64\"],[\"data-tq-line-width\",\"16\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"#\",\"丙\"]]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"2\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "style-delta-three-lines artifact");
        Test.equals(0, result.liveSemanticCount, "style-delta-three-lines live count");
        Test.equals(3, result.markerCount, "style-delta-three-lines marker count");
        return Ok(true);
    }

    @:test
    public static function inlineEdgesAndRenderTextSpanMatchesCorpus():Result<Bool, PreparedDomError> {
        final plan = PreparedArtifactTestSupport.planInlineEdgesAndRenderTextSpan();
        final options = PreparedArtifactTestSupport.optionsInlineEdgesAndRenderTextSpan();
        final result = ResultTools.propagate(PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options));
        Test.equals("<span aria-hidden=\"true\" class=\"tq-line\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-baseline=\"24\" data-tq-line-bottom=\"32\" data-tq-line-empty=\"false\" data-tq-line-end=\"ParagraphEnd\" data-tq-line-flow-width=\"48\" data-tq-line-index=\"0\" data-tq-line-range=\"0-5\" data-tq-line-top=\"0\" data-tq-line-width=\"48\" data-tq-paragraph-height=\"48\" style=\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"></span><span data-tq-advance=\"8\" data-tq-geometry=\"true\" data-tq-render-font-projection=\"true\" data-tq-x=\"0\" style=\"font-family:&quot;Fira Code&quot;,&quot;Mono&quot;!important;margin-right:-4px!important\">c</span><span data-tq-advance=\"24\" data-tq-geometry=\"true\" data-tq-render-font-projection=\"true\" data-tq-x=\"8\" style=\"font-family:&quot;Fira Code&quot;,&quot;Mono&quot;!important\">ode</span>排<span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-geometry=\"true\" data-tq-line-end-sentinel=\"0\"></span><span aria-hidden=\"true\" data-tq-copy-ignore=\"true\" data-tq-selection-end=\"true\">​</span>", result.html, "inline-edges-and-render-text-span html");
        Test.equals("[[\"span\",[[\"aria-hidden\",\"true\"],[\"class\",\"tq-line\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-baseline\",\"24\"],[\"data-tq-line-bottom\",\"32\"],[\"data-tq-line-empty\",\"false\"],[\"data-tq-line-end\",\"ParagraphEnd\"],[\"data-tq-line-flow-width\",\"48\"],[\"data-tq-line-index\",\"0\"],[\"data-tq-line-range\",\"0-5\"],[\"data-tq-line-top\",\"0\"],[\"data-tq-line-width\",\"48\"],[\"data-tq-paragraph-height\",\"48\"],[\"style\",\"--tq-line-height:32px!important;--tq-line-baseline-offset:-8px!important\"]],[]],[\"span\",[[\"data-tq-advance\",\"8\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-render-font-projection\",\"true\"],[\"data-tq-x\",\"0\"],[\"style\",\"font-family:\\\"Fira Code\\\",\\\"Mono\\\"!important;margin-right:-4px!important\"]],[[\"#\",\"c\"]]],[\"span\",[[\"data-tq-advance\",\"24\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-render-font-projection\",\"true\"],[\"data-tq-x\",\"8\"],[\"style\",\"font-family:\\\"Fira Code\\\",\\\"Mono\\\"!important\"]],[[\"#\",\"ode\"]]],[\"#\",\"排\"],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-geometry\",\"true\"],[\"data-tq-line-end-sentinel\",\"0\"]],[]],[\"span\",[[\"aria-hidden\",\"true\"],[\"data-tq-copy-ignore\",\"true\"],[\"data-tq-selection-end\",\"true\"]],[[\"#\",\"​\"]]]]", PreparedArtifactTestSupport.artifactJson(result.artifact), "inline-edges-and-render-text-span artifact");
        Test.equals(0, result.liveSemanticCount, "inline-edges-and-render-text-span live count");
        Test.equals(1, result.markerCount, "inline-edges-and-render-text-span marker count");
        return Ok(true);
    }

    @:test
    public static function errorLeadingLayoutAdvanceMatchesCorpus():Void {
        final plan = PreparedArtifactTestSupport.planErrorLeadingLayoutAdvance();
        final options = PreparedArtifactTestSupport.optionsErrorLeadingLayoutAdvance();
        switch (PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options)) {
            case Err(e):
                switch (e) {
                    case SnapshotRenderFlowMismatch(detail):
                        Test.equals("line=0;leading-layout-advance", detail, "error-leading-layout-advance message");
                    case other:
                        Test.equals("SnapshotRenderFlowMismatch(line=0;leading-layout-advance)", Std.string(other), "error-leading-layout-advance message");
                }
            case Ok(_):
                Test.ok(false, "error-leading-layout-advance must return Err");
        }
    }

    @:test
    public static function errorConflictingRenderTextSpanMatchesCorpus():Void {
        final plan = PreparedArtifactTestSupport.planErrorConflictingRenderTextSpan();
        final options = PreparedArtifactTestSupport.optionsErrorConflictingRenderTextSpan();
        switch (PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options)) {
            case Err(e):
                switch (e) {
                    case ConflictingPreparedRenderTextSpan:
                        Test.ok(true, "error-conflicting-render-text-span returns Err");
                    case other:
                        Test.equals("ConflictingPreparedRenderTextSpan", Std.string(other), "error-conflicting-render-text-span message");
                }
            case Ok(_):
                Test.ok(false, "error-conflicting-render-text-span must return Err");
        }
    }

    @:test
    public static function errorOpenTypeFeaturesMatchesCorpus():Void {
        final plan = PreparedArtifactTestSupport.planErrorOpenTypeFeatures();
        final options = PreparedArtifactTestSupport.optionsErrorOpenTypeFeatures();
        switch (PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options)) {
            case Err(e):
                switch (e) {
                    case UnsupportedOpenTypeFeatures(sig):
                        Test.equals("pwid", sig, "error-open-type-features message");
                    case other:
                        Test.equals("UnsupportedOpenTypeFeatures(pwid)", Std.string(other), "error-open-type-features message");
                }
            case Ok(_):
                Test.ok(false, "error-open-type-features must return Err");
        }
    }

    @:test
    public static function errorOverlayGeometryMatchesCorpus():Void {
        final plan = PreparedArtifactTestSupport.planErrorOverlayGeometry();
        final options = PreparedArtifactTestSupport.optionsErrorOverlayGeometry();
        switch (PreparedArtifact.renderPreparedParagraphArtifact(plan, "zh-Hans", options)) {
            case Err(e):
                switch (e) {
                    case InvalidPreparedOverlayGeometry:
                        Test.ok(true, "error-overlay-geometry returns Err");
                    case other:
                        Test.equals("InvalidPreparedOverlayGeometry", Std.string(other), "error-overlay-geometry message");
                }
            case Ok(_):
                Test.ok(false, "error-overlay-geometry must return Err");
        }
    }

}
