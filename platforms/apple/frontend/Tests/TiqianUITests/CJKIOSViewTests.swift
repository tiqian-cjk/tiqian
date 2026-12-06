import XCTest
@testable import TiqianUI
import Tiqian

#if os(iOS)
import UIKit

@MainActor
final class CJKIOSViewTests: XCTestCase {
    func testNativeTokenizerExpandsSimplifiedChineseWords() {
        let source = "测试中文排版。"
        XCTAssertEqual(
            CJKWordTokenizer.range(in: source, containingUTF16Offset: 3),
            NSRange(location: 2, length: 2)
        )
        XCTAssertNil(CJKWordTokenizer.range(in: source, containingUTF16Offset: 6))
    }

    func testBopomofoLanguageDoesNotReplaceBaseLanguage() throws {
        let text = AttributedString("您").bopomofo("ㄋㄧㄣˊ")
        let run = try XCTUnwrap(text.runs.first)
        XCTAssertNil(run.languageIdentifier)
        XCTAssertEqual(run.ruby?.languageIdentifier, "zh-TW")
    }

    func testUIKitViewLaysOutDrawsAndExposesSourceText() throws {
        let prefix = AttributedString("提椠").ruby("tíqiàn")
        let body = AttributedString(String(repeating: "中文正文用于验证旋转重排与滚动。", count: 12))
        let source = String((prefix + body).characters)
        let scrollView = CJKTextView([.paragraph(prefix + body)], fontSize: 20)
        scrollView.frame = CGRect(x: 0, y: 0, width: 240, height: 240)
        scrollView.overrideUserInterfaceStyle = .light
        scrollView.layoutIfNeeded()

        let canvas = try XCTUnwrap(scrollView.subviews.compactMap { $0 as? CJKCanvas }.first)
        XCTAssertEqual(scrollView.contentSize.width, 240, accuracy: 0.5)
        XCTAssertGreaterThan(scrollView.contentSize.height, scrollView.bounds.height)
        XCTAssertEqual(canvas.accessibilityTraits, .staticText)
        XCTAssertEqual(canvas.accessibilityValue, source)

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(bounds: canvas.bounds, format: format).image { _ in
            canvas.draw(canvas.bounds)
        }
        let cgImage = try XCTUnwrap(image.cgImage)
        let data = try XCTUnwrap(cgImage.dataProvider?.data)
        let bytes = try XCTUnwrap(CFDataGetBytePtr(data))
        var darkPixels = 0
        for y in 0..<cgImage.height {
            let row = y * cgImage.bytesPerRow
            for x in 0..<cgImage.width {
                let offset = row + x * 4
                if bytes[offset] < 230, bytes[offset + 1] < 230, bytes[offset + 2] < 230 {
                    darkPixels += 1
                }
            }
        }
        XCTAssertGreaterThan(darkPixels, 100, "the UIKit canvas should contain rendered glyph ink")
    }

    private static let longBlocks: [CJKBlock] = (0..<60).map { index in
        .paragraph(AttributedString("第\(index + 1)段：" + String(repeating: "中文正文用于验证可视区域优先排版。", count: 6)))
    }

    private static var longSource: String {
        longBlocks.map { block -> String in
            guard case let .paragraph(text, _) = block.kind else { return "" }
            return String(text.characters)
        }.joined(separator: "\n")
    }

    private static func exactContentHeight(viewportWidth: CGFloat) -> CGFloat {
        let typesetter = Typesetter(fontSize: 20, cjkFamily: "PingFang SC", latinFamily: "Helvetica Neue")
        let gridWidth = ((viewportWidth - 28 * 2) / 20).rounded(.down) * 20
        let document = Lowering.builder(longBlocks, baseSize: 20, typesetter: typesetter).layout(width: Float(gridWidth))
        return CGFloat(document.height) + 28 * 2
    }

    /// `ViewportFirstStableScrollExtent`: a long document first scrolls one viewport and then
    /// reports its exact content height once, after main-thread slices lay out the rest.
    func testLongDocumentReportsOneExactScrollExtent() {
        let scrollView = CJKTextView(frame: CGRect(x: 0, y: 0, width: 400, height: 300))
        scrollView.setContent(Self.longBlocks, fontSize: 20)
        scrollView.layoutIfNeeded()
        XCTAssertEqual(scrollView.contentSize.height, 300)

        var heights: [CGFloat] = [scrollView.contentSize.height]
        let exact = Self.exactContentHeight(viewportWidth: 400)
        let deadline = Date().addingTimeInterval(20)
        while scrollView.contentSize.height != exact, Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
            scrollView.layoutIfNeeded()
            if heights.last != scrollView.contentSize.height { heights.append(scrollView.contentSize.height) }
        }
        XCTAssertEqual(heights, [300, exact])
    }

    /// Accessibility reads the whole document before the slices finish.
    func testAccessibilityValueBeforeCompletionIsTheWholeDocument() throws {
        let scrollView = CJKTextView(frame: CGRect(x: 0, y: 0, width: 400, height: 300))
        scrollView.setContent(Self.longBlocks, fontSize: 20)
        scrollView.layoutIfNeeded()
        let canvas = try XCTUnwrap(scrollView.subviews.compactMap { $0 as? CJKCanvas }.first)
        XCTAssertEqual(scrollView.contentSize.height, 300)

        XCTAssertEqual(canvas.accessibilityValue, Self.longSource)
        scrollView.layoutIfNeeded()
        XCTAssertEqual(scrollView.contentSize.height, Self.exactContentHeight(viewportWidth: 400))
    }

    /// Lays a long document out at width 300, waits for the exact height, then widens the view to
    /// 400. The canvas keeps the taller narrow height and the new session covers the visible region.
    private func widenedLongDocument() throws -> (CJKTextView, CJKCanvas, narrow: CGFloat, wide: CGFloat) {
        let scrollView = CJKTextView(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
        scrollView.setContent(Self.longBlocks, fontSize: 20)
        scrollView.layoutIfNeeded()
        let canvas = try XCTUnwrap(scrollView.subviews.compactMap { $0 as? CJKCanvas }.first)
        let narrow = Self.exactContentHeight(viewportWidth: 300)
        let wide = Self.exactContentHeight(viewportWidth: 400)
        XCTAssertGreaterThan(narrow, wide)
        let deadline = Date().addingTimeInterval(20)
        while scrollView.contentSize.height != narrow, Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
            scrollView.layoutIfNeeded()
        }
        XCTAssertEqual(scrollView.contentSize.height, narrow)
        scrollView.frame.size.width = 400
        scrollView.setNeedsLayout()
        scrollView.layoutIfNeeded()
        XCTAssertEqual(canvas.bounds.height, narrow)
        return (scrollView, canvas, narrow, wide)
    }

    /// `ViewportFirstDrawExtent`: UIKit's display pass after a width change covers the whole canvas
    /// but lays out only the visible region, and a span laid out later marks the canvas for redraw.
    func testDisplayPassAfterWidthChangeLaysOutOnlyTheVisibleRegion() throws {
        let (scrollView, canvas, narrow, wide) = try widenedLongDocument()
        canvas.setNeedsDisplay()
        canvas.layer.displayIfNeeded()
        scrollView.layoutIfNeeded()
        XCTAssertEqual(scrollView.contentSize.height, narrow, "the display pass must not finish the new session")
        XCTAssertFalse(canvas.layer.needsDisplay())

        // Hit testing below the laid-out prefix lays that span out; the canvas must repaint it.
        _ = canvas.linkTarget(at: CGPoint(x: 60, y: 4000))
        XCTAssertTrue(canvas.layer.needsDisplay())
        XCTAssertEqual(scrollView.contentSize.height, narrow)

        let deadline = Date().addingTimeInterval(20)
        while scrollView.contentSize.height != wide, Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
            scrollView.layoutIfNeeded()
        }
        XCTAssertEqual(scrollView.contentSize.height, wide)
    }

    /// A host that draws the whole canvas into its own context before the slices finish gets every
    /// block: the draw lays the session out first.
    func testHostDrawOfTheWholeCanvasLaysTheDocumentOut() throws {
        let (scrollView, canvas, _, wide) = try widenedLongDocument()
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        _ = UIGraphicsImageRenderer(bounds: canvas.bounds, format: format).image { _ in
            canvas.draw(canvas.bounds)
        }
        scrollView.layoutIfNeeded()
        XCTAssertEqual(scrollView.contentSize.height, wide)
    }

    func testWidthChangeReflowsWithoutChangingSourceSemantics() throws {
        let source = String(repeating: "提椠中文排版。", count: 20)
        let scrollView = CJKTextView(frame: CGRect(x: 0, y: 0, width: 220, height: 240))
        scrollView.setContent(
            [.paragraph(AttributedString(source))],
            fontSize: 20
        )
        scrollView.layoutIfNeeded()
        let narrowHeight = scrollView.contentSize.height

        scrollView.frame.size.width = 360
        scrollView.setNeedsLayout()
        scrollView.layoutIfNeeded()

        let canvas = try XCTUnwrap(scrollView.subviews.compactMap { $0 as? CJKCanvas }.first)
        XCTAssertEqual(scrollView.contentSize.width, 360, accuracy: 0.5)
        XCTAssertLessThan(scrollView.contentSize.height, narrowHeight)
        XCTAssertEqual(canvas.accessibilityValue, source)
    }

    func testNativeTextInteractionUsesEngineGeometryAndCopiesSource() throws {
        let source = "提椠😀 native selection 用于验证原生手柄。"
        let selectedSource = "提椠😀"
        let scrollView = CJKTextView(frame: CGRect(x: 0, y: 0, width: 260, height: 240))
        scrollView.setContent(
            [.paragraph(AttributedString(source))],
            fontSize: 20
        )
        scrollView.layoutIfNeeded()
        let canvas = try XCTUnwrap(scrollView.subviews.compactMap { $0 as? CJKCanvas }.first)

        let interaction = try XCTUnwrap(canvas.interactions.compactMap { $0 as? UITextInteraction }.first)
        XCTAssertEqual(interaction.textInteractionMode, .nonEditable)
        XCTAssertTrue(interaction.textInput === canvas)

        let selectedLength = (selectedSource as NSString).length
        canvas.selectedTextRange = CJKTextRange(start: 0, end: selectedLength)
        let selection = try XCTUnwrap(canvas.selectedTextRange)
        XCTAssertEqual(canvas.text(in: selection), selectedSource)
        let selectionRects = canvas.selectionRects(for: selection)
        XCTAssertFalse(selectionRects.isEmpty)
        XCTAssertTrue(selectionRects.allSatisfy { !$0.rect.isEmpty && canvas.bounds.intersects($0.rect) })

        XCTAssertEqual(canvas.selectedSourceText, selectedSource)
        XCTAssertTrue(canvas.canPerformAction(#selector(CJKCanvas.copy(_:)), withSender: nil))
        canvas.copy(nil)

        // UTF-16 offset 3 is inside 😀. A foreign invalid caret is normalized to its trailing
        // grapheme boundary instead of exposing a half-surrogate position to UITextInteraction.
        canvas.selectedTextRange = CJKTextRange(start: 3, end: 3)
        let safeCaret = try XCTUnwrap(canvas.selectedTextRange as? CJKTextRange)
        XCTAssertEqual(safeCaret.lower.offset, 4)
        XCTAssertEqual(safeCaret.upper.offset, 4)

        canvas.selectedTextRange = CJKTextRange(start: 0, end: selectedLength)
        scrollView.frame.size.width = 360
        scrollView.setNeedsLayout()
        scrollView.layoutIfNeeded()
        let preserved = try XCTUnwrap(canvas.selectedTextRange as? CJKTextRange)
        XCTAssertEqual(preserved.lower.offset, 0)
        XCTAssertEqual(preserved.upper.offset, selectedLength)
    }

    func testClipboardAddsParenthesizedRubyWithoutChangingAccessibilitySource() throws {
        let source = "提椠与您"
        let text = AttributedString("提椠").ruby("tíqiàn")
            + AttributedString("与")
            + AttributedString("您").bopomofo("ㄋㄧㄣˊ")
        let scrollView = CJKTextView([.paragraph(text, indent: .flush)], fontSize: 20)
        scrollView.frame = CGRect(x: 0, y: 0, width: 260, height: 200)
        scrollView.layoutIfNeeded()
        let canvas = try XCTUnwrap(scrollView.subviews.compactMap { $0 as? CJKCanvas }.first)

        canvas.selectedTextRange = CJKTextRange(start: 0, end: (source as NSString).length)
        XCTAssertEqual(canvas.selectedSourceText, source)
        XCTAssertEqual(canvas.accessibilityValue, source)
        XCTAssertEqual(canvas.selectedClipboardText, "提椠（tíqiàn）与您（ㄋㄧㄣˊ）")
    }

    func testNativeAttributedStringLinkUsesEngineGeometryAndOpenURLHook() throws {
        let target = try XCTUnwrap(URL(string: "https://www.w3.org/TR/clreq/"))
        var linked = AttributedString("CLREQ")
        linked.link = target
        let source = "读「CLREQ」。"
        let text = AttributedString("读「") + linked + AttributedString("」。")
        let scrollView = CJKTextView([.paragraph(text, indent: .flush)], fontSize: 20)
        scrollView.frame = CGRect(x: 0, y: 0, width: 260, height: 200)
        scrollView.layoutIfNeeded()
        let canvas = try XCTUnwrap(scrollView.subviews.compactMap { $0 as? CJKCanvas }.first)
        let link = try XCTUnwrap(canvas.linkRectsForDisplay.first)
        let point = CGPoint(x: link.rect.midX, y: link.rect.midY)

        var opened: URL?
        scrollView.onOpenURL = { opened = $0 }
        XCTAssertEqual(link.target, target.absoluteString)
        XCTAssertEqual(canvas.linkTarget(at: point), target.absoluteString)
        XCTAssertTrue(canvas.activateLink(at: point))
        XCTAssertEqual(opened, target)
        XCTAssertEqual(canvas.accessibilityValue, source)
        XCTAssertTrue(canvas.gestureRecognizers?.contains { $0 is UITapGestureRecognizer } == true)
    }
}
#endif
