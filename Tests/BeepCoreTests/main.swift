import Foundation

// Standalone checks also run on Macs with only Command Line Tools (without XCTest).
var failures = 0
var checks = 0

func XCTAssertTrue(_ value: Bool, file: StaticString = #filePath, line: UInt = #line) {
    checks += 1
    if !value { failures += 1; print("FAIL \(file):\(line): expected true") }
}

func XCTAssertFalse(_ value: Bool, file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertTrue(!value, file: file, line: line)
}

func XCTAssertEqual<T: Equatable>(_ lhs: T, _ rhs: T, file: StaticString = #filePath, line: UInt = #line) {
    checks += 1
    if lhs != rhs { failures += 1; print("FAIL \(file):\(line): \(lhs) != \(rhs)") }
}

func XCTAssertLessThan<T: Comparable>(_ lhs: T, _ rhs: T, file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertTrue(lhs < rhs, file: file, line: line)
}

func XCTAssertLessThanOrEqual<T: Comparable>(_ lhs: T, _ rhs: T, file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertTrue(lhs <= rhs, file: file, line: line)
}

let hold = HoldControllerTests()
hold.testSoundOnlyRunsBetweenPressAndRelease()
hold.testKeyRepeatDoesNotRestartTone()
hold.testOverlappingInputsKeepPlayingUntilLastRelease()
hold.testLosingFocusReleasesLocalInputsButKeepsGlobalHotKey()
hold.testDisableImmediatelyStopsAndRequiresFreshPress()
hold.testStopClearsEveryInputAndVolumeIsClamped()
hold.testPlaybackFailureDoesNotClaimSoundIsPlaying()
ToneWAVTests().testToneIsOneSecondOfMonoPCMWithExact1000HzCycles()
print("\(checks) checks, \(failures) failures")
exit(failures == 0 ? EXIT_SUCCESS : EXIT_FAILURE)
