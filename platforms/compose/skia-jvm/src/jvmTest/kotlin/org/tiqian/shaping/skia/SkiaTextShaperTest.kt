package org.tiqian.shaping.skia

import org.jetbrains.skia.Font
import org.jetbrains.skia.FontMgr
import org.jetbrains.skia.Paint
import org.jetbrains.skia.Surface
import org.jetbrains.skia.shaper.Shaper
import org.tiqian.core.LayoutConstraints
import org.tiqian.core.LayoutInput
import org.tiqian.core.TextRange
import org.tiqian.core.TextStyle
import org.tiqian.core.TiqianTextContent
import org.tiqian.boring.runtime.BoringResult
import org.tiqian.core.LayoutQueries
import org.tiqian.shaping.ShapingResult
import org.tiqian.font.FontCandidate
import org.tiqian.font.FontDecision
import org.tiqian.font.FontRole
import org.tiqian.layout.ExplainableStubParagraphLayoutEngine
import org.tiqian.shaping.ShapingInput
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertNotEquals
import kotlin.test.assertNotNull
import kotlin.test.assertTrue

class SkiaTextShaperTest {
    private val shaper = SkiaTextShaper()

    private fun <T, E> requireOk(result: BoringResult<T, E>): T = when (result) {
        is BoringResult.Ok -> result.value
        is BoringResult.Err -> throw AssertionError("Expected Ok, got Err(${result.error})")
    }

    private fun shapeOk(s: SkiaTextShaper, input: ShapingInput): ShapingResult = requireOk(s.shape(input))

    @Test
    fun shapesLatinRunWithRealAdvanceInsteadOfNominalOneEmPerCharacter() {
        val result = shapeOk(shaper, input(text = "Tiqian", role = FontRole.WesternText))

        assertEquals(1, result.clusters.size)
        assertEquals("Tiqian", result.clusters.single().displayText)
        assertTrue(result.clusters.single().advance > 0f)
        assertNotEquals(96f, result.clusters.single().advance)
        assertEquals("Skia", result.decisions.single().source)
        assertEquals("Latn", result.decisions.single().script)
    }

    @Test
    fun usesTheRequestedScriptForDevanagariConjuncts() {
        val request = input("नमस्ते", FontRole.WesternText)
        val result = shapeOk(shaper, request)
        assertEquals("Deva", result.decisions.single().script)
        val file = java.io.File("/System/Library/Fonts/Kohinoor.ttc")
        if (!file.exists()) return
        val face = org.jetbrains.skia.FontMgr.default.makeFromFile(file.path) ?: error("Missing Kohinoor face")
        val fixed = SkiaTextShaper(object : SkiaFontResolver {
            override fun resolve(input: ShapingInput) = org.jetbrains.skia.Font(face, input.style.fontSize)
        })
        val devanagari = shapeOk(fixed, request)
        val latin = shapeOk(fixed, request.copy(script = "Latn"))
        assertEquals(0, devanagari.decisions.single().missingGlyphs)
        assertTrue(devanagari.glyphRuns.single().glyphs.size < latin.glyphRuns.single().glyphs.size)
    }

    @Test
    fun drawingAndInkUseTheMeasuredScriptWithoutDebugInfo() {
        checkScriptDrawing("नमस्ते", "Deva", "Kohinoor.ttc")
        checkScriptDrawing("각", "Hang", "AppleSDGothicNeo.ttc")
    }

    private fun checkScriptDrawing(text: String, script: String, fileName: String) {
        val file = java.io.File("/System/Library/Fonts", fileName)
        if (!file.exists()) return
        val font = Font(assertNotNull(FontMgr.default.makeFromFile(file.path)), 48f)
        val fixed = SkiaTextShaper(object : SkiaFontResolver {
            override fun resolve(input: ShapingInput) = font
        })
        val result = requireOk(
            ExplainableStubParagraphLayoutEngine(textShaper = fixed, recordsDebugInfo = false).layout(
                LayoutInput(TiqianTextContent(text), textStyle = TextStyle(fontSize = 48f), constraints = requireOk(LayoutConstraints.create(320f))),
            ),
        )
        val shaper = Shaper.makeShaperDrivenWrapper()
        val paint = Paint()
        val x = LayoutQueries.positionedClusters(result).single().drawX
        val y = result.lines.single().baseline + result.clusters.single().baselineShift
        val language = result.input.textStyle.locale
        val expected = assertNotNull(shapeTextBlob(shaper, text, font, language, script))
        val reference = Surface.makeRasterN32Premul(384, 144)
        reference.canvas.drawTextBlob(expected, x, y, paint)
        val actual = Surface.makeRasterN32Premul(384, 144)
        drawTiqianGlyphs(actual.canvas, result, font, font, paint, shaper)
        assertContentEquals(
            assertNotNull(reference.makeImageSnapshot().encodeToData()).bytes,
            assertNotNull(actual.makeImageSnapshot().encodeToData()).bytes,
            script,
        )
        val intercepts = assertNotNull(expected.getIntercepts(-36f, 0f))
        assertTrue(intercepts.isNotEmpty())
        assertContentEquals(
            FloatArray(intercepts.size) { x + intercepts[it] },
            result.lineInkSkipIntervals(result.lines.single(), font, font, shaper, y - 36f, y),
            script,
        )
    }

    @Test
    fun keepsClreqDisplaySubstitutionSeparateFromSourceText() {
        val result = shapeOk(shaper, 
            input(
                text = "——",
                role = FontRole.CjkPunctuation,
                displayText = "⸺",
            ),
        )

        assertEquals(TextRange(0, 2), result.clusters.single().range)
        assertEquals("——", result.clusters.single().text)
        assertEquals("⸺", result.clusters.single().displayText)
        assertEquals("——", result.decisions.single().sourceText)
        assertEquals("⸺", result.decisions.single().displayText)
        assertTrue(result.clusters.single().advance > 0f)
    }

    @Test
    fun exposesGlyphBoundsForInkAwarePunctuation() {
        val result = shapeOk(shaper, input(text = "。", role = FontRole.CjkPunctuation))

        val glyph = result.glyphRuns.single().glyphs.single()
        assertTrue(glyph.advance > 0f)
        assertNotNull(glyph.bounds)
        assertEquals(0, result.decisions.single().glyphsWithoutInkBounds)
    }

    @Test
    fun reportsGlyphsWithoutInkBoundsForBlankGlyphs() {
        val result = shapeOk(shaper, input(text = "a b", role = FontRole.WesternText))

        val glyphs = result.glyphRuns.single().glyphs
        val boundless = glyphs.count { it.bounds == null }
        assertTrue(boundless > 0, "Expected the space glyph to lack ink bounds")
        assertEquals(boundless, result.decisions.single().glyphsWithoutInkBounds)
    }

    @Test
    fun localeTaggedShapingPicksCjkDashVariant() {
        // TextStyle defaults to locale=zh-Hans; LocaleTaggedShaping must
        // activate the font's `locl` CJK dash: a full 1em advance with ink
        // vertically centred in the CJK band (centre ≈ -6 at 16px), not the
        // Western baseline-aligned form (centre -4.5, advance 14.3 in
        // Source Han Sans).
        val result = shapeOk(shaper, input(text = "—", role = FontRole.CjkPunctuation))

        val glyph = result.glyphRuns.single().glyphs.single()
        assertEquals(16f, glyph.advance, 0.01f)
        val bounds = glyph.bounds
        assertNotNull(bounds)
        val verticalCenter = (bounds.top + bounds.bottom) / 2f
        assertTrue(
            verticalCenter < -5f,
            "Expected CJK-centred dash ink (centre < -5), got $verticalCenter",
        )
        assertTrue(result.decisions.single().reason.endsWith("lang=zh-Hans"))
    }

    @Test
    fun measuresHaltAdvanceForPunctuationClusters() {
        // FontHaltMeasurement: 。 in Source Han Sans has a `halt` alternate
        // at exactly half width; trailing-trimmed marks keep placement 0.
        val stop = shapeOk(shaper, input(text = "。", role = FontRole.CjkPunctuation))
            .glyphRuns.single().glyphs.single()
        assertEquals(8f, stop.haltAdvance!!, 0.01f)
        assertEquals(0f, stop.haltPlacementX!!, 0.01f)

        // Opening bracket: blank trimmed from the LEADING side — the font
        // shifts placement by -0.5em.
        val open = shapeOk(shaper, input(text = "（", role = FontRole.CjkPunctuation))
            .glyphRuns.single().glyphs.single()
        assertEquals(8f, open.haltAdvance!!, 0.01f)
        assertEquals(-8f, open.haltPlacementX!!, 0.01f)
    }

    @Test
    fun reportsNoHaltAdvanceWhenFontHasNoAlternate() {
        // CjkText role clusters skip the halt pass entirely.
        val han = shapeOk(shaper, input(text = "中", role = FontRole.CjkText))
            .glyphRuns.single().glyphs.single()
        assertEquals(null, han.haltAdvance)

        // — has no halt alternate (halt advance == default advance) even
        // under CjkPunctuation role.
        val dash = shapeOk(shaper, input(text = "—", role = FontRole.CjkPunctuation))
            .glyphRuns.single().glyphs.single()
        assertEquals(null, dash.haltAdvance)
    }

    @Test
    fun glyphAdvancesSumToClusterAdvance() {
        val result = shapeOk(shaper, input(text = "中文。", role = FontRole.CjkText))

        val cluster = result.clusters.single()
        val glyphSum = result.glyphRuns.single().glyphs.sumOf { it.advance.toDouble() }.toFloat()
        assertEquals(cluster.advance, glyphSum, 0.01f)
    }

    private fun input(
        text: String,
        role: FontRole,
        displayText: String = text,
    ): ShapingInput =
        ShapingInput(
            text = text,
            range = TextRange(0, text.length),
            style = TextStyle(fontSize = 16f),
            fontDecision = FontDecision(
                range = TextRange(0, text.length),
                candidate = FontCandidate(
                    key = "test-${role.name}",
                    family = "test-${role.name}",
                    role = role,
                ),
                role = role,
                reason = "test",
            ),
            displayText = displayText,
        )
}
