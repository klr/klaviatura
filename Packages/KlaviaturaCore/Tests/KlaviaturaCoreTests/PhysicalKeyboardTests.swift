import CoreGraphics
import Testing

@testable import KlaviaturaCore

struct PhysicalKeyboardTests {
    @Test(arguments: KeyboardShape.allCases)
    func keysFillTheGridWithoutOverlapping(shape: KeyboardShape) {
        let keys = PhysicalKeyboard(shape: shape).keys
        #expect(Set(keys.map(\.keyCode)).count == keys.count)

        for key in keys {
            #expect(key.x >= 0 && key.x + key.width <= PhysicalKeyboard.columns)
            #expect(key.y >= 0 && key.y + key.height <= PhysicalKeyboard.rows)
        }
        for (index, a) in keys.enumerated() {
            for b in keys.dropFirst(index + 1) {
                let overlaps = a.rects.contains { rect in b.rects.contains { rect.intersects($0) } }
                #expect(!overlaps, "\(a.keyCode) overlaps \(b.keyCode)")
            }
        }
    }

    @Test(arguments: KeyboardShape.allCases)
    func rowsReachTheRightEdge(shape: KeyboardShape) {
        let keys = PhysicalKeyboard(shape: shape).keys
        for row in 0..<Int(PhysicalKeyboard.rows) {
            let inRow = keys.filter { $0.y <= Double(row) && Double(row) < $0.y + $0.height }
            #expect(inRow.map { $0.x + $0.width }.max() == PhysicalKeyboard.columns)
        }
    }
}

extension PhysicalKey {
    /// The area the key covers, split in two when it has a notch.
    fileprivate var rects: [CGRect] {
        guard notch > 0 else { return [CGRect(x: x, y: y, width: width, height: height)] }
        return [
            CGRect(x: x, y: y, width: width, height: 1),
            CGRect(x: x + notch, y: y + 1, width: width - notch, height: height - 1),
        ]
    }
}
