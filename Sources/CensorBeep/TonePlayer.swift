import AVFoundation
import BeepCore

final class TonePlayer: ToneOutput {
    private let player: AVAudioPlayer
    private var pendingStop: DispatchWorkItem?
    private var generation = 0
    var onFailure: (() -> Void)?
    var isPlaying: Bool { player.isPlaying }

    init() throws {
        player = try AVAudioPlayer(data: ToneWAV.make())
        player.numberOfLoops = -1
        player.volume = 0
        guard player.prepareToPlay() else {
            throw NSError(domain: "CensorBeep.Audio", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "音声出力を準備できませんでした。"])
        }
    }

    @discardableResult
    func start(volume: Float) -> Bool {
        generation += 1
        pendingStop?.cancel()
        pendingStop = nil
        player.currentTime = 0
        player.volume = 0
        guard player.play() else { onFailure?(); return false }
        player.setVolume(volume, fadeDuration: 0.005)
        return true
    }

    func stop() {
        generation += 1
        let expected = generation
        player.setVolume(0, fadeDuration: 0.005)
        let stop = DispatchWorkItem { [weak self] in
            guard let self, self.generation == expected else { return }
            self.player.stop()
            self.pendingStop = nil
        }
        pendingStop?.cancel()
        pendingStop = stop
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.008, execute: stop)
    }

    func setVolume(_ volume: Float) {
        // A slider movement after key release must not undo the fade to silence.
        guard pendingStop == nil, player.isPlaying else { return }
        player.setVolume(volume, fadeDuration: 0.005)
    }

    func stopImmediately() {
        generation += 1
        pendingStop?.cancel()
        pendingStop = nil
        player.volume = 0
        player.stop()
    }
}
