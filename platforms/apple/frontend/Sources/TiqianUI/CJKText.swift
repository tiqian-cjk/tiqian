#if os(macOS)
import SwiftUI
import AppKit
import Tiqian

/// A reusable SwiftUI view that typesets and scrolls a CJK document with the Tiqian engine — the
/// Apple peer of Compose's `CjkText`. Content is native `AttributedString` wrapped in [CJKBlock]s;
/// the view owns a `Typesetter` (from [fontSize]), lowers the blocks, lays out at the current
/// width, and scrolls. It exposes no `Tiqian`-prefixed engine types.
///
public struct CJKText: NSViewRepresentable {
    @Environment(\.openURL) private var openURL
    public let blocks: [CJKBlock]
    public let fontSize: Float

    public init(_ blocks: [CJKBlock], fontSize: Float) {
        self.blocks = blocks
        self.fontSize = fontSize
    }

    public func makeNSView(context: Context) -> CJKTextView {
        let textView = CJKTextView(blocks, fontSize: fontSize)
        textView.onOpenURL = { url in openURL(url) }
        return textView
    }

    public func updateNSView(_ textView: CJKTextView, context: Context) {
        textView.onOpenURL = { url in openURL(url) }
        textView.setContent(blocks, fontSize: fontSize)
    }
}

/// AppKit-native CJK text view. AppKit consumers use this directly; `CJKText` is its SwiftUI
/// adapter. Both Apple platforms expose the same content initializer and update method.
public final class CJKTextView: NSScrollView {
    /// Native embedding hook. SwiftUI's `CJKText` wires this to the environment `OpenURLAction`;
    /// an AppKit host may override it, otherwise links open through `NSWorkspace`.
    public var onOpenURL: ((URL) -> Void)? {
        get { (documentView as? CJKCanvas)?.onOpenURL }
        set { (documentView as? CJKCanvas)?.onOpenURL = newValue }
    }

    public convenience init(_ blocks: [CJKBlock], fontSize: Float) {
        self.init(frame: .zero)
        setContent(blocks, fontSize: fontSize)
    }

    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        initialize()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        initialize()
    }

    private func initialize() {
        hasVerticalScroller = true
        hasHorizontalScroller = false
        autohidesScrollers = true
        drawsBackground = true
        backgroundColor = .textBackgroundColor
        documentView = CJKCanvas()
    }

    public func setContent(_ blocks: [CJKBlock], fontSize: Float) {
        (documentView as? CJKCanvas)?.configure(blocks: blocks, fontSize: fontSize)
    }

}

/// The scroll view's document view. It is **flipped** (top-left origin) so the scroll view shows the
/// first line first; `CoreTextLayoutRenderer` expects a y-up context, so `draw(_:)` flips the
/// CGContext back to y-up before drawing — the two flips cancel.
final class CJKCanvas: NSView, NSUserInterfaceValidations {
    private let padding: CGFloat = 28

    private var blocks: [CJKBlock] = []
    private var fontSize: Float = 18
    private var typesetter = Typesetter(fontSize: 18, cjkFamily: "PingFang SC", latinFamily: "Helvetica Neue")
    private var builder: DocBuilder?        // AttributedString lowered ONCE per (blocks, fontSize)
    /// `ViewportFirstDocumentLayout`: the session for the current column bucket.
    private lazy var progressive: ViewportFirstLayout = {
        let progressive = ViewportFirstLayout()
        progressive.onComplete = { [weak self] in self?.layoutDidComplete() }
        return progressive
    }()
    // Qualified as `Tiqian.Document`: bare `Document` is ambiguous in an Xcode app build where
    // SwiftUI also exports a `Document` symbol (a clean-room build hit "'Document' is ambiguous").
    /// The laid-out prefix; it covers the visible region and grows until the session completes.
    private var document: Tiqian.Document? { progressive.session?.document }
    /// The whole document, finishing the session first (select all, accessibility).
    private var completeDocument: Tiqian.Document? {
        progressive.completeNow()
        return document
    }
    private var laidOutBucket: CGFloat = -1 // grid-column bucket the current document was laid out at
    private var isDrawing = false
    private var selectionRange = NSRange(location: 0, length: 0)
    private var selectionAnchor: Int?
    private var pressedLinkTarget: String?
    private var linkMouseDownPoint: NSPoint?
    var onOpenURL: ((URL) -> Void)?

    override var isFlipped: Bool { true }

    /// Rebuilds the (lowered) engine builder and reflows only when the content or font size actually
    /// changed. On a plain window resize the builder is reused — see `relayout()`.
    func configure(blocks: [CJKBlock], fontSize: Float) {
        var changed = false
        if fontSize != self.fontSize {
            self.fontSize = fontSize
            typesetter = Typesetter(fontSize: fontSize, cjkFamily: "PingFang SC", latinFamily: "Helvetica Neue")
            changed = true
        }
        if blocks != self.blocks {
            self.blocks = blocks
            changed = true
        }
        if changed {
            builder = blocks.isEmpty ? nil : Lowering.builder(blocks, baseSize: fontSize, typesetter: typesetter)
            laidOutBucket = -1 // force a relayout for the new content
            selectionRange = NSRange(location: 0, length: 0)
            selectionAnchor = nil
            pressedLinkTarget = nil
            linkMouseDownPoint = nil
            relayout()
            scrollToTop()
            needsDisplay = true
        }
    }

    override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        // Fires again on reattach / clip change: drop any prior observer first so observers don't
        // accumulate (each would fire a redundant relayout).
        NotificationCenter.default.removeObserver(self, name: NSView.frameDidChangeNotification, object: nil)
        guard let clip = superview as? NSClipView else { return }
        clip.postsFrameChangedNotifications = true
        NotificationCenter.default.addObserver(
            self, selector: #selector(viewportChanged),
            name: NSView.frameDidChangeNotification, object: clip,
        )
        relayout()
    }

    @objc private func viewportChanged() {
        // `LiveResizeImmediateReflow`: every viewport change, including each frame of a live
        // window or split-view drag, reflows at once, as the iOS canvas does in `layoutSubviews`.
        // `relayout()` only calls the engine when the width crosses a whole-character column
        // bucket, and then lays out only through the visible region before returning
        // (`ViewportFirstDocumentLayout`); later blocks follow in main-thread slices.
        if relayout() { needsDisplay = true }
    }

    private var viewportWidth: CGFloat { enclosingScrollView?.contentView.bounds.width ?? bounds.width }
    private var viewportHeight: CGFloat { enclosingScrollView?.contentView.bounds.height ?? bounds.height }

    /// Re-lay-out only when the grid-column *bucket* changes. The engine grids line length to whole
    /// characters (font-size units), so the layout is identical for any width within a bucket — a
    /// live horizontal drag then re-lays-out about once per character-width instead of every pixel
    /// (and height-only resizes / sub-pixel ticks reuse the current document). Returns whether the
    /// visible layout or the view size changed (so the caller only repaints when needed).
    @discardableResult
    private func relayout() -> Bool {
        let em = CGFloat(fontSize)
        let columnWidth = viewportWidth - padding * 2
        guard columnWidth > 0, em > 0, let builder else {
            let changed = progressive.session != nil || frame.size != .zero
            progressive.cancel()
            laidOutBucket = -1
            if frame.size != .zero { setFrameSize(.zero) }
            return changed
        }
        // Grid-column bucket: the engine grids line length to whole characters, so the layout — and
        // thus the content-sized frame — is identical for any width within a bucket. Nothing to do
        // until a whole column is gained/lost, so a within-bucket resize (any direction) is free.
        // A column narrower than one character keeps one column (the engine rejects a zero width),
        // matching the iOS canvas in `sizeThatFits(viewport:)`.
        let bucket = max(1, (columnWidth / em).rounded(.down))
        if bucket == laidOutBucket, progressive.session != nil { return false }
        let gridWidth = bucket * em
        // `ViewportFirstStableScrollExtent`: the same content at a new bucket keeps its previous
        // complete height until the new session completes; new content shows one viewport.
        let keepsExtent = laidOutBucket >= 0
        laidOutBucket = bucket
        let visibleBottom = (enclosingScrollView?.contentView.bounds.maxY ?? viewportHeight) - padding
        let complete = progressive.start(builder.layoutSession(width: Float(gridWidth)), visibleBottom: Double(visibleBottom))
        let contentHeight = complete
            ? (document.map { CGFloat($0.height) } ?? 0) + padding * 2
            : max(viewportHeight, keepsExtent ? frame.height : 0)
        setFrameSize(NSSize(width: gridWidth + padding * 2, height: contentHeight))
        window?.invalidateCursorRects(for: self)
        return true
    }

    /// The session finished: report the exact content height once and refresh link cursors.
    private func layoutDidComplete() {
        guard !isDrawing else {
            // AppKit forbids frame changes inside `draw(_:)`; apply them right after this pass.
            DispatchQueue.main.async { [weak self] in self?.layoutDidComplete() }
            return
        }
        guard let document, progressive.isComplete else { return }
        let contentHeight = CGFloat(document.height) + padding * 2
        if frame.height != contentHeight {
            setFrameSize(NSSize(width: frame.width, height: contentHeight))
        }
        window?.invalidateCursorRects(for: self)
    }

    private func scrollToTop() {
        scroll(NSPoint(x: 0, y: 0)) // flipped: top is y == 0
    }

    override var acceptsFirstResponder: Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .iBeam)
        for link in linkRectsForDisplay {
            addCursorRect(link.rect, cursor: .pointingHand)
        }
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        let point = convert(event.locationInWindow, from: nil)
        guard let document else { return }
        pressedLinkTarget = event.clickCount == 1 && !event.modifierFlags.contains(.shift)
            ? linkTarget(at: point)
            : nil
        linkMouseDownPoint = point

        if event.clickCount >= 2 {
            let hit = selectionOffset(at: point)
            if let word = CJKWordTokenizer.range(
                in: document.text,
                containingUTF16Offset: hit
            ) {
                selectionAnchor = word.location
                setSelection(start: word.location, end: NSMaxRange(word))
                return
            }
            if let word = document.selectionWord(
                x: Double(point.x - padding),
                y: Double(point.y - padding)
            ) {
                selectionAnchor = Int(word.start)
                setSelection(start: Int(word.start), end: Int(word.end))
                return
            }
        }

        let offset = selectionOffset(at: point)
        if event.modifierFlags.contains(.shift), selectionRange.length > 0 {
            selectionAnchor = selectionRange.location
            setSelection(start: selectionRange.location, end: offset)
        } else {
            selectionAnchor = offset
            setSelection(start: offset, end: offset)
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard selectionAnchor != nil else { return }
        autoscroll(with: event)
        let point = convert(event.locationInWindow, from: nil)
        if let down = linkMouseDownPoint, hypot(point.x - down.x, point.y - down.y) > 3 {
            pressedLinkTarget = nil
        }
        setSelection(start: selectionAnchor ?? 0, end: selectionOffset(at: point))
    }

    override func mouseUp(with event: NSEvent) {
        defer {
            selectionAnchor = nil
            pressedLinkTarget = nil
            linkMouseDownPoint = nil
        }
        let point = convert(event.locationInWindow, from: nil)
        guard let target = pressedLinkTarget, linkTarget(at: point) == target else { return }
        openLink(target)
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        menu.addItem(withTitle: "Copy", action: #selector(copy(_:)), keyEquivalent: "c")
        menu.addItem(withTitle: "Select All", action: #selector(selectAll(_:)), keyEquivalent: "a")
        return menu
    }

    @objc func copy(_ sender: Any?) {
        guard let selectedClipboardText, !selectedClipboardText.isEmpty else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(selectedClipboardText, forType: .string)
    }

    @objc override func selectAll(_ sender: Any?) {
        let length = completeDocument?.text.utf16.count ?? 0
        setSelection(start: 0, end: length)
    }

    func validateUserInterfaceItem(_ item: NSValidatedUserInterfaceItem) -> Bool {
        if item.action == #selector(copy(_:)) { return selectionRange.length > 0 }
        if item.action == #selector(selectAll(_:)) {
            // Menu validation runs often; an unfinished session always has text beyond the prefix.
            if !progressive.isComplete { return true }
            let length = document?.text.utf16.count ?? 0
            return length > 0 && selectionRange.length != length
        }
        return false
    }

    /// `SelectionDocumentExtent`: the laid-out prefix when it holds the whole selection, otherwise the
    /// whole document. The prefix is final, so its text and clipboard text for a range inside it equal
    /// the complete document's; a selection that reaches past it (select all, then a width change that
    /// starts a new session) finishes the session first.
    private func document(covering range: NSRange) -> Tiqian.Document? {
        if let document, NSMaxRange(range) <= document.text.utf16.count { return document }
        return completeDocument
    }

    var selectedSourceText: String? {
        guard selectionRange.length > 0, let document = document(covering: selectionRange) else { return nil }
        return document.textInRange(
            start: selectionRange.location,
            end: NSMaxRange(selectionRange)
        )
    }

    var selectedClipboardText: String? {
        guard selectionRange.length > 0, let document = document(covering: selectionRange) else { return nil }
        return document.clipboardTextInRange(
            start: selectionRange.location,
            end: NSMaxRange(selectionRange)
        )
    }

    var selectionRectsForDisplay: [NSRect] {
        guard selectionRange.length > 0, let document else { return [] }
        return document.selectionBoxes(
            start: selectionRange.location,
            end: NSMaxRange(selectionRange)
        ).map { box in
            NSRect(
                x: padding + CGFloat(box.left),
                y: padding + CGFloat(box.top),
                width: CGFloat(box.right - box.left),
                height: CGFloat(box.bottom - box.top)
            )
        }
    }

    var linkRectsForDisplay: [(target: String, rect: NSRect)] {
        document?.linkBoxes().map { box in
            (
                box.target,
                NSRect(
                    x: padding + CGFloat(box.left),
                    y: padding + CGFloat(box.top),
                    width: CGFloat(box.right - box.left),
                    height: CGFloat(box.bottom - box.top)
                )
            )
        } ?? []
    }

    func linkTarget(at point: NSPoint) -> String? {
        progressive.ensureLaidOut(throughY: Double(point.y - padding))
        return document?.linkAt(
            x: Double(point.x - padding),
            y: Double(point.y - padding)
        )
    }

    @discardableResult
    func activateLink(at point: NSPoint) -> Bool {
        guard let target = linkTarget(at: point) else { return false }
        return openLink(target)
    }

    @discardableResult
    private func openLink(_ target: String) -> Bool {
        guard let url = URL(string: target) else { return false }
        if let onOpenURL {
            onOpenURL(url)
        } else {
            NSWorkspace.shared.open(url)
        }
        return true
    }

    func selectionOffset(at point: NSPoint) -> Int {
        progressive.ensureLaidOut(throughY: Double(point.y - padding))
        guard let document else { return 0 }
        return Int(document.selectionOffset(
            x: Double(point.x - padding),
            y: Double(point.y - padding)
        ))
    }

    private func setSelection(start: Int, end: Int) {
        let length = document?.text.utf16.count ?? 0
        let lower = Swift.min(start, end).clamped(to: 0...length)
        let upper = Swift.max(start, end).clamped(to: lower...length)
        let next = NSRange(location: lower, length: upper - lower)
        guard next != selectionRange else { return }
        selectionRange = next
        needsDisplay = true
        NSAccessibility.post(element: self, notification: .selectedTextChanged)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.textBackgroundColor.setFill()
        dirtyRect.fill()

        isDrawing = true
        defer { isDrawing = false }
        progressive.ensureLaidOut(throughY: Double(dirtyRect.maxY - padding))
        guard let document, let ctx = NSGraphicsContext.current?.cgContext else { return }

        NSColor.selectedTextBackgroundColor.setFill()
        selectionRectsForDisplay.forEach { NSBezierPath(rect: $0).fill() }

        ctx.saveGState()
        // Flipped (y-down) view; the renderer expects y-up. Undo the flip so CTFontDrawGlyphs draws
        // upright and `canvasHeight - y` lands where it should.
        ctx.translateBy(x: 0, y: bounds.height)
        ctx.scaleBy(x: 1, y: -1)
        // Base text/decorations inherit this fill color (colored spans override per cluster). Top
        // inset is folded into canvasHeight; left inset is a translate.
        NSColor.textColor.setFill()
        ctx.translateBy(x: padding, y: 0)
        // The view is flipped (y-down), so the dirty rect maps to document coordinates by removing
        // the inset; blocks outside it are skipped.
        document.draw(
            in: ctx,
            canvasHeight: Double(bounds.height) - Double(padding),
            visibleRect: dirtyRect.offsetBy(dx: -padding, dy: -padding),
        )
        ctx.restoreGState()
    }

    // Accessibility (VoiceOver): the canvas only paints glyphs, so expose the document's source text
    // as a static-text value. This is a paragraph-agnostic first version — per-paragraph elements and
    // selection semantics are follow-ups; a reader must at least be able to READ the prose aloud.
    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .staticText }
    override func accessibilityLabel() -> String? { "正文" }
    override func accessibilityValue() -> Any? { completeDocument?.text }

    override func accessibilitySelectedText() -> String? { selectedSourceText }
    override func accessibilitySelectedTextRange() -> NSRange { selectionRange }
    override func setAccessibilitySelectedTextRange(_ range: NSRange) {
        progressive.completeNow()
        setSelection(start: range.location, end: NSMaxRange(range))
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

private extension Int {
    func clamped(to range: ClosedRange<Int>) -> Int {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
#elseif os(iOS)
import SwiftUI
import UIKit
import Tiqian

/// A reusable SwiftUI view that typesets and scrolls a CJK document with the Tiqian engine — the
/// iOS peer of Compose's `CjkText` and the macOS `CJKText`. Content stays native
/// `AttributedString`; this view only owns viewport lifecycle, Core Graphics replay and scrolling.
public struct CJKText: UIViewRepresentable {
    @Environment(\.openURL) private var openURL
    public let blocks: [CJKBlock]
    public let fontSize: Float

    public init(_ blocks: [CJKBlock], fontSize: Float) {
        self.blocks = blocks
        self.fontSize = fontSize
    }

    public func makeUIView(context: Context) -> CJKTextView {
        let textView = CJKTextView(blocks, fontSize: fontSize)
        textView.onOpenURL = { url in openURL(url) }
        return textView
    }

    public func updateUIView(_ textView: CJKTextView, context: Context) {
        textView.onOpenURL = { url in openURL(url) }
        textView.setContent(blocks, fontSize: fontSize)
    }
}

/// UIKit owns scrolling and viewport changes; the canvas owns one width-bucketed engine layout.
/// Both initial presentation and rotation/split-view resizing go through `layoutSubviews`, so the
/// host never has to report its width manually or maintain a second layout model. UIKit consumers
/// use this view directly; `CJKText` is its SwiftUI adapter.
public final class CJKTextView: UIScrollView {
    private let canvas = CJKCanvas()
    private var updatingCanvasFrame = false

    /// Native embedding hook. SwiftUI's `CJKText` wires this to the environment `OpenURLAction`;
    /// a UIKit host may override it, otherwise links open through `UIApplication`.
    public var onOpenURL: ((URL) -> Void)? {
        get { canvas.onOpenURL }
        set { canvas.onOpenURL = newValue }
    }

    public convenience init(_ blocks: [CJKBlock], fontSize: Float) {
        self.init(frame: .zero)
        setContent(blocks, fontSize: fontSize)
    }

    public override init(frame: CGRect) {
        super.init(frame: frame)
        initialize()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        initialize()
    }

    private func initialize() {
        backgroundColor = .systemBackground
        alwaysBounceVertical = true
        showsHorizontalScrollIndicator = false
        keyboardDismissMode = .interactive
        addSubview(canvas)
    }

    public func setContent(_ blocks: [CJKBlock], fontSize: Float) {
        let contentChanged = canvas.configure(blocks: blocks, fontSize: fontSize)
        setNeedsLayout()
        layoutIfNeeded()
        if contentChanged {
            setContentOffset(CGPoint(x: 0, y: -adjustedContentInset.top), animated: false)
        }
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        guard !updatingCanvasFrame else { return }

        // `bounds.maxY` is the visible bottom in content coordinates (bounds origin is the offset).
        let canvasSize = canvas.sizeThatFits(viewport: bounds.size, visibleMaxY: bounds.maxY)
        if canvas.frame.origin != .zero || canvas.frame.size != canvasSize || contentSize != canvasSize {
            updatingCanvasFrame = true
            canvas.frame = CGRect(origin: .zero, size: canvasSize)
            contentSize = canvasSize
            updatingCanvasFrame = false
        }
    }
}

/// The iOS drawing surface. UIKit supplies a y-down graphics context, while the shared renderer
/// consumes a native y-up context; `draw(_:)` normalizes that boundary before replaying the same
/// `Document` used on macOS.
final class CJKCanvas: UIView, UITextInput, UITextInteractionDelegate, UIGestureRecognizerDelegate {
    private let padding: CGFloat = 28

    private var blocks: [CJKBlock] = []
    private var fontSize: Float = 18
    private var typesetter = Typesetter(
        fontSize: 18,
        cjkFamily: "PingFang SC",
        latinFamily: "Helvetica Neue"
    )
    private var builder: DocBuilder?
    /// `ViewportFirstDocumentLayout`: the session for the current column bucket.
    private lazy var progressive: ViewportFirstLayout = {
        let progressive = ViewportFirstLayout()
        progressive.onComplete = { [weak self] in self?.layoutDidComplete(notifiesHost: true) }
        progressive.onExtend = { [weak self] from, to in self?.redrawLaidOut(from: from, to: to) }
        return progressive
    }()
    /// Whether UIKit is filling the layer's backing store (`draw(_:in:)`), as opposed to a host
    /// drawing the canvas into its own context.
    private var isDisplayPass = false
    /// The rect of the `draw(_:)` call in progress, if any.
    private var drawingRect: CGRect?
    /// The laid-out prefix; it covers the visible region and grows until the session completes.
    private var document: Tiqian.Document? { progressive.session?.document }
    private var laidOutBucket: CGFloat = -1
    /// `ViewportFirstStableScrollExtent`: the height reported to the scroll view, set only from a
    /// complete session; nil shows one viewport.
    private var reportedContentHeight: CGFloat?

    // Stored protocol state for the native, non-editable UITextInteraction implemented in
    // CJKTextInput.swift. Geometry still comes exclusively from [document].
    weak var inputDelegate: UITextInputDelegate?
    lazy var tokenizer: UITextInputTokenizer = UITextInputStringTokenizer(textInput: self)
    var textSelectionRange: NSRange? = NSRange(location: 0, length: 0)
    var textInputSource = ""
    var nativeTextInteraction: UITextInteraction?
    var onOpenURL: ((URL) -> Void)?

    /// The whole document, finishing the session first; text input and accessibility read it.
    var selectionDocument: Tiqian.Document? {
        progressive.completeNow()
        return document
    }

    override var accessibilityValue: String? {
        get { selectionDocument.flatMap { $0.text.isEmpty ? nil : $0.text } }
        set { }
    }
    var selectionPadding: CGFloat { padding }

    override init(frame: CGRect) {
        super.init(frame: frame)
        initialize()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        initialize()
    }

    private func initialize() {
        isOpaque = true
        contentMode = .redraw
        backgroundColor = .systemBackground
        isAccessibilityElement = true
        accessibilityTraits = .staticText
        accessibilityLabel = "正文"
        let textInteraction = UITextInteraction(for: .nonEditable)
        textInteraction.textInput = self
        textInteraction.delegate = self
        addInteraction(textInteraction)
        nativeTextInteraction = textInteraction
        let linkTap = UITapGestureRecognizer(target: self, action: #selector(activateLinkGesture(_:)))
        linkTap.cancelsTouchesInView = false
        linkTap.delegate = self
        addGestureRecognizer(linkTap)
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard traitCollection.userInterfaceStyle != previousTraitCollection?.userInterfaceStyle else { return }
        backgroundColor = .systemBackground
        setNeedsDisplay()
    }

    /// Rebuild the lowered builder only when authored content changes. Viewport-only changes
    /// keep the already-lowered builder and only rerun line breaking for a new column bucket.
    @discardableResult
    func configure(blocks: [CJKBlock], fontSize: Float) -> Bool {
        var changed = false
        if fontSize != self.fontSize {
            self.fontSize = fontSize
            typesetter = Typesetter(
                fontSize: fontSize,
                cjkFamily: "PingFang SC",
                latinFamily: "Helvetica Neue"
            )
            changed = true
        }
        if blocks != self.blocks {
            self.blocks = blocks
            changed = true
        }
        if changed {
            builder = blocks.isEmpty
                ? nil
                : Lowering.builder(blocks, baseSize: fontSize, typesetter: typesetter)
            progressive.cancel()
            laidOutBucket = -1
            reportedContentHeight = nil
            textInputDocumentDidChange()
            setNeedsDisplay()
        }
        return changed
    }

    /// Resolve the engine document for [viewport], returning a vertically scrollable canvas size.
    /// Width is quantized exactly like the macOS frontend because Tiqian grids the measure to whole
    /// character columns; height-only UIKit layout passes therefore do not relayout the document.
    /// [visibleMaxY] is the bottom of the visible region in canvas coordinates; the session is laid
    /// out through it before this returns, and the remaining blocks follow in main-thread slices.
    func sizeThatFits(viewport: CGSize, visibleMaxY: CGFloat) -> CGSize {
        let em = CGFloat(fontSize)
        let availableWidth = viewport.width - padding * 2
        guard availableWidth > 0, em > 0, let builder else {
            progressive.cancel()
            laidOutBucket = -1
            reportedContentHeight = nil
            textInputDocumentDidChange()
            return viewport
        }

        let bucket = max(1, (availableWidth / em).rounded(.down))
        let gridWidth = bucket * em
        let visibleBottom = Double(visibleMaxY - padding)
        if bucket != laidOutBucket || progressive.session == nil {
            laidOutBucket = bucket
            if progressive.start(builder.layoutSession(width: Float(gridWidth)), visibleBottom: visibleBottom) {
                // Complete within this layout pass: the size returned below already carries it.
                layoutDidComplete(notifiesHost: false)
            }
            setNeedsDisplay()
        } else {
            // UIKit lays the scroll view out on every scroll; extend the prefix to the new bottom.
            // `redrawLaidOut` repaints the span it adds.
            progressive.ensureLaidOut(throughY: visibleBottom)
        }

        return CGSize(
            width: max(viewport.width, gridWidth + padding * 2),
            height: max(viewport.height, reportedContentHeight ?? 0)
        )
    }

    /// The session finished: record the exact height, publish the text to text input and
    /// accessibility, and let the scroll view pick up the new content size.
    private func layoutDidComplete(notifiesHost: Bool) {
        guard let document, progressive.isComplete else { return }
        reportedContentHeight = CGFloat(document.height) + padding * 2
        textInputDocumentDidChange()
        if notifiesHost { superview?.setNeedsLayout() }
    }

    /// `ViewportFirstDrawExtent`: repaints the document-point span `from..<to` that the session just
    /// laid out, so a span the slices or a scroll add is drawn without waiting for the session to
    /// finish. Inside `draw(_:)` only the part below the rect being drawn is left for the next pass.
    private func redrawLaidOut(from: Double, to: Double) {
        var top = padding + CGFloat(from)
        let bottom = padding + CGFloat(to)
        if let drawingRect { top = max(top, drawingRect.maxY) }
        guard bottom > top else { return }
        setNeedsDisplay(CGRect(x: 0, y: top, width: bounds.width, height: bottom - top))
    }

    override func draw(_ layer: CALayer, in ctx: CGContext) {
        isDisplayPass = true
        defer { isDisplayPass = false }
        super.draw(layer, in: ctx)
    }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.setFillColor(UIColor.systemBackground.cgColor)
        context.fill(rect)
        // `ViewportFirstDrawExtent`: after a column-bucket change the canvas keeps the previous
        // complete height, and `contentMode = .redraw` hands UIKit's display pass the whole canvas, so
        // laying out through `rect.maxY` there would finish the session on the main thread. The
        // display pass lays out through the visible bottom only and leaves the rest blank;
        // `redrawLaidOut` repaints each span as the slices or a scroll lay it out. A host that draws
        // the canvas into its own context (a snapshot) gets the whole rect laid out first.
        let layoutBottom = isDisplayPass
            ? min(rect.maxY, (superview as? UIScrollView)?.bounds.maxY ?? rect.maxY)
            : rect.maxY
        drawingRect = rect
        defer { drawingRect = nil }
        progressive.ensureLaidOut(throughY: Double(layoutBottom - padding))
        guard let document else { return }

        context.saveGState()
        // UIKit's current context is y-down. Restore native Core Graphics y-up coordinates before
        // calling the shared renderer, then fold the top and left insets into its existing contract.
        context.translateBy(x: 0, y: bounds.height)
        context.scaleBy(x: 1, y: -1)
        context.setFillColor(UIColor.label.cgColor)
        context.translateBy(x: padding, y: 0)
        // UIKit's rect is y-down from the view top, so it maps to document coordinates by removing
        // the inset; blocks outside it are skipped.
        document.draw(
            in: context,
            canvasHeight: Double(bounds.height) - Double(padding),
            visibleRect: rect.offsetBy(dx: -padding, dy: -padding),
        )
        context.restoreGState()
    }

    var linkRectsForDisplay: [(target: String, rect: CGRect)] {
        document?.linkBoxes().map { box in
            (
                box.target,
                CGRect(
                    x: padding + CGFloat(box.left),
                    y: padding + CGFloat(box.top),
                    width: CGFloat(box.right - box.left),
                    height: CGFloat(box.bottom - box.top)
                )
            )
        } ?? []
    }

    func linkTarget(at point: CGPoint) -> String? {
        progressive.ensureLaidOut(throughY: Double(point.y - padding))
        return document?.linkAt(
            x: Double(point.x - padding),
            y: Double(point.y - padding)
        )
    }

    @discardableResult
    func activateLink(at point: CGPoint) -> Bool {
        guard let target = linkTarget(at: point), let url = URL(string: target) else { return false }
        if let onOpenURL {
            onOpenURL(url)
        } else {
            UIApplication.shared.open(url)
        }
        return true
    }

    @objc private func activateLinkGesture(_ gesture: UITapGestureRecognizer) {
        guard gesture.state == .ended else { return }
        activateLink(at: gesture.location(in: self))
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldReceive touch: UITouch
    ) -> Bool {
        linkTarget(at: touch.location(in: self)) != nil
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool { true }

}
#endif
