import Foundation
import BeepCore

final class ToneWAVTests {
    func testToneIsOneSecondOfMonoPCMWithExact1000HzCycles() {
        let data = ToneWAV.make()
        XCTAssertEqual(String(data: data[0..<4], encoding: .ascii), "RIFF")
        XCTAssertEqual(String(data: data[8..<12], encoding: .ascii), "WAVE")
        XCTAssertEqual(data.count, 44 + 48_000 * 2)
        let samples = stride(from: 44, to: data.count, by: 2).map { index in
            Int16(bitPattern: UInt16(data[index]) | UInt16(data[index + 1]) << 8)
        }
        XCTAssertEqual(samples[0], 0)
        XCTAssertLessThanOrEqual(samples.map { abs(Int($0)) }.max()!, 26_214)
        let risingCrossings = (1..<samples.count).filter {
            samples[$0 - 1] <= 0 && samples[$0] > 0
        }.count
        XCTAssertEqual(risingCrossings, 1_000)
        XCTAssertLessThan(abs(samples.reduce(0.0) { $0 + Double($1) } / 48_000), 1)
        // The loop boundary is exactly one normal sample step, without a discontinuity.
        XCTAssertLessThanOrEqual(abs(Int(samples[1]) + Int(samples[samples.count - 1])), 1)
    }
}
