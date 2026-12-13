import XCTest
@testable import YdsCore

final class StemPreviewTests: XCTestCase {
    func testShortStemIsKeptWhole() {
        XCTAssertEqual(MistakeVaultItem.makeStemPreview(from: "Short stem."), "Short stem.")
    }

    func testLongStemIsCutAtWordBoundaryWithEllipsis() {
        let stem = String(repeating: "cerebral blood flow ", count: 12)
        let preview = MistakeVaultItem.makeStemPreview(from: stem)
        XCTAssertTrue(preview.hasSuffix("…"))
        XCTAssertLessThanOrEqual(preview.count, 136)
        let words = Set(stem.split(separator: " ").map(String.init))
        let previewWords = preview.dropLast().split(separator: " ").map(String.init)
        XCTAssertTrue(previewWords.allSatisfy { words.contains($0) }, "kelime ortasından kesilmemeli")
    }

    func testNewlinesAreFlattened() {
        let preview = MistakeVaultItem.makeStemPreview(from: "Passage line one.\n\nQuestion: Choose (1).")
        XCTAssertFalse(preview.contains("\n"))
        XCTAssertEqual(preview, "Passage line one. Question: Choose (1).")
    }
}
