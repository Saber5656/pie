public protocol ToneOutput: AnyObject {
    @discardableResult func start(volume: Float) -> Bool
    func stop()
    func setVolume(_ volume: Float)
}

public enum HoldSource: Hashable { case hotKey, spaceKey, button }

public final class HoldController {
    public var onChange: (() -> Void)?
    public var isEnabled = true {
        didSet {
            if !isEnabled { stopAll() }
            onChange?()
        }
    }
    public var volume: Float {
        get { storedVolume }
        set {
            storedVolume = newValue.isFinite ? min(1, max(0, newValue)) : 0.15
            output.setVolume(storedVolume)
            onChange?()
        }
    }
    public private(set) var isPlaying = false
    private let output: ToneOutput
    private var storedVolume: Float = 0.15
    private var heldSources: Set<HoldSource> = []

    public init(output: ToneOutput) { self.output = output }

    public func setHeld(_ source: HoldSource, _ held: Bool) {
        if held && isEnabled { heldSources.insert(source) }
        else { heldSources.remove(source) }
        reconcile()
    }

    public func releaseLocalInputs() {
        heldSources.remove(.spaceKey)
        heldSources.remove(.button)
        reconcile()
    }

    public func stopAll() {
        heldSources.removeAll()
        reconcile()
    }

    private func reconcile() {
        let shouldPlay = isEnabled && !heldSources.isEmpty
        guard shouldPlay != isPlaying else { return }
        if shouldPlay {
            isPlaying = output.start(volume: volume)
            if !isPlaying { heldSources.removeAll() }
        } else {
            output.stop()
            isPlaying = false
        }
        onChange?()
    }
}
