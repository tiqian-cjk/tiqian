package org.tiqian.shaping.android

import android.graphics.fonts.Font
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.filters.SdkSuppress
import org.junit.Test
import org.junit.runner.RunWith
import org.tiqian.boring.runtime.BoringResult
import org.tiqian.core.TextRange
import org.tiqian.core.TextStyle
import org.tiqian.font.FontCandidate
import org.tiqian.font.FontDecision
import org.tiqian.font.FontRole
import org.tiqian.shaping.ShapingInput
import java.io.File
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

/**
 * On-device counterpart of the AWT↔Skia cross-check (ADR 0015/0016): the
 * Android text stack (Noto Sans CJK on the emulator) must reproduce the same
 * CLREQ punctuation geometry the desktop adapters measured — full-width
 * marks at 1em, `halt` bodies at 0.5em with the side-correct placement, and
 * the `locl` zh-Hans dash at a full em.
 */
@RunWith(AndroidJUnit4::class)
@SdkSuppress(minSdkVersion = 31)
class AndroidPaintTextShaperTest {

    private val shaper = AndroidPaintTextShaper()

    @Test
    fun hanContextIsReservedForScriptCommonCjkMarks() {
        assertTrue(!requiresHanShapingContext("中", FontRole.CjkText))
        assertTrue(!requiresHanShapingContext("かな", FontRole.CjkText))
        assertTrue(!requiresHanShapingContext("A", FontRole.CjkText))
        assertTrue(requiresHanShapingContext("—", FontRole.CjkText))
        assertTrue(requiresHanShapingContext("。", FontRole.CjkPunctuation))
    }

    @Test
    fun fullWidthPunctuationMeasuresOneEm() {
        for (ch in listOf("。", "，", "、", "（", "）", "「", "」")) {
            val cluster = unwrapShape(shaper.shape(input(ch, FontRole.CjkPunctuation))).clusters.single()
            assertEquals(16f, cluster.advance, 0.51f)
        }
    }

    @Test
    fun haltProvidesHalfWidthBodyWithSideCorrectPlacement() {
        // Trailing-trimmed stop: halt advance 0.5em, placement 0.
        val stop = unwrapShape(shaper.shape(input("。", FontRole.CjkPunctuation)))
            .glyphRuns.single().glyphs.single()
        assertNotNull(stop.haltAdvance)
        assertEquals(8f, stop.haltAdvance!!, 0.51f)
        assertEquals(0f, stop.haltPlacementX!!, 0.51f)

        // Leading-trimmed opening bracket: placement shifts by -0.5em.
        val open = unwrapShape(shaper.shape(input("（", FontRole.CjkPunctuation)))
            .glyphRuns.single().glyphs.single()
        assertNotNull(open.haltAdvance)
        assertEquals(8f, open.haltAdvance!!, 0.51f)
        assertEquals(-8f, open.haltPlacementX!!, 0.51f)
    }

    @Test
    fun hanContextShapingPicksFullWidthCjkDash() {
        // Noto Sans CJK registers the `locl` dash rule under hani/latn but
        // NOT under DFLT; a context-free lone `—` resolves to DFLT and keeps
        // the 0.89em Western form (14.3px). HanContextShaping must recover
        // the full-width CJK form.
        val dash = unwrapShape(shaper.shape(input("—", FontRole.CjkPunctuation)))
            .glyphRuns.single().glyphs.single()
        assertEquals(16f, dash.advance, 0.51f)
    }

    @Test
    fun latinWordGlyphsExposePerGlyphInkBounds() {
        val glyphs = unwrapShape(shaper.shape(input("Page", FontRole.WesternText)))
            .glyphRuns.single().glyphs

        assertTrue(glyphs.size > 1, "expected a multi-glyph Latin word")
        assertTrue(
            glyphs.all { it.bounds != null },
            "skip-ink must get glyph-level bounds for Latin words, not a word-level fallback",
        )
    }

    @Test
    fun inkBoundsSitOnTheProfileGlueSide() {
        // PauseOrStop ink in the LEFT half, Opening ink in the RIGHT half —
        // the same invariant the desktop adapters verified (ADR 0014).
        val stop = unwrapShape(shaper.shape(input("。", FontRole.CjkPunctuation)))
            .glyphRuns.single().glyphs.single()
        val stopCentre = stop.bounds!!.let { (it.left + it.right) / 2f }
        assertTrue(stopCentre < 8f, "。 ink centre $stopCentre should be in the left half")

        val open = unwrapShape(shaper.shape(input("（", FontRole.CjkPunctuation)))
            .glyphRuns.single().glyphs.single()
        val openCentre = open.bounds!!.let { (it.left + it.right) / 2f }
        assertTrue(openCentre > 8f, "（ ink centre $openCentre should be in the right half")
    }

    @Test
    fun missingGlyphIsReported() {
        // A private-use codepoint no system font covers.
        val decision = unwrapShape(shaper.shape(input("", FontRole.CjkPunctuation)))
            .decisions.single()
        assertTrue(decision.missingGlyphs > 0, "expected missing glyph report")
    }

    @Test
    fun positionedGlyphFontRegistryEvictsOldFontKeys() {
        AndroidPositionedGlyphFontRegistry.clearForTesting()
        try {
            val fontSpec = testFontSpec()
            val fonts = List(AndroidPositionedGlyphFontRegistry.maxRetainedFontCountForTesting + 2) {
                fontSpec.buildFont()
            }
            val keys = fonts.map(AndroidPositionedGlyphFontRegistry::keyFor)

            assertTrue(
                AndroidPositionedGlyphFontRegistry.retainedFontCountForTesting() <=
                    AndroidPositionedGlyphFontRegistry.maxRetainedFontCountForTesting,
                "registry should stay bounded",
            )
            assertNull(AndroidPositionedGlyphFontRegistry.fontFor(keys.first()))
            assertNotNull(AndroidPositionedGlyphFontRegistry.fontFor(keys.last()))
            assertEquals(keys.last(), AndroidPositionedGlyphFontRegistry.keyFor(fonts.last()))
        } finally {
            AndroidPositionedGlyphFontRegistry.clearForTesting()
        }
    }

    private fun unwrapShape(res: BoringResult<org.tiqian.shaping.ShapingResult, org.tiqian.shaping.ShapingError>): org.tiqian.shaping.ShapingResult = when (res) {
        is BoringResult.Ok -> res.value
        is BoringResult.Err -> throw IllegalStateException("shape failed: ${res.error}")
    }

    private fun input(text: String, role: FontRole): ShapingInput =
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
                reason = "android-cross-check",
            ),
            displayText = text,
        )

    private data class FontSpec(val path: String, val ttcIndex: Int = 0) {
        fun buildFont(): Font =
            Font.Builder(File(path))
                .setTtcIndex(ttcIndex)
                .build()
    }

    private fun testFontSpec(): FontSpec =
        listOf(
            FontSpec("/system/fonts/Roboto-Regular.ttf"),
            FontSpec("/system/fonts/NotoSans-Regular.ttf"),
            FontSpec("/system/fonts/NotoSansCJK-Regular.ttc", ttcIndex = 2),
            FontSpec("/system/fonts/NotoSansSC-Regular.otf"),
        ).firstOrNull { File(it.path).exists() }
            ?: error("No test font file found on this Android image.")
}
