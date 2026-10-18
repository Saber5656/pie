import BeepCore

private final class SoundSpy: ToneOutput {
    var starts: [Float] = []
    var stops = 0
    var volumes: [Float] = []
    var canPlay = true
    func start(volume: Float) -> Bool { starts.append(volume); return canPlay }
    func stop() { stops += 1 }
    func setVolume(_ volume: Float) { volumes.append(volume) }
}

final class HoldControllerTests {
    func testSoundOnlyRunsBetweenPressAndRelease() {
        let sound = SoundSpy()
        let controller = HoldController(output: sound)
        controller.setHeld(.hotKey, true)
        XCTAssertTrue(controller.isPlaying)
        XCTAssertEqual(sound.starts, [0.15])
        controller.setHeld(.hotKey, false)
        XCTAssertFalse(controller.isPlaying)
        XCTAssertEqual(sound.stops, 1)
    }

    func testKeyRepeatDoesNotRestartTone() {
        let sound = SoundSpy()
        let controller = HoldController(output: sound)
        controller.setHeld(.hotKey, true)
        controller.setHeld(.hotKey, true)
        controller.setHeld(.hotKey, true)
        XCTAssertEqual(sound.starts.count, 1)
    }

    func testOverlappingInputsKeepPlayingUntilLastRelease() {
        let sound = SoundSpy()
        let controller = HoldController(output: sound)
        controller.setHeld(.hotKey, true)
        controller.setHeld(.button, true)
        controller.setHeld(.hotKey, false)
        XCTAssertTrue(controller.isPlaying)
        controller.setHeld(.button, false)
        XCTAssertFalse(controller.isPlaying)
        XCTAssertEqual(sound.starts.count, 1)
        XCTAssertEqual(sound.stops, 1)
    }

    func testLosingFocusReleasesLocalInputsButKeepsGlobalHotKey() {
        let sound = SoundSpy()
        let controller = HoldController(output: sound)
        controller.setHeld(.spaceKey, true)
        controller.releaseLocalInputs()
        XCTAssertFalse(controller.isPlaying)
        controller.setHeld(.hotKey, true)
        controller.setHeld(.button, true)
        controller.releaseLocalInputs()
        XCTAssertTrue(controller.isPlaying)
        controller.setHeld(.hotKey, false)
        XCTAssertFalse(controller.isPlaying)
    }

    func testDisableImmediatelyStopsAndRequiresFreshPress() {
        let sound = SoundSpy()
        let controller = HoldController(output: sound)
        controller.setHeld(.hotKey, true)
        controller.isEnabled = false
        XCTAssertFalse(controller.isPlaying)
        controller.setHeld(.hotKey, true)
        XCTAssertFalse(controller.isPlaying)
        controller.isEnabled = true
        XCTAssertFalse(controller.isPlaying)
        controller.setHeld(.hotKey, false)
        controller.setHeld(.hotKey, true)
        XCTAssertTrue(controller.isPlaying)
        XCTAssertEqual(sound.starts.count, 2)
    }

    func testStopClearsEveryInputAndVolumeIsClamped() {
        let sound = SoundSpy()
        let controller = HoldController(output: sound)
        controller.volume = 2
        XCTAssertEqual(controller.volume, 1)
        controller.volume = -1
        XCTAssertEqual(controller.volume, 0)
        controller.setHeld(.button, true)
        controller.setHeld(.spaceKey, true)
        controller.stopAll()
        XCTAssertFalse(controller.isPlaying)
        XCTAssertEqual(sound.stops, 1)
        controller.setHeld(.button, false)
        XCTAssertEqual(sound.stops, 1)
    }

    func testPlaybackFailureDoesNotClaimSoundIsPlaying() {
        let sound = SoundSpy()
        sound.canPlay = false
        let controller = HoldController(output: sound)
        controller.setHeld(.hotKey, true)
        XCTAssertFalse(controller.isPlaying)
        sound.canPlay = true
        controller.setHeld(.hotKey, true)
        XCTAssertTrue(controller.isPlaying)
    }
}
