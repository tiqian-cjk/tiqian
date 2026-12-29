package org.tiqian.compose

import org.tiqian.boring.runtime.BoringResult
import org.tiqian.core.DecorationKind
import org.tiqian.core.DecorationSpan
import org.tiqian.core.LayoutConstraints
import org.tiqian.core.LayoutInput
import org.tiqian.core.TextRange
import org.tiqian.core.TextStyle
import org.tiqian.core.TiqianTextContent
import org.tiqian.layout.ExplainableStubParagraphLayoutEngine
import org.tiqian.layout.LookaheadLineBreaker
import org.tiqian.shaping.skia.SkiaFontMetricsResolver
import org.tiqian.shaping.skia.SkiaSystemTypefaces
import org.tiqian.shaping.skia.SkiaTextShaper
import org.tiqian.shaping.skia.lineInkSkipIntervals
import org.jetbrains.skia.Font
import org.jetbrains.skia.shaper.Shaper
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertTrue

/**
 * `text-decoration-skip-ink` (Compose lacks it): the 行间线 must break around
 * glyph ink that crosses it. Skia's `getIntercepts` finds those crossings — a
 * Western descender does, the CJK face (which sits above the line) does not.
 */
class SkipInkTest {

    private val engine = ExplainableStubParagraphLayoutEngine(
        lineBreaker = LookaheadLineBreaker(),
        textShaper = SkiaTextShaper(),
        fontMetricsResolver = SkiaFontMetricsResolver(),
    )
    /** ADR 0065: an engine that skips the debug record; skip-ink must pick fonts from `presentation`. */
    private val presentationOnlyEngine = ExplainableStubParagraphLayoutEngine(
        lineBreaker = LookaheadLineBreaker(),
        textShaper = SkiaTextShaper(),
        fontMetricsResolver = SkiaFontMetricsResolver(),
        recordsDebugInfo = false,
    )
    private val size = 40f
    private val cjkFont = Font(SkiaSystemTypefaces.cjk, size)
    private val latinFont = Font(SkiaSystemTypefaces.latin, size)
    private val shaper = Shaper.makeShaperDrivenWrapper()

    private fun properNounSkips(text: String, engine: ExplainableStubParagraphLayoutEngine = this.engine): FloatArray {
        val result = when (val lRes = engine.layout(
            LayoutInput(
                content = TiqianTextContent(text),
                textStyle = TextStyle(fontSize = size),
                constraints = (when (val cRes = LayoutConstraints.create(maxWidth = 9999f)) { is BoringResult.Ok -> cRes.value; is BoringResult.Err -> throw AssertionError("LayoutConstraints.create failed: ${cRes.error}") }),
                decorations = listOf(DecorationSpan(TextRange(0, text.length), DecorationKind.ProperNoun)),
            ),
        )) { is BoringResult.Ok -> lRes.value; is BoringResult.Err -> throw AssertionError("layout failed: ${lRes.error}") }
        val seg = result.presentation.decorationSegments.first { it.kind == "ProperNoun" }
        return result.lineInkSkipIntervals(
            result.lines[seg.lineIndex], cjkFont, latinFont, shaper, seg.top - 2f, seg.top + 2f,
        )
    }

    @Test
    fun westernDescenderBreaksTheUnderline() {
        assertTrue(properNounSkips("Page").isNotEmpty(), "the g descender must cross the 专名号 line")
    }

    @Test
    fun skipIntervalsDoNotDependOnDebugInfo() {
        assertContentEquals(
            properNounSkips("Page"),
            properNounSkips("Page", presentationOnlyEngine),
            "the Latin face comes from presentation.fontDecisions when the engine records no debug info",
        )
    }

    @Test
    fun pureCjkUnderlineStaysContinuous() {
        assertTrue(properNounSkips("中文名").isEmpty(), "CJK face is above the line — nothing to skip")
    }
}
