import Foundation
import TiqianEngine

/// `CoreTextShapingCache`: caches width-independent shaping results across relayouts. A reflow at
/// a new width keeps the same clusters and only re-breaks lines, so the cache turns per-cluster
/// Core Text shaping into a lookup. Width is not part of `ShapingInput`; the key is
/// `ShapingCacheKey`, the fields of `ShapingInput` a shaper reads.
public final class CachingTextShaper: TextShaper {
    public static let defaultMaxEntries = 512

    private let delegate: TextShaper
    private let lock = NSLock()
    private var cache: InsertionOrderedCache<ShapingCacheKey, ShapingResult>

    /// `delegate` must read `input.text` only inside `input.range`, as `CoreTextShaper` does.
    public init(_ delegate: TextShaper, maxEntries: Int = CachingTextShaper.defaultMaxEntries) {
        self.delegate = delegate
        cache = InsertionOrderedCache(maxEntries: maxEntries)
    }

    public func shape(_ input: ShapingInput) throws -> ShapingResult {
        let key = ShapingCacheKey(input)
        if let cached = lock.withLock({ cache.value(for: key) }) { return cached }
        let shaped = try delegate.shape(input)
        lock.withLock { cache.insert(shaped, for: key) }
        return shaped
    }
}

/// `ShapingCacheKey`: the `ShapingInput` fields a shaper reads. The source text is the units inside
/// `range`, not the whole paragraph `text`: the engine shapes one cluster per call, so keying on the
/// paragraph would hash and compare every unit of it on every call.
struct ShapingCacheKey: Hashable {
    let range: TiqianEngine.TextRange
    let source: [UInt16]
    let displayText: [UInt16]
    let style: TextStyle
    let fontDecision: FontDecision
    let openTypeFeatures: [[UInt16]]

    init(_ input: ShapingInput) {
        range = input.range
        source = Array(input.text[Int(input.range.start)..<Int(input.range.end)])
        displayText = input.displayText
        style = input.style
        fontDecision = input.fontDecision
        openTypeFeatures = Array(input.openTypeFeatures)
    }

    static func == (lhs: ShapingCacheKey, rhs: ShapingCacheKey) -> Bool {
        lhs.range == rhs.range && lhs.source == rhs.source && lhs.displayText == rhs.displayText
            && lhs.style == rhs.style && lhs.fontDecision == rhs.fontDecision && lhs.openTypeFeatures == rhs.openTypeFeatures
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(range)
        source.withUnsafeBytes { hasher.combine(bytes: $0) }
        displayText.withUnsafeBytes { hasher.combine(bytes: $0) }
        hasher.combine(style)
        hasher.combine(fontDecision)
        hasher.combine(openTypeFeatures.count)
        for feature in openTypeFeatures {
            feature.withUnsafeBytes { hasher.combine(bytes: $0) }
        }
    }
}

/// `CoreTextMetricsCache`: caches font metrics (face, style and size data) across relayouts.
/// `faceSelectionText` stays in the key so a custom-family fallback cannot reuse another resolved
/// face's metrics.
public final class CachingFontMetricsResolver: FontMetricsResolver {
    public static let defaultMaxEntries = 256

    private let delegate: FontMetricsResolver
    private let lock = NSLock()
    private var cache: InsertionOrderedCache<FontMetricsRequest, RawFontMetrics>

    public init(_ delegate: FontMetricsResolver, maxEntries: Int = CachingFontMetricsResolver.defaultMaxEntries) {
        self.delegate = delegate
        cache = InsertionOrderedCache(maxEntries: maxEntries)
    }

    public func resolve(_ request: FontMetricsRequest) -> RawFontMetrics {
        if let cached = lock.withLock({ cache.value(for: request) }) { return cached }
        let metrics = delegate.resolve(request)
        lock.withLock { cache.insert(metrics, for: request) }
        return metrics
    }
}
