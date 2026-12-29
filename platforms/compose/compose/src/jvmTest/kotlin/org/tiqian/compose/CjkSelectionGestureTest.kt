@file:Suppress("DEPRECATION")

package org.tiqian.compose

import org.tiqian.boring.runtime.BoringResult
import org.tiqian.core.LayoutQueries
import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.selection.LocalTextSelectionColors
import androidx.compose.foundation.text.selection.TextSelectionColors
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.ImageComposeScene
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toComposeImageBitmap
import androidx.compose.ui.graphics.toPixelMap
import androidx.compose.ui.input.pointer.PointerEventType
import androidx.compose.ui.input.pointer.PointerType
import androidx.compose.ui.platform.LocalViewConfiguration
import androidx.compose.ui.platform.ViewConfiguration
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.withLink
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.use
import org.tiqian.core.LayoutResult
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.runBlocking

@OptIn(ExperimentalComposeUiApi::class)
class CjkSelectionGestureTest {
    @Test
    fun mouseDragSelectsSourceTextAndPaintsLayoutBoxes() {
        val source = "前文选择文本后文。"
        var state: CjkSelectionState? = null
        var layout: LayoutResult? = null

        ImageComposeScene(width = 420, height = 160) {
            val selectionState = rememberCjkSelectionState()
            state = selectionState
            CompositionLocalProvider(
                LocalTextSelectionColors provides TextSelectionColors(Color.Blue, Color.Magenta),
            ) {
                CjkSelectionContainer(state = selectionState) {
                    CjkText(
                        text = source,
                        modifier = Modifier.width(400.dp),
                        style = TextStyle(fontSize = 24.sp),
                        onTextLayout = { layout = it },
                    )
                }
            }
        }.use { scene ->
            scene.render()
            val result = layout ?: error("layout missing")
            val selectionState = state ?: error("selection state missing")
            assertTrue(selectionState.selectAll(), "CjkText must register with its selection container")
            selectionState.clearSelection()
            drag(scene, cursor(result, 2), cursor(result, 6), startTime = 1_000L)
            val image = scene.render().toComposeImageBitmap().toPixelMap()

            assertEquals("选择文本", selectionState.selectedText?.text)
            var magentaPixels = 0
            for (y in 0 until image.height) for (x in 0 until image.width) {
                val color = image[x, y]
                if (color.red > 0.75f && color.blue > 0.75f && color.green < 0.35f) magentaPixels++
            }
            assertTrue(magentaPixels > 300, "selection background should be visible, got $magentaPixels")
        }
    }

    @Test
    fun clickOutsideSelectableClearsTheSettledSelection() {
        var state: CjkSelectionState? = null

        ImageComposeScene(width = 360, height = 220) {
            val selectionState = rememberCjkSelectionState()
            state = selectionState
            CjkSelectionContainer(
                modifier = Modifier.width(360.dp).height(220.dp),
                state = selectionState,
            ) {
                CjkText(
                    "甲乙丙丁",
                    modifier = Modifier.width(340.dp),
                    style = TextStyle(fontSize = 24.sp),
                )
            }
        }.use { scene ->
            scene.render()
            val selectionState = state ?: error("selection state missing")
            assertTrue(selectionState.selectAll())
            scene.render()

            tap(
                scene,
                position = Offset(300f, 180f),
                pressTime = 2_500L,
                releaseTime = 2_550L,
            )
            scene.render()

            assertEquals(null, selectionState.selectedText)
            assertTrue(!selectionState.hasSelection)
        }
    }

    @Test
    fun doubleClickSelectsTheEngineLatinWordCluster() {
        val source = "前 template 后"
        var state: CjkSelectionState? = null
        var layout: LayoutResult? = null

        ImageComposeScene(width = 420, height = 140) {
            val selectionState = rememberCjkSelectionState()
            state = selectionState
            CjkSelectionContainer(state = selectionState) {
                CjkText(
                    text = source,
                    modifier = Modifier.width(400.dp),
                    style = TextStyle(fontSize = 24.sp),
                    onTextLayout = { layout = it },
                )
            }
        }.use { scene ->
            scene.render()
            val wordBoxes = (when (val bRes = LayoutQueries.getBoundingBoxesInt(layout ?: error("layout missing"), 2, 10)) { is BoringResult.Ok -> bRes.value; is BoringResult.Err -> throw AssertionError("getBoundingBoxesInt failed: ${bRes.error}") })
            val wordBox = org.tiqian.core.Rect(
                wordBoxes.minOf { it.left }, wordBoxes.minOf { it.top },
                wordBoxes.maxOf { it.right }, wordBoxes.maxOf { it.bottom },
            )
            val point = Offset((wordBox.left + wordBox.right) / 2f, (wordBox.top + wordBox.bottom) / 2f)
            tap(scene, point, pressTime = 1_000L, releaseTime = 1_050L)
            tap(scene, point, pressTime = 1_180L, releaseTime = 1_230L)

            assertEquals("template", state?.selectedText?.text)
        }
    }

    @Test
    fun tripleClickUsesFoundationGestureCountingAndSelectsTheSourceParagraph() {
        val source = "首段文字\nsecond paragraph\n末段"
        var state: CjkSelectionState? = null
        var layout: LayoutResult? = null

        ImageComposeScene(width = 520, height = 200) {
            val selectionState = rememberCjkSelectionState()
            state = selectionState
            CjkSelectionContainer(state = selectionState) {
                CjkText(
                    text = source,
                    modifier = Modifier.width(500.dp),
                    style = TextStyle(fontSize = 24.sp),
                    onTextLayout = { layout = it },
                )
            }
        }.use { scene ->
            scene.render()
            val result = layout ?: error("layout missing")
            val point = cursor(result, source.indexOf("second") + 2)
            tap(scene, point, pressTime = 1_000L, releaseTime = 1_040L)
            tap(scene, point, pressTime = 1_140L, releaseTime = 1_180L)
            tap(scene, point, pressTime = 1_280L, releaseTime = 1_320L)

            assertEquals("second paragraph", state?.selectedText?.text)
        }
    }

    @Test
    fun backwardMouseDragPreservesCrossedFoundationHandleDirection() {
        val source = "甲乙丙丁戊己庚"
        var state: CjkSelectionState? = null
        var layout: LayoutResult? = null

        ImageComposeScene(width = 360, height = 140) {
            val selectionState = rememberCjkSelectionState()
            state = selectionState
            CjkSelectionContainer(state = selectionState) {
                CjkText(
                    source,
                    modifier = Modifier.width(340.dp),
                    style = TextStyle(fontSize = 24.sp),
                    onTextLayout = { layout = it },
                )
            }
        }.use { scene ->
            scene.render()
            val result = layout ?: error("layout missing")
            drag(scene, cursor(result, 6), cursor(result, 2), startTime = 2_000L)
            val selectionState = state ?: error("selection state missing")

            assertEquals("丙丁戊己", selectionState.selectedText?.text)
            assertTrue(selectionState.handlesCrossed)
            assertTrue(
                (selectionState.startHandlePosition?.x ?: 0f) >
                    (selectionState.endHandlePosition?.x ?: 0f),
                "logical start/end handles must not be normalized before Foundation or their shapes flip",
            )
        }
    }

    @Test
    fun dragAcrossCjkTextNodesCopiesWithParagraphSeparator() {
        var state: CjkSelectionState? = null
        var first: LayoutResult? = null
        var second: LayoutResult? = null

        ImageComposeScene(width = 360, height = 220) {
            val selectionState = rememberCjkSelectionState()
            state = selectionState
            CjkSelectionContainer(state = selectionState) {
                Column {
                    CjkText(
                        "甲乙丙",
                        modifier = Modifier.width(340.dp),
                        style = TextStyle(fontSize = 24.sp),
                        onTextLayout = { first = it },
                    )
                    CjkText(
                        "丁戊己",
                        modifier = Modifier.width(340.dp),
                        style = TextStyle(fontSize = 24.sp),
                        onTextLayout = { second = it },
                    )
                }
            }
        }.use { scene ->
            scene.render()
            val firstResult = first ?: error("first layout missing")
            val secondResult = second ?: error("second layout missing")
            val start = cursor(firstResult, 1)
            val endLocal = cursor(secondResult, 2)
            val end = Offset(endLocal.x, firstResult.size.height + endLocal.y)
            drag(scene, start, end, startTime = 3_000L)

            assertEquals("乙丙\n丁戊", state?.selectedText?.text)
        }
    }

    @Test
    fun selectionDragCancelsLinkClickButTapStillClicks() {
        var clicks = 0
        var state: CjkSelectionState? = null
        var layout: LayoutResult? = null
        val text = buildAnnotatedString {
            append("甲")
            withLink(LinkAnnotation.Clickable("tag", linkInteractionListener = { clicks++ })) {
                append("链接")
            }
            append("乙")
        }

        ImageComposeScene(width = 320, height = 140) {
            val selectionState = rememberCjkSelectionState()
            state = selectionState
            CjkSelectionContainer(state = selectionState) {
                CjkText(
                    text,
                    modifier = Modifier.width(300.dp),
                    style = TextStyle(fontSize = 24.sp),
                    onTextLayout = { layout = it },
                )
            }
        }.use { scene ->
            scene.render()
            val linkBoxes = (when (val bRes = LayoutQueries.getBoundingBoxesInt(layout ?: error("layout missing"), 1, 3)) { is BoringResult.Ok -> bRes.value; is BoringResult.Err -> throw AssertionError("getBoundingBoxesInt failed: ${bRes.error}") })
            val centerY = (linkBoxes.first().top + linkBoxes.first().bottom) / 2f
            val inside = Offset((linkBoxes.first().left + linkBoxes.last().right) / 2f, centerY)
            tap(scene, inside, pressTime = 4_000L, releaseTime = 4_050L)
            assertEquals(1, clicks, "an ordinary link tap must still dispatch")

            drag(
                scene,
                Offset(linkBoxes.first().left + 1f, centerY),
                Offset(linkBoxes.last().right - 1f, centerY),
                startTime = 5_000L,
            )

            assertEquals(1, clicks, "selection drag must cancel the pending link click")
            assertEquals("链接", state?.selectedText?.text)
        }
    }

    @Test
    fun touchLongPressSelectsOneHanInteractionUnit() {
        var state: CjkSelectionState? = null
        var layout: LayoutResult? = null
        val shortLongPress = object : ViewConfiguration {
            override val longPressTimeoutMillis = 1L
            override val doubleTapTimeoutMillis = 300L
            override val doubleTapMinTimeMillis = 40L
            override val touchSlop = 8f
        }

        ImageComposeScene(width = 320, height = 140) {
            val selectionState = rememberCjkSelectionState()
            state = selectionState
            CompositionLocalProvider(LocalViewConfiguration provides shortLongPress) {
                CjkSelectionContainer(state = selectionState) {
                    CjkText(
                        "甲中文乙",
                        modifier = Modifier.width(300.dp),
                        style = TextStyle(fontSize = 24.sp),
                        onTextLayout = { layout = it },
                    )
                }
            }
        }.use { scene ->
            scene.render()
            val box = (when (val bRes = LayoutQueries.getBoundingBoxesInt(layout ?: error("layout missing"), 1, 2)) { is BoringResult.Ok -> bRes.value; is BoringResult.Err -> throw AssertionError("getBoundingBoxesInt failed: ${bRes.error}") }).single()
            val point = Offset((box.left + box.right) / 2f, (box.top + box.bottom) / 2f)
            val selectionState = state ?: error("selection state missing")
            scene.sendPointerEvent(PointerEventType.Press, point, timeMillis = 6_000L, type = PointerType.Touch)
            Thread.sleep(20L)
            scene.render()
            scene.sendPointerEvent(
                PointerEventType.Move,
                point + Offset(1f, 0f),
                timeMillis = 6_025L,
                type = PointerType.Touch,
            )
            assertFalse(
                selectionState.isSelectionAutoScrollArmed,
                "post-long-press jitter below touch slop must not arm auto-scroll",
            )
            scene.sendPointerEvent(PointerEventType.Release, point, timeMillis = 6_050L, type = PointerType.Touch)

            assertEquals("中", selectionState.selectedText?.text)
        }
    }

    @Test
    fun autoScrollVelocityRequiresAnArmedDragAndRampsAtBothEdges() {
        assertEquals(
            0f,
            selectionAutoScrollVelocity(
                armed = false,
                pointerY = 199f,
                viewportHeight = 200f,
                edgeSize = 40f,
                maxVelocity = 1_000f,
            ),
        )
        assertTrue(
            selectionAutoScrollVelocity(true, 10f, 200f, 40f, 1_000f) < 0f,
            "top edge must scroll backward",
        )
        assertTrue(
            selectionAutoScrollVelocity(true, 190f, 200f, 40f, 1_000f) > 0f,
            "bottom edge must scroll forward",
        )
        assertEquals(0f, selectionAutoScrollVelocity(true, 100f, 200f, 40f, 1_000f))
    }

    @Test
    fun touchDragAtViewportEdgeScrollsAndExtendsSelection() {
        val source = "甲乙丙丁戊己庚辛壬癸。".repeat(30)
        var state: CjkSelectionState? = null
        var scrollValue = 0
        var layout: LayoutResult? = null
        val shortLongPress = object : ViewConfiguration {
            override val longPressTimeoutMillis = 1L
            override val doubleTapTimeoutMillis = 300L
            override val doubleTapMinTimeMillis = 40L
            override val touchSlop = 8f
        }

        ImageComposeScene(width = 320, height = 160) {
            val selectionState = rememberCjkSelectionState()
            val scrollState = rememberScrollState()
            state = selectionState
            scrollValue = scrollState.value
            CompositionLocalProvider(LocalViewConfiguration provides shortLongPress) {
                CjkSelectionContainer(
                    modifier = Modifier.width(320.dp).height(160.dp),
                    state = selectionState,
                    scrollState = scrollState,
                ) {
                    Column(Modifier.verticalScroll(scrollState)) {
                        CjkText(
                            source,
                            modifier = Modifier.width(300.dp),
                            style = TextStyle(fontSize = 24.sp),
                            onTextLayout = { layout = it },
                        )
                    }
                }
            }
        }.use { scene ->
            val frameBase = System.nanoTime()
            scene.render(frameBase)
            val firstBox = (when (val bRes = LayoutQueries.getBoundingBoxesInt(layout ?: error("layout missing"), 1, 2)) { is BoringResult.Ok -> bRes.value; is BoringResult.Err -> throw AssertionError("getBoundingBoxesInt failed: ${bRes.error}") }).single()
            val start = Offset((firstBox.left + firstBox.right) / 2f, (firstBox.top + firstBox.bottom) / 2f)
            val edge = Offset(start.x, 158f)
            scene.sendPointerEvent(
                PointerEventType.Press,
                start,
                timeMillis = 7_000L,
                type = PointerType.Touch,
            )
            Thread.sleep(20L)
            scene.render(frameBase + 16_000_000L)
            scene.sendPointerEvent(
                PointerEventType.Move,
                edge,
                timeMillis = 7_025L,
                type = PointerType.Touch,
            )
            repeat(24) { frame ->
                scene.render(frameBase + (frame + 2L) * 16_000_000L)
            }
            scene.sendPointerEvent(
                PointerEventType.Release,
                edge,
                timeMillis = 7_450L,
                type = PointerType.Touch,
            )
            scene.render(frameBase + 450_000_000L)

            assertTrue(scrollValue > 0, "dragging inside the bottom edge band must scroll the viewport")
            assertTrue(
                (state?.selectedText?.length ?: 0) > 1,
                "selection must be refreshed against content moving under the stationary edge pointer",
            )
        }
    }

    @Test
    fun contextMenuBoundsTrackScrollAndUseTheVisibleViewport() {
        val source = "甲乙丙丁戊己庚辛壬癸。".repeat(20)
        var state: CjkSelectionState? = null
        var scrollState: ScrollState? = null
        var layout: LayoutResult? = null

        ImageComposeScene(width = 320, height = 160) {
            val selectionState = rememberCjkSelectionState()
            val scrolling = rememberScrollState()
            state = selectionState
            scrollState = scrolling
            CjkSelectionContainer(
                modifier = Modifier.width(320.dp).height(160.dp),
                state = selectionState,
                scrollState = scrolling,
            ) {
                Column(Modifier.verticalScroll(scrolling)) {
                    CjkText(
                        source,
                        modifier = Modifier.width(300.dp),
                        style = TextStyle(fontSize = 24.sp),
                        onTextLayout = { layout = it },
                    )
                }
            }
        }.use { scene ->
            scene.render()
            val result = layout ?: error("layout missing")
            val secondLine = result.lines.getOrNull(1) ?: error("second line missing")
            drag(
                scene,
                cursor(result, secondLine.range.start + 1),
                cursor(result, (secondLine.range.start + 4).coerceAtMost(secondLine.range.end)),
                startTime = 8_000L,
            )
            scene.render()
            val selectionState = state ?: error("selection state missing")
            val before = selectionState.selectionContentRectInRoot()
                ?: error("selected region should be visible before scrolling")

            val scrolling = scrollState ?: error("scroll state missing")
            runBlocking { scrolling.scrollTo(12) }
            // ImageComposeScene consumes the ScrollState change in one frame and publishes the
            // descendant's new global coordinates in the next. Read menu geometry only after both.
            scene.render()
            scene.render()
            val after = selectionState.selectionContentRectInRoot()
                ?: error("selected region should remain partially visible")
            assertTrue(after.top < before.top, "system menu anchor must move with selected content")
            assertTrue(
                kotlin.math.abs((before.top - after.top) - scrolling.value) < 1.5f,
                "menu anchor must consume the same scroll delta as Compose verticalScroll",
            )

            runBlocking { scrolling.scrollTo(secondLine.bottom.toInt() + 20) }
            scene.render()
            scene.render()
            assertEquals(
                null,
                selectionState.selectionContentRectInRoot(),
                "a selection fully clipped by the viewport must not publish a new menu anchor",
            )
        }
    }
}
