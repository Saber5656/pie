import Foundation

public enum ToneWAV {
    /// An original 1 kHz censor tone. Exactly 1,000 cycles make a seamless loop.
    public static func make() -> Data {
        let sampleRate: UInt32 = 48_000
        let dataSize = sampleRate * 2
        var data = Data()
        func append<T: FixedWidthInteger>(_ value: T) {
            var littleEndian = value.littleEndian
            withUnsafeBytes(of: &littleEndian) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8)
        append(UInt32(36) + dataSize)
        data.append(contentsOf: "WAVEfmt ".utf8)
        append(UInt32(16))
        append(UInt16(1)) // PCM
        append(UInt16(1)) // Mono
        append(sampleRate)
        append(sampleRate * 2)
        append(UInt16(2))
        append(UInt16(16))
        data.append(contentsOf: "data".utf8)
        append(dataSize)
        for index in 0..<Int(sampleRate) {
            let phase = 2 * Double.pi * 1_000 * Double(index) / Double(sampleRate)
            append(Int16((sin(phase) * 26_214).rounded()))
        }
        return data
    }
}
