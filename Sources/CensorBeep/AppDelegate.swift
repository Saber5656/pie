import AppKit
import BeepCore

private final class HoldButton: NSButton {
    var onHold: ((Bool) -> Void)?
    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        onHold?(true)
        defer { onHold?(false) }
        super.mouseDown(with: event)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var window: NSWindow!
    private var statusItem: NSStatusItem!
    private var tone: TonePlayer!
    private var controller: HoldController!
    private let hotKey = GlobalHotKey()
    private var keyMonitor: Any?
    private var workspaceObservers: [NSObjectProtocol] = []
    private let status = NSTextField(labelWithString: "待機中")
    private let shortcutHint = NSTextField(labelWithString: "スライドを前面にしたまま使えます")
    private let volumeLabel = NSTextField(labelWithString: "15%")
    private var holdButton: HoldButton!
    private var enabledButton: NSButton!
    private var menuToggle: NSMenuItem!
    private var hotKeyStatus: OSStatus = 0
    private var audioFailed = false
    private let diagnostics = CommandLine.arguments.contains("--diagnostics")

    func applicationDidFinishLaunching(_ notification: Notification) {
        do { tone = try TonePlayer() }
        catch {
            let alert = NSAlert()
            alert.messageText = "音声出力を準備できませんでした"
            alert.informativeText = "Macのサウンド出力先を確認して、アプリを開き直してください。"
            alert.runModal()
            NSApp.terminate(nil)
            return
        }
        controller = HoldController(output: tone)
        tone.onFailure = { [weak self] in self?.audioFailed = true }
        controller.onChange = { [weak self] in self?.refresh() }
        hotKey.onChange = { [weak self] pressed in
            guard let self else { return }
            self.log(pressed ? "hotkey-down" : "hotkey-up")
            self.controller.setHeld(.hotKey, pressed)
        }
        buildMenu()
        buildWindow()
        hotKeyStatus = hotKey.register()
        log("hotkey-registration=\(hotKeyStatus)")
        installLocalKeys()
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            let token = NSWorkspace.shared.notificationCenter.addObserver(
                forName: name, object: nil, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.controller.stopAll()
                    self?.tone.stopImmediately()
                }
            }
            workspaceObservers.append(token)
        }
        refresh()
        showWindow()
    }

    private func buildMenu() {
        let main = NSMenu()
        let appMenu = NSMenu()
        let quitItem = appMenu.addItem(withTitle: "ピー音スイッチを終了", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        let root = NSMenuItem()
        root.submenu = appMenu
        main.addItem(root)
        NSApp.mainMenu = main

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.toolTip = "ピー音スイッチ — ⌃⌥Bを押している間だけ鳴ります"
        let menu = NSMenu()
        menu.addItem(withTitle: "ピー音スイッチを表示", action: #selector(showWindow), keyEquivalent: "")
        menuToggle = menu.addItem(withTitle: "有効", action: #selector(toggleFromMenu), keyEquivalent: "")
        menu.addItem(withTitle: "音を止める", action: #selector(stopSound), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "終了", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        statusItem.menu = menu
    }

    private func buildWindow() {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 480, height: 530),
            styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        window.title = "ピー音スイッチ"
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.center()

        let title = label("ピー音スイッチ", size: 27, weight: .bold)
        let subtitle = label("その瞬間だけ、音にもモザイク。", size: 13)
        subtitle.textColor = .secondaryLabelColor
        let heading = stack([title, subtitle], spacing: 5)
        let keys = label("⌃  ⌥  B", size: 34, weight: .semibold)
        keys.font = .monospacedSystemFont(ofSize: 34, weight: .semibold)
        shortcutHint.font = .systemFont(ofSize: 12)
        shortcutHint.textColor = .secondaryLabelColor
        shortcutHint.alignment = .center
        shortcutHint.maximumNumberOfLines = 2
        shortcutHint.preferredMaxLayoutWidth = 400
        shortcutHint.lineBreakMode = .byWordWrapping
        let shortcut = stack([keys, shortcutHint], spacing: 6)

        status.font = .systemFont(ofSize: 18, weight: .semibold)
        status.setAccessibilityIdentifier("playback-status")
        holdButton = HoldButton(title: "押している間だけ鳴らす", target: nil, action: nil)
        holdButton.bezelStyle = .rounded
        holdButton.controlSize = .large
        holdButton.font = .systemFont(ofSize: 16, weight: .semibold)
        holdButton.setAccessibilityIdentifier("hold-to-beep")
        holdButton.onHold = { [weak self] held in self?.controller.setHeld(.button, held) }
        holdButton.widthAnchor.constraint(equalToConstant: 310).isActive = true
        holdButton.heightAnchor.constraint(equalToConstant: 48).isActive = true

        let slider = NSSlider(value: 15, minValue: 0, maxValue: 100,
            target: self, action: #selector(changeVolume(_:)))
        slider.setAccessibilityLabel("ピー音の音量")
        slider.widthAnchor.constraint(equalToConstant: 210).isActive = true
        volumeLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        volumeLabel.widthAnchor.constraint(equalToConstant: 40).isActive = true
        let volume = NSStackView(views: [label("音量", size: 13), slider, volumeLabel])
        volume.orientation = .horizontal
        volume.spacing = 12
        volume.alignment = .centerY

        enabledButton = NSButton(checkboxWithTitle: "ピー音を有効にする",
                                 target: self, action: #selector(toggleEnabled))
        enabledButton.state = .on
        let hint = label("この画面ではスペースキーでも鳴らせます。\n閉じたあともメニューバーから使えます。", size: 12)
        hint.textColor = .secondaryLabelColor
        hint.alignment = .center
        hint.maximumNumberOfLines = 2

        let root = stack([heading, shortcut, status, holdButton, volume, enabledButton, hint], spacing: 19)
        root.translatesAutoresizingMaskIntoConstraints = false
        let content = window.contentView!
        content.addSubview(root)
        NSLayoutConstraint.activate([
            root.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            root.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            root.leadingAnchor.constraint(greaterThanOrEqualTo: content.leadingAnchor, constant: 24),
            root.trailingAnchor.constraint(lessThanOrEqualTo: content.trailingAnchor, constant: -24),
            root.topAnchor.constraint(greaterThanOrEqualTo: content.topAnchor, constant: 24),
            root.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor, constant: -24),
        ])
    }

    private func label(_ text: String, size: CGFloat, weight: NSFont.Weight = .regular) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = .systemFont(ofSize: size, weight: weight)
        field.alignment = .center
        return field
    }

    private func stack(_ views: [NSView], spacing: CGFloat) -> NSStackView {
        let result = NSStackView(views: views)
        result.orientation = .vertical
        result.alignment = .centerX
        result.spacing = spacing
        return result
    }

    private func installLocalKeys() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in
            guard let self, self.window.isKeyWindow else { return event }
            if event.keyCode == 53, event.type == .keyDown {
                self.controller.stopAll()
                return nil
            }
            guard event.keyCode == 49 else { return event }
            let modifiers = event.modifierFlags.intersection([.command, .control, .option])
            if event.type == .keyUp {
                self.controller.setHeld(.spaceKey, false)
                return nil
            }
            guard modifiers.isEmpty else { return event }
            self.controller.setHeld(.spaceKey, true)
            return nil
        }
    }

    private func refresh() {
        guard controller != nil, statusItem != nil else { return }
        if controller.isPlaying { audioFailed = false }
        status.stringValue = audioFailed ? "音声出力を確認してください" :
            controller.isPlaying ? "ピーーーーー" : controller.isEnabled ? "待機中" : "一時停止中"
        status.textColor = controller.isPlaying ? .systemOrange : .secondaryLabelColor
        holdButton?.isEnabled = controller.isEnabled
        enabledButton?.state = controller.isEnabled ? .on : .off
        volumeLabel.stringValue = "\(Int((controller.volume * 100).rounded()))%"
        menuToggle.state = controller.isEnabled ? .on : .off
        let symbol = controller.isPlaying ? "speaker.wave.3.fill" :
            controller.isEnabled ? "speaker.wave.2" : "speaker.slash"
        statusItem.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "ピー音スイッチ")
        shortcutHint.stringValue = hotKeyStatus == 0 ? "スライドを前面にしたまま使えます" :
            "ショートカットを登録できませんでした。画面のボタンは使えます。"
        log("playing=\(controller.isPlaying)")
    }

    private func setEnabled(_ enabled: Bool) {
        controller.isEnabled = enabled
        if enabled { hotKeyStatus = hotKey.register() }
        else { hotKey.unregister() }
        refresh()
    }

    @objc private func changeVolume(_ slider: NSSlider) { controller.volume = slider.floatValue / 100 }
    @objc private func toggleEnabled() { setEnabled(enabledButton.state == .on) }
    @objc private func toggleFromMenu() { setEnabled(!controller.isEnabled) }
    @objc private func stopSound() { controller.stopAll() }
    @objc private func quit() { NSApp.terminate(nil) }
    @objc private func showWindow() {
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func applicationDidResignActive(_ notification: Notification) { controller?.releaseLocalInputs() }
    func windowDidResignKey(_ notification: Notification) { controller?.releaseLocalInputs() }
    func windowWillClose(_ notification: Notification) { controller?.stopAll() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }
    func applicationWillTerminate(_ notification: Notification) {
        controller?.stopAll()
        tone?.stopImmediately()
        hotKey.unregister()
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        for token in workspaceObservers { NSWorkspace.shared.notificationCenter.removeObserver(token) }
    }

    private func log(_ message: String) {
        if diagnostics { print(message); fflush(stdout) }
    }
}
