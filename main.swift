// KeyboardCleaner — 키보드 청소용 입력 차단 도구
// ⌘ + ⇧ + Enter 로 잠금 / 해제를 전환합니다.

import Cocoa
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate {
    var tap: CFMachPort?
    var statusItem: NSStatusItem!
    var toggleMenuItem: NSMenuItem!
    var hud: NSPanel!
    var trackpadMenuItem: NSMenuItem!
    var hudTitle: NSTextField?

    /// 잠금 시 트랙패드/마우스도 함께 막을지 여부
    var lockTrackpad = true {
        didSet { updateUI() }
    }
    var frozenCursor: CGPoint?

    var locked = false {
        didSet {
            applyCursorFreeze()
            updateUI()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard ensureAccessibility(), startEventTap() else {
            showPermissionAlert()
            NSApp.terminate(nil)
            return
        }
        setupStatusItem()
        setupHUD()
        updateUI()
        if CommandLine.arguments.contains("--keyboard-only") { lockTrackpad = false }
        print("✅ 실행 중. ⌘ + ⇧ + Enter 로 잠금/해제 (트랙패드 잠금: \(lockTrackpad ? "켜짐" : "꺼짐")). 메뉴바 아이콘에서 종료 가능")
    }

    func applicationWillTerminate(_ notification: Notification) {
        CGAssociateMouseAndMouseCursorPosition(1) // 커서 연결 복구
    }

    // MARK: - 권한

    /// 권한이 없을 때 안내. Finder 에서 더블클릭으로 실행하면 터미널 출력이 보이지 않으므로 알림창으로 표시.
    func showPermissionAlert() {
        let bundled = Bundle.main.bundlePath.hasSuffix(".app")
        let target = bundled ? "KeyboardCleaner" : "이 프로그램을 실행한 터미널 앱(예: Terminal, iTerm)"
        let message = """
        시스템 설정 → 개인정보 보호 및 보안 → '손쉬운 사용' 과 '입력 모니터링' 에서 \(target) 을(를) 허용한 뒤 다시 실행하세요.
        """
        print("❌ 키보드 이벤트를 가로챌 권한이 없습니다.\n   " + message)

        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "권한이 필요합니다"
        alert.informativeText = message
        alert.addButton(withTitle: "시스템 설정 열기")
        alert.addButton(withTitle: "닫기")
        if alert.runModal() == .alertFirstButtonReturn,
           let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func ensureAccessibility() -> Bool {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(opts)
    }

    // MARK: - 이벤트 탭

    func startEventTap() -> Bool {
        let NX_SYSDEFINED: UInt64 = 14 // 밝기/볼륨/미디어 키
        var mask: CGEventMask =
            (1 << CGEventType.keyDown.rawValue) |
            (1 << CGEventType.keyUp.rawValue) |
            (1 << CGEventType.flagsChanged.rawValue) |
            (1 << NX_SYSDEFINED)
        for t in AppDelegate.pointerEventTypes { mask |= 1 << t }

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: eventCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }

        self.tap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    /// 트랙패드/마우스 이벤트: 클릭, 이동, 드래그, 스크롤, 제스처(확대/회전/스와이프 등)
    static let pointerEventTypes: [UInt64] = [
        1, 2, 3, 4,         // left/right mouse down/up
        5, 6, 7,            // mouse moved, left/right dragged
        22,                 // scroll wheel
        25, 26, 27,         // other mouse down/up/dragged
        18, 19, 20,         // rotate, begin/end gesture
        29, 30, 31, 32, 34, // gesture, magnify, swipe, smart magnify, pressure
    ]

    /// 잠금 중 커서를 현재 위치에 고정
    func applyCursorFreeze() {
        let freeze = locked && lockTrackpad
        if freeze {
            frozenCursor = CGEvent(source: nil)?.location
        } else {
            frozenCursor = nil
        }
        CGAssociateMouseAndMouseCursorPosition(freeze ? 0 : 1)
    }

    /// 탭 콜백에서 호출. 이벤트를 통과시키면 true, 막으면 false.
    func handle(type: CGEventType, event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return true
        }

        if type == .keyDown || type == .keyUp {
            let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
            let isEnter = keyCode == 36 || keyCode == 76 // Return, 키패드 Enter
            let flags = event.flags
            let isToggleCombo = isEnter
                && flags.contains(.maskCommand)
                && flags.contains(.maskShift)
                && !flags.contains(.maskControl)
                && !flags.contains(.maskAlternate)

            if isToggleCombo {
                if type == .keyDown && event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
                    locked.toggle()
                    NSSound(named: locked ? "Funk" : "Glass")?.play()
                    print(locked ? "🔒 잠금" : "🔓 해제")
                }
                return false // 단축키 자체는 다른 앱으로 전달하지 않음
            }
        }

        if !locked { return true }

        let isPointer = AppDelegate.pointerEventTypes.contains(UInt64(type.rawValue))
        if isPointer && !lockTrackpad { return true }
        if isPointer, let p = frozenCursor, type == .mouseMoved || type == .leftMouseDragged
            || type == .rightMouseDragged || type == .otherMouseDragged {
            CGWarpMouseCursorPosition(p) // 연결 해제가 풀린 경우를 대비해 커서를 되돌림
        }
        return false
    }

    // MARK: - UI

    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        toggleMenuItem = NSMenuItem(title: "", action: #selector(toggleFromMenu), keyEquivalent: "")
        toggleMenuItem.target = self
        menu.addItem(toggleMenuItem)
        trackpadMenuItem = NSMenuItem(title: "트랙패드도 잠그기", action: #selector(toggleTrackpadOption), keyEquivalent: "")
        trackpadMenuItem.target = self
        menu.addItem(trackpadMenuItem)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "종료", action: #selector(quit), keyEquivalent: "")
        quit.target = self
        menu.addItem(quit)
        statusItem.menu = menu
    }

    func setupHUD() {
        let size = NSSize(width: 420, height: 140)
        hud = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                      styleMask: [.borderless, .nonactivatingPanel],
                      backing: .buffered, defer: false)
        hud.level = .screenSaver
        hud.isOpaque = false
        hud.backgroundColor = .clear
        hud.ignoresMouseEvents = true
        hud.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]

        let bg = NSVisualEffectView(frame: NSRect(origin: .zero, size: size))
        bg.material = .hudWindow
        bg.state = .active
        bg.wantsLayer = true
        bg.layer?.cornerRadius = 18

        let title = NSTextField(labelWithString: "")
        hudTitle = title
        title.font = .systemFont(ofSize: 28, weight: .bold)
        let sub = NSTextField(labelWithString: "청소가 끝나면 ⌘ + ⇧ + Enter 로 해제")
        sub.font = .systemFont(ofSize: 15)
        sub.textColor = .secondaryLabelColor

        let stack = NSStackView(views: [title, sub])
        stack.orientation = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        bg.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: bg.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: bg.centerYAnchor),
        ])
        hud.contentView = bg
    }

    func updateUI() {
        statusItem?.button?.title = locked ? "🔒" : "⌨️"
        toggleMenuItem?.title = locked ? "잠금 해제  (⌘⇧↩)" : "키보드 잠금  (⌘⇧↩)"
        trackpadMenuItem?.state = lockTrackpad ? .on : .off
        hudTitle?.stringValue = lockTrackpad ? "🔒 키보드 · 트랙패드 잠김" : "🔒 키보드 잠김"
        guard let hud else { return }
        if locked {
            if let screen = NSScreen.main {
                let f = screen.frame
                hud.setFrameOrigin(NSPoint(x: f.midX - hud.frame.width / 2,
                                           y: f.midY - hud.frame.height / 2))
            }
            hud.orderFrontRegardless()
        } else {
            hud.orderOut(nil)
        }
    }

    @objc func toggleFromMenu() { locked.toggle() }
    @objc func toggleTrackpadOption() { lockTrackpad.toggle() }
    @objc func quit() { NSApp.terminate(nil) }
}

private func eventCallback(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent,
                           refcon: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    guard let refcon else { return Unmanaged.passUnretained(event) }
    let app = Unmanaged<AppDelegate>.fromOpaque(refcon).takeUnretainedValue()
    return app.handle(type: type, event: event) ? Unmanaged.passUnretained(event) : nil
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // Dock 아이콘 없이 메뉴바에만 표시
app.run()
