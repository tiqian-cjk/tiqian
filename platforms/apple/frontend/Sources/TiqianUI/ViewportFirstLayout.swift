import Foundation
import Tiqian

/// `ViewportFirstDocumentLayout` driver shared by the macOS and iOS canvases. The canvas lays the
/// visible region out synchronously through `start`; the driver then extends the same session in
/// main-thread slices of about `sliceBudget` (the 8 ms frame slice of the Web
/// `ParagraphAtomicRelayoutCommit`, ADR 0039) and calls `onComplete` once every block is laid out.
///
/// `ViewportFirstStableScrollExtent`: the canvas reports a content height to its scroll view only
/// from a complete session. Before that it keeps the previous complete height (same content, new
/// column bucket) or the viewport height (new content), so the scroller length changes once, to
/// the exact value.
///
/// Every consumer that needs the whole document (select all, copy, accessibility value, UIKit text
/// input) calls `completeNow()` first, which finishes the session synchronously.
@MainActor
final class ViewportFirstLayout {
    static let sliceBudget: TimeInterval = 0.008

    private(set) var session: DocumentLayoutSession?
    private var generation = 0
    /// Called on the main thread when the current session becomes complete, either from a slice or
    /// from `completeNow()`.
    var onComplete: (() -> Void)?
    /// Called on the main thread with the document-point span `from..<to` that `ensureLaidOut`,
    /// a slice or `completeNow()` added to the laid-out prefix, before `onComplete`. The iOS canvas
    /// redraws that span; `start` reports nothing because the caller redraws a new session whole.
    var onExtend: ((_ from: Double, _ to: Double) -> Void)?

    var isComplete: Bool { session?.isComplete ?? true }

    /// Replaces the session, lays it out through `visibleBottom` (document points) and schedules
    /// the remaining blocks. Returns whether the session is already complete; `onComplete` is not
    /// called for a session that completes here.
    @discardableResult
    func start(_ next: DocumentLayoutSession, visibleBottom: Double) -> Bool {
        generation += 1
        session = next
        next.layout(throughY: visibleBottom)
        if next.isComplete { return true }
        schedule(generation)
        return false
    }

    /// Drops the session and any scheduled slice.
    func cancel() {
        generation += 1
        session = nil
    }

    /// Lays the session out through `y` (document points), for drawing or hit testing a region the
    /// slices have not reached yet.
    func ensureLaidOut(throughY y: Double) {
        guard let session, !session.isComplete, session.laidOutHeight < y else { return }
        let from = session.laidOutHeight
        session.layout(throughY: y)
        reportExtension(session, from: from)
        if session.isComplete { finish() }
    }

    /// Finishes the session synchronously.
    func completeNow() {
        guard let session, !session.isComplete else { return }
        let from = session.laidOutHeight
        session.complete()
        reportExtension(session, from: from)
        finish()
    }

    private func schedule(_ token: Int) {
        DispatchQueue.main.async { [weak self] in self?.slice(token) }
    }

    private func slice(_ token: Int) {
        guard token == generation, let session, !session.isComplete else { return }
        let deadline = Date().addingTimeInterval(Self.sliceBudget)
        let from = session.laidOutHeight
        repeat {
            session.layoutNextBatch()
            session.prepareDisplayLists()
        } while !session.isComplete && Date() < deadline
        reportExtension(session, from: from)
        if session.isComplete {
            finish()
        } else {
            schedule(token)
        }
    }

    private func reportExtension(_ session: DocumentLayoutSession, from: Double) {
        let to = session.laidOutHeight
        if to > from { onExtend?(from, to) }
    }

    private func finish() {
        generation += 1
        onComplete?()
    }
}
