package org.tiqian.compose

import org.tiqian.boring.runtime.BoringResult
import org.tiqian.core.LayoutQueries
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.snapshots.Snapshot
import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.ImageComposeScene
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.pointer.PointerButton
import androidx.compose.ui.input.pointer.PointerButtons
import androidx.compose.ui.input.pointer.PointerEventType
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.platform.UriHandler
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.LinkInteractionListener
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.UrlAnnotation
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.withLink
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.use
import org.tiqian.core.LayoutResult
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/**
 * `CjkTextLinkClicks`: taps are hit-tested against Tiqian's own geometry and
 * dispatched to the link's [LinkInteractionListener] (Compose Text parity).
 */
@OptIn(ExperimentalComposeUiApi::class)
class CjkTextLinkClickTest {

    @Test
    fun tapOnLinkFiresListenerAndTapOutsideDoesNot() {
        var clicks = 0
        val listener = LinkInteractionListener { clicks++ }
        val text = buildAnnotatedString {
            append("前文说明")
            withLink(LinkAnnotation.Clickable("tag", linkInteractionListener = listener)) {
                append("这是链接")
            }
            append("后文继续,补齐足够长度。")
        }
        var layout: LayoutResult? = null

        ImageComposeScene(width = 480, height = 240) {
            Box(Modifier.fillMaxSize()) {
                CjkText(
                    text = text,
                    modifier = Modifier.width(460.dp),
                    style = TextStyle(fontSize = 20.sp),
                    onTextLayout = { layout = it },
                )
            }
        }.use { scene ->
            scene.render()
            val result = layout ?: error("onTextLayout not called")
            val linkStart = "前文说明".length
            val box = (when (val bRes = LayoutQueries.getBoundingBoxesInt(result, linkStart, linkStart + "这是链接".length)) { is BoringResult.Ok -> bRes.value; is BoringResult.Err -> throw AssertionError("getBoundingBoxesInt failed: ${bRes.error}") }).first()
            val inside = Offset((box.left + box.right) / 2f, (box.top + box.bottom) / 2f)

            scene.sendPointerEvent(PointerEventType.Press, inside)
            scene.sendPointerEvent(PointerEventType.Release, inside)
            assertEquals(1, clicks, "tap inside the link must fire the listener")

            val outside = Offset((box.left + box.right) / 2f, box.bottom + 80f)
            scene.sendPointerEvent(PointerEventType.Press, outside)
            scene.sendPointerEvent(PointerEventType.Release, outside)
            assertEquals(1, clicks, "tap outside the link must not fire")
        }
    }

    @Test
    fun tapOnUrlLinkUsesLocalUriHandler() {
        var opened: String? = null
        val url = "https://example.com/path"
        val text = buildAnnotatedString {
            append("前文")
            withLink(LinkAnnotation.Url(url)) {
                append("链接")
            }
            append("后文。")
        }
        var layout: LayoutResult? = null

        ImageComposeScene(width = 360, height = 180) {
            CompositionLocalProvider(
                LocalUriHandler provides object : UriHandler {
                    override fun openUri(uri: String) {
                        opened = uri
                    }
                },
            ) {
                CjkText(
                    text = text,
                    modifier = Modifier.width(340.dp),
                    style = TextStyle(fontSize = 20.sp),
                    onTextLayout = { layout = it },
                )
            }
        }.use { scene ->
            scene.render()
            val result = layout ?: error("onTextLayout not called")
            val box = (when (val bRes = LayoutQueries.getBoundingBoxesInt(result, "前文".length, "前文链接".length)) { is BoringResult.Ok -> bRes.value; is BoringResult.Err -> throw AssertionError("getBoundingBoxesInt failed: ${bRes.error}") }).first()
            tap(scene, box.center)

            assertEquals(url, opened)
        }
    }

    @OptIn(androidx.compose.ui.text.ExperimentalTextApi::class)
    @Suppress("DEPRECATION")
    @Test
    fun tapOnLegacyUrlAnnotationUsesLocalUriHandler() {
        var opened: String? = null
        val url = "https://example.com/legacy"
        val text = buildAnnotatedString {
            append("旧链接")
            addUrlAnnotation(UrlAnnotation(url), 0, length)
        }
        var layout: LayoutResult? = null

        ImageComposeScene(width = 360, height = 180) {
            CompositionLocalProvider(
                LocalUriHandler provides object : UriHandler {
                    override fun openUri(uri: String) {
                        opened = uri
                    }
                },
            ) {
                CjkText(
                    text = text,
                    modifier = Modifier.width(340.dp),
                    style = TextStyle(fontSize = 20.sp),
                    onTextLayout = { layout = it },
                )
            }
        }.use { scene ->
            scene.render()
            val box = (when (val bRes = LayoutQueries.getBoundingBoxesInt(layout ?: error("onTextLayout not called"), 0, text.length)) { is BoringResult.Ok -> bRes.value; is BoringResult.Err -> throw AssertionError("getBoundingBoxesInt failed: ${bRes.error}") })
                .first()
            tap(scene, box.center)

            assertEquals(url, opened)
        }
    }

    @Test
    fun linkAddedWithoutTextChangeRelayoutsAndKeepsHitTesting() {
        var clicks = 0
        val listener = LinkInteractionListener { clicks++ }
        val plain = AnnotatedString("链接正文后续。")
        val linked = buildAnnotatedString {
            withLink(LinkAnnotation.Clickable("tag", linkInteractionListener = listener)) {
                append("链接")
            }
            append("正文后续。")
        }
        val enabled = mutableStateOf(false)
        var layout: LayoutResult? = null

        ImageComposeScene(width = 360, height = 180) {
            CjkText(
                text = if (enabled.value) linked else plain,
                modifier = Modifier.width(340.dp),
                style = TextStyle(fontSize = 20.sp),
                onTextLayout = { layout = it },
            )
        }.use { scene ->
            scene.render()
            val result = layout ?: error("onTextLayout not called")
            val box = (when (val bRes = LayoutQueries.getBoundingBoxesInt(result, 0, "链接".length)) { is BoringResult.Ok -> bRes.value; is BoringResult.Err -> throw AssertionError("getBoundingBoxesInt failed: ${bRes.error}") }).first()

            enabled.value = true
            Snapshot.sendApplyNotifications()
            scene.render()
            val updated = layout ?: error("onTextLayout not called after adding the link")
            assertTrue(updated !== result, "adding a link boundary must invalidate the previous layout")
            assertEquals(listOf("链接".length), updated.input.content.sourceBoundaries)
            tap(scene, box.center)

            assertEquals(1, clicks, "link annotations added without text changes must still hit-test")
        }
    }

    @Test
    fun draggingAwayFromLinkDoesNotClickWhenReleasedBackInside() {
        var clicks = 0
        val text = buildAnnotatedString {
            withLink(LinkAnnotation.Clickable("tag", linkInteractionListener = { clicks++ })) {
                append("链接")
            }
            append("正文后续。")
        }
        var layout: LayoutResult? = null

        ImageComposeScene(width = 360, height = 180) {
            CjkText(
                text = text,
                modifier = Modifier.width(340.dp),
                style = TextStyle(fontSize = 20.sp),
                onTextLayout = { layout = it },
            )
        }.use { scene ->
            scene.render()
            val box = (when (val bRes = LayoutQueries.getBoundingBoxesInt(layout ?: error("onTextLayout not called"), 0, "链接".length)) { is BoringResult.Ok -> bRes.value; is BoringResult.Err -> throw AssertionError("getBoundingBoxesInt failed: ${bRes.error}") })
                .first()
            val outside = Offset(box.right + 80f, box.center.y)

            val primaryPressed = PointerButtons(isPrimaryPressed = true)
            scene.sendPointerEvent(
                PointerEventType.Press,
                box.center,
                buttons = primaryPressed,
                button = PointerButton.Primary,
            )
            scene.sendPointerEvent(PointerEventType.Move, outside, buttons = primaryPressed)
            scene.sendPointerEvent(PointerEventType.Move, box.center, buttons = primaryPressed)
            scene.sendPointerEvent(
                PointerEventType.Release,
                box.center,
                buttons = PointerButtons(),
                button = PointerButton.Primary,
            )

            assertEquals(0, clicks, "a drag that leaves the link must cancel the click")
        }
    }

    private fun tap(scene: ImageComposeScene, position: Offset) {
        scene.sendPointerEvent(PointerEventType.Press, position)
        scene.sendPointerEvent(PointerEventType.Release, position)
    }

    private val org.tiqian.core.Rect.center: Offset
        get() = Offset((left + right) / 2f, (top + bottom) / 2f)
}
