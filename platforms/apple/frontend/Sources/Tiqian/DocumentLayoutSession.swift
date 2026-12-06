import Foundation
import TiqianCoreText
import TiqianEngine

/// `ViewportFirstDocumentLayout`: lays a document out in document order, one batch of authored blocks
/// at a time, so a host lays out the blocks that reach the visible region first and the remaining
/// blocks in later main-thread slices. A block's placement depends only on the blocks before it, so
/// the laid-out prefix is final: extending the session never moves a block that is already placed,
/// and the complete session equals one whole-document `DocBuilder.layout(width:)` call.
///
/// A session is confined to the thread that drives the typesetter's engines (the host's main
/// thread); it holds no lock.
public final class DocumentLayoutSession {
    private let layout: DocumentLayout
    private let blocks: [AuthoredBlock]
    /// `ViewportFirstBatchSize`: one batch is one authored block per parallel engine, so a batch
    /// fills every engine of `AppleParagraphEngines.layout` once.
    private let batchSize: Int
    private var nextBlock = 0
    private var placed: [PlacedBlock] = []
    private var cursorY: Float = 0
    private var displayLists: [CoreTextDisplayList] = []
    /// The number of batches laid out so far; `layoutNextBatch` increments it for every batch,
    /// including a batch of sections that places no block.
    private var laidOutBatches = 0
    private var cachedDocument: Document?
    /// `laidOutBatches` when `cachedDocument` was built.
    private var cachedDocumentBatches = -1

    init(layout: DocumentLayout, blocks: [AuthoredBlock]) {
        self.layout = layout
        self.blocks = blocks
        batchSize = max(1, layout.typesetter.engines.engines.count)
    }

    /// Whether every authored block is laid out.
    public var isComplete: Bool { nextBlock == blocks.count }

    /// The bottom of the laid-out prefix in document points; the document height once complete.
    public var laidOutHeight: Double { Double(cursorY) }

    /// The laid-out prefix as a drawable document. Its height is `laidOutHeight`, so a host reads the
    /// final content height from it only when `isComplete` is true.
    /// The cached document is current while no batch has been laid out since it was built; a batch
    /// of sections moves `cursorY` without placing a block, so the block count alone cannot tell.
    public var document: Document {
        if let cachedDocument, cachedDocumentBatches == laidOutBatches { return cachedDocument }
        if let cachedDocument {
            let resolved = cachedDocument.resolvedDisplayListPrefix
            if resolved.count > displayLists.count { displayLists = resolved }
        }
        let document = Document(
            blocks: placed,
            width: Double(layout.width),
            height: Double(cursorY),
            renderer: layout.typesetter.renderer,
            displayLists: displayLists,
        )
        cachedDocument = document
        cachedDocumentBatches = laidOutBatches
        return document
    }

    /// Lays out batches until the laid-out prefix reaches `y` (document points) or the document is
    /// complete.
    public func layout(throughY y: Double) {
        while !isComplete, Double(cursorY) < y { layoutNextBatch() }
    }

    /// Lays out the next batch of authored blocks; does nothing once complete.
    public func layoutNextBatch() {
        guard !isComplete else { return }
        let end = min(blocks.count, nextBlock + batchSize)
        let slice = blocks[nextBlock..<end]
        let startY = cursorY
        let (batch, endY) = EngineInvariant.call("DocBuilder.layout") {
            try layout.layout(slice, startY: startY)
        }
        placed += batch
        cursorY = endY
        nextBlock = end
        laidOutBatches += 1
    }

    /// Lays out every remaining block.
    public func complete() {
        while !isComplete { layoutNextBatch() }
    }

    /// Resolves the Core Text display list of every laid-out block that has none yet, so the first
    /// draw after the session completes replays cached lists. Main thread only, like drawing.
    public func prepareDisplayLists() {
        if let cachedDocument {
            let resolved = cachedDocument.resolvedDisplayListPrefix
            if resolved.count > displayLists.count { displayLists = resolved }
        }
        while displayLists.count < placed.count {
            displayLists.append(Document.displayList(for: placed[displayLists.count], renderer: layout.typesetter.renderer))
        }
    }
}
