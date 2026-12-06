import XCTest
@testable import TiqianUI
import Tiqian

#if os(macOS)
import AppKit

@MainActor
final class CJKMacViewTests: XCTestCase {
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

    func testAppKitSelectionUsesDocumentGeometryAndPreservesSource() throws {
        let source = "提椠中文排版。Second line for selection."
        let scrollView = CJKTextView([.paragraph(AttributedString(source))], fontSize: 20)
        scrollView.frame = NSRect(x: 0, y: 0, width: 260, height: 220)
        scrollView.layoutSubtreeIfNeeded()
        let canvas = try XCTUnwrap(scrollView.documentView as? CJKCanvas)

        canvas.selectAll(nil)
        XCTAssertEqual(canvas.selectedSourceText, source)
        XCTAssertEqual(canvas.accessibilitySelectedText(), source)
        XCTAssertEqual(canvas.accessibilitySelectedTextRange(), NSRange(location: 0, length: (source as NSString).length))

        let rects = canvas.selectionRectsForDisplay
        XCTAssertFalse(rects.isEmpty)
        XCTAssertTrue(rects.allSatisfy { !$0.isEmpty && canvas.bounds.intersects($0) })
        let first = try XCTUnwrap(rects.first)
        let hit = canvas.selectionOffset(at: NSPoint(x: first.minX + 3, y: first.midY))
        XCTAssertTrue((0...1).contains(hit))

        XCTAssertTrue(canvas.validateUserInterfaceItem(ValidationItem(action: #selector(CJKCanvas.copy(_:)))))
        XCTAssertFalse(canvas.validateUserInterfaceItem(ValidationItem(action: #selector(CJKCanvas.selectAll(_:)))))
        canvas.setAccessibilitySelectedTextRange(NSRange(location: 0, length: 2))
        XCTAssertEqual(canvas.selectedSourceText, "提椠")
        XCTAssertTrue(canvas.validateUserInterfaceItem(ValidationItem(action: #selector(CJKCanvas.copy(_:)))))
        let menuEvent = try XCTUnwrap(NSEvent.mouseEvent(
            with: .rightMouseDown,
            location: .zero,
            modifierFlags: [],
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            eventNumber: 0,
            clickCount: 1,
            pressure: 0
        ))
        XCTAssertEqual(canvas.menu(for: menuEvent)?.items.map(\.action), [#selector(CJKCanvas.copy(_:)), #selector(CJKCanvas.selectAll(_:))])

        scrollView.setFrameSize(NSSize(width: 360, height: 220))
        scrollView.layoutSubtreeIfNeeded()
        XCTAssertEqual(canvas.selectedSourceText, "提椠", "width-only reflow must preserve source offsets")
    }

    func testClipboardAddsParenthesizedRubyWithoutChangingAccessibilitySource() throws {
        let source = "提椠与您"
        let text = AttributedString("提椠").ruby("tíqiàn")
            + AttributedString("与")
            + AttributedString("您").bopomofo("ㄋㄧㄣˊ")
        let scrollView = CJKTextView([.paragraph(text, indent: .flush)], fontSize: 20)
        scrollView.frame = NSRect(x: 0, y: 0, width: 260, height: 200)
        scrollView.layoutSubtreeIfNeeded()
        let canvas = try XCTUnwrap(scrollView.documentView as? CJKCanvas)

        canvas.selectAll(nil)
        XCTAssertEqual(canvas.selectedSourceText, source)
        XCTAssertEqual(canvas.accessibilitySelectedText(), source)
        XCTAssertEqual(canvas.selectedClipboardText, "提椠（tíqiàn）与您（ㄋㄧㄣˊ）")
    }

    func testNativeAttributedStringLinkUsesEngineGeometryAndOpenURLHook() throws {
        let target = try XCTUnwrap(URL(string: "https://www.w3.org/TR/clreq/"))
        var linked = AttributedString("CLREQ")
        linked.link = target
        let source = "读「CLREQ」。"
        let text = AttributedString("读「") + linked + AttributedString("」。")
        let scrollView = CJKTextView([.paragraph(text, indent: .flush)], fontSize: 20)
        scrollView.frame = NSRect(x: 0, y: 0, width: 260, height: 200)
        scrollView.layoutSubtreeIfNeeded()
        let canvas = try XCTUnwrap(scrollView.documentView as? CJKCanvas)
        let link = try XCTUnwrap(canvas.linkRectsForDisplay.first)
        let point = NSPoint(x: link.rect.midX, y: link.rect.midY)

        var opened: URL?
        scrollView.onOpenURL = { opened = $0 }
        XCTAssertEqual(link.target, target.absoluteString)
        XCTAssertEqual(canvas.linkTarget(at: point), target.absoluteString)
        XCTAssertTrue(canvas.activateLink(at: point))
        XCTAssertEqual(opened, target)
        canvas.selectAll(nil)
        XCTAssertEqual(canvas.selectedSourceText, source)
    }

    private static let longBlocks: [CJKBlock] = (0..<60).map { index in
        .paragraph(AttributedString("第\(index + 1)段：" + String(repeating: "中文正文用于验证可视区域优先排版。", count: 6)))
    }

    private static func exactCanvasHeight(_ blocks: [CJKBlock], fontSize: Float, columnWidth: CGFloat) -> CGFloat {
        let typesetter = Typesetter(fontSize: fontSize, cjkFamily: "PingFang SC", latinFamily: "Helvetica Neue")
        let gridWidth = (columnWidth / CGFloat(fontSize)).rounded(.down) * CGFloat(fontSize)
        let document = Lowering.builder(blocks, baseSize: fontSize, typesetter: typesetter).layout(width: Float(gridWidth))
        return CGFloat(document.height) + 28 * 2
    }

    /// `ViewportFirstStableScrollExtent`: a long document first shows one viewport and then reports
    /// its exact height once, after the remaining blocks are laid out in main-thread slices.
    func testLongDocumentReportsOneExactScrollExtent() throws {
        let scrollView = CJKTextView(Self.longBlocks, fontSize: 20)
        let canvas = try XCTUnwrap(scrollView.documentView as? CJKCanvas)
        var heights: [CGFloat] = []
        let observer = NotificationCenter.default.addObserver(
            forName: NSView.frameDidChangeNotification, object: canvas, queue: nil,
        ) { _ in MainActor.assumeIsolated { heights.append(canvas.frame.height) } }
        defer { NotificationCenter.default.removeObserver(observer) }
        scrollView.frame = NSRect(x: 0, y: 0, width: 400, height: 300)
        scrollView.layoutSubtreeIfNeeded()

        let viewportHeight = scrollView.contentView.bounds.height
        XCTAssertEqual(canvas.frame.height, viewportHeight)
        let exact = Self.exactCanvasHeight(Self.longBlocks, fontSize: 20, columnWidth: scrollView.contentView.bounds.width - 28 * 2)
        XCTAssertGreaterThan(exact, viewportHeight * 3)

        let deadline = Date().addingTimeInterval(20)
        while canvas.frame.height != exact, Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
        }
        XCTAssertEqual(canvas.frame.height, exact)
        let distinctInOrder = heights.filter { $0 > 0 }.reduce(into: [CGFloat]()) { out, height in
            if out.last != height { out.append(height) }
        }
        XCTAssertEqual(distinctInOrder, [viewportHeight, exact])
    }

    /// Select all before the slices finish completes the session synchronously.
    func testSelectAllBeforeCompletionSelectsTheWholeDocument() throws {
        let scrollView = CJKTextView(Self.longBlocks, fontSize: 20)
        scrollView.frame = NSRect(x: 0, y: 0, width: 400, height: 300)
        scrollView.layoutSubtreeIfNeeded()
        let canvas = try XCTUnwrap(scrollView.documentView as? CJKCanvas)
        XCTAssertEqual(canvas.frame.height, scrollView.contentView.bounds.height)

        canvas.selectAll(nil)
        let source = Self.longBlocks.map { block -> String in
            guard case let .paragraph(text, _) = block.kind else { return "" }
            return String(text.characters)
        }.joined(separator: "\n")
        XCTAssertEqual(canvas.selectedSourceText, source)
        XCTAssertEqual(canvas.accessibilityValue() as? String, source)
        XCTAssertEqual(
            canvas.frame.height,
            Self.exactCanvasHeight(Self.longBlocks, fontSize: 20, columnWidth: scrollView.contentView.bounds.width - 28 * 2),
        )
    }

    /// A width change after select all starts a new session that covers only the visible region;
    /// copy and accessibility still read the whole selection.
    func testSelectionTextAfterWidthChangeCoversTheWholeDocument() throws {
        let scrollView = CJKTextView(Self.longBlocks, fontSize: 20)
        scrollView.frame = NSRect(x: 0, y: 0, width: 400, height: 300)
        scrollView.layoutSubtreeIfNeeded()
        let canvas = try XCTUnwrap(scrollView.documentView as? CJKCanvas)
        canvas.selectAll(nil)
        let source = Self.longBlocks.map { block -> String in
            guard case let .paragraph(text, _) = block.kind else { return "" }
            return String(text.characters)
        }.joined(separator: "\n")

        scrollView.setFrameSize(NSSize(width: 300, height: 300))
        scrollView.layoutSubtreeIfNeeded()
        XCTAssertEqual(canvas.accessibilitySelectedText(), source)
        XCTAssertEqual(canvas.selectedClipboardText, source)
    }

    /// `SelectionDocumentExtent`: a selection inside the laid-out prefix reads the prefix and leaves
    /// the new session to its slices.
    func testSelectionInsideTheLaidOutPrefixDoesNotFinishTheSession() throws {
        let scrollView = CJKTextView(Self.longBlocks, fontSize: 20)
        scrollView.frame = NSRect(x: 0, y: 0, width: 400, height: 300)
        scrollView.layoutSubtreeIfNeeded()
        let canvas = try XCTUnwrap(scrollView.documentView as? CJKCanvas)
        canvas.setAccessibilitySelectedTextRange(NSRange(location: 0, length: 2))
        let wide = canvas.frame.height
        XCTAssertNotEqual(
            wide,
            Self.exactCanvasHeight(Self.longBlocks, fontSize: 20, columnWidth: 300 - 28 * 2),
        )

        scrollView.setFrameSize(NSSize(width: 300, height: 300))
        scrollView.layoutSubtreeIfNeeded()
        XCTAssertEqual(canvas.frame.height, wide)
        XCTAssertEqual(canvas.selectedSourceText, "第1")
        XCTAssertEqual(canvas.selectedClipboardText, "第1")
        XCTAssertEqual(canvas.frame.height, wide, "a selection inside the prefix must not finish the session")
    }

    /// A column narrower than one character keeps one grid column, as the iOS canvas does; the engine
    /// rejects a zero `maxWidth`.
    func testColumnNarrowerThanOneCharacterKeepsOneGridColumn() throws {
        let scrollView = CJKTextView([.paragraph(AttributedString("提椠中文排版。"))], fontSize: 20)
        scrollView.frame = NSRect(x: 0, y: 0, width: 60, height: 220)
        scrollView.layoutSubtreeIfNeeded()
        let canvas = try XCTUnwrap(scrollView.documentView as? CJKCanvas)
        XCTAssertEqual(canvas.frame.width, 20 + 28 * 2)
        XCTAssertGreaterThan(canvas.frame.height, 28 * 2)
    }
}

private final class ValidationItem: NSObject, NSValidatedUserInterfaceItem {
    let action: Selector?
    let tag = 0

    init(action: Selector) {
        self.action = action
    }
}
#endif
