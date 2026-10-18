import AppKit

if CommandLine.arguments.contains("--check-audio") {
    do {
        let tone = try TonePlayer()
        guard tone.start(volume: 0) else { exit(1) }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.03))
        guard tone.isPlaying else { exit(2) }
        tone.stop()
        tone.start(volume: 0)
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.03))
        guard tone.isPlaying else { exit(3) }
        tone.stop()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.03))
        guard !tone.isPlaying else { exit(4) }
        print("Audio output OK: start, rapid restart, key-release stop (muted probe).")
        exit(0)
    } catch {
        fputs("Audio check failed: \(error)\n", stderr)
        exit(5)
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.setActivationPolicy(.regular)
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
}
