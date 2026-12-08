import TiqianEngine
import XCTest
@testable import TiqianCoreText

/// `ShapingCacheKey`: `CachingTextShaper` keys a call on the units inside its range, so two
/// paragraphs that share a cluster at the same offsets share one entry, and a different cluster at
/// the same range misses.
final class ShapingCachesTests: XCTestCase {
    private final class CountingShaper: TextShaper {
        var calls = 0
        let delegate = CoreTextShaper()

        func shape(_ input: ShapingInput) throws -> ShapingResult {
            calls += 1
            return try delegate.shape(input)
        }
    }

    func testKeyReadsTheRangeNotTheWholeParagraph() throws {
        let counting = CountingShaper()
        let shaper = CachingTextShaper(counting)
        let first = try shaper.shape(input("中文排版", range: 0..<2))
        let samePrefix = try shaper.shape(input("中文段落", range: 0..<2))
        XCTAssertEqual(counting.calls, 1)
        XCTAssertEqual(first.clusters[0].advance, samePrefix.clusters[0].advance)

        _ = try shaper.shape(input("英文排版", range: 0..<2))
        _ = try shaper.shape(input("中文排版", range: 2..<4))
        XCTAssertEqual(counting.calls, 3)
    }

    private func input(_ text: String, range: Range<Int32>) throws -> ShapingInput {
        let units = text.engineText
        let textRange = try TextRange(range.lowerBound, range.upperBound)
        let key = "test-cjk".engineText
        return ShapingInput(
            units,
            textRange,
            TextStyle(BoringArray(), 16),
            FontDecision(textRange, FontCandidate(key, key, .cjkText), .cjkText, "test".engineText),
        )
    }
}
