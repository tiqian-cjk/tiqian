import TiqianCoreText
import TiqianEngine
import XCTest
@testable import Tiqian

/// `ViewportFirstDocumentLayout`: a session laid out in batches places every block exactly where
/// one whole-document `DocumentLayout` pass places it.
final class DocumentLayoutSessionTests: XCTestCase {
    private func longDocument(_ typesetter: Typesetter) -> DocBuilder {
        let builder = typesetter.documentBuilder()
        builder.flushParagraph(ParagraphContent().text("可视区域优先排版"))
        for index in 0..<24 {
            builder.paragraph(ParagraphContent().text("第\(index + 1)段：提椠按文档顺序逐批排版，先覆盖可视区域，其余段落在主线程分片中补齐。"))
            if index % 6 == 5 {
                builder.section()
                builder.numberedList([
                    ParagraphContent().text("列表正文第一条，长度足以换行，用来检查标号列与正文列的对齐。"),
                    ParagraphContent().text("第二条。"),
                ])
                builder.quote(ParagraphContent().text("引文段落整体缩进两字。"))
            }
        }
        return builder
    }

    func testBatchedSessionPlacesBlocksAsOneWholeDocumentPass() throws {
        let typesetter = Typesetter(fontSize: 18)
        let builder = longDocument(typesetter)
        let width: Float = 18 * 20
        let whole = try DocumentLayout(typesetter: typesetter, width: width).layout(builder.blocks[...], startY: 0)

        let session = builder.layoutSession(width: width)
        session.layout(throughY: 200)
        XCTAssertFalse(session.isComplete)
        XCTAssertGreaterThanOrEqual(session.laidOutHeight, 200)
        let prefix = session.document
        XCTAssertLessThan(prefix.blockCount, whole.placed.count)
        session.complete()
        let document = session.document

        XCTAssertEqual(document.height, Double(whole.endY))
        XCTAssertEqual(document.blockCount, whole.placed.count)
        for (actual, expected) in zip(document.blocks, whole.placed) {
            XCTAssertEqual(actual.x, expected.x)
            XCTAssertEqual(actual.yTop, expected.yTop)
            XCTAssertEqual(actual.result.size.height, expected.result.size.height)
            XCTAssertEqual(
                actual.result.lines.map { [$0.range.start, $0.range.end] },
                expected.result.lines.map { [$0.range.start, $0.range.end] },
            )
        }
        // The prefix document is a prefix of the complete one: same source text, same placements.
        XCTAssertTrue(document.text.hasPrefix(prefix.text))
        XCTAssertEqual(DocBuilderLayoutReference.height(builder, width: width), document.height)
    }

    /// A last batch that holds only a section places no block; the session's document must still
    /// report the height that includes the section gap.
    func testSectionOnlyBatchUpdatesTheDocumentHeight() throws {
        let typesetter = Typesetter(fontSize: 18)
        let builder = typesetter.documentBuilder()
        for index in 0..<typesetter.engines.engines.count {
            builder.paragraph(ParagraphContent().text("第\(index + 1)段正文。"))
        }
        builder.section()
        let width: Float = 18 * 20
        let whole = try DocumentLayout(typesetter: typesetter, width: width).layout(builder.blocks[...], startY: 0)

        let session = builder.layoutSession(width: width)
        session.layoutNextBatch()
        XCTAssertFalse(session.isComplete)
        let prefix = session.document
        session.layoutNextBatch()
        XCTAssertTrue(session.isComplete)

        XCTAssertEqual(session.document.blockCount, prefix.blockCount)
        XCTAssertEqual(session.document.height, Double(whole.endY))
        XCTAssertGreaterThan(session.document.height, prefix.height)
    }
}

/// The public whole-document entry point, which completes one session.
private enum DocBuilderLayoutReference {
    static func height(_ builder: DocBuilder, width: Float) -> Double { builder.layout(width: width).height }
}
