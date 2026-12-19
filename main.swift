// KeyboardCleaner — 키보드 청소용 입력 차단 도구
// ⌘ + ⇧ + Enter 로 잠금 / 해제를 전환합니다.

import Cocoa
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate {
    var tap: CFMachPort?
    var statusItem: NSStatusItem!
    var toggleMenuItem: NSMenuItem!
    var hud: NSPanel!

    var locked = false {
        didSet { updateUI() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard ensureAccessibility(), startEventTap() else {
            print("""
            ❌ 키보드 이벤트를 가로챌 권한이 없습니다.
               시스템 설정 → 개인정보 보호 및 보안 → '손쉬운 사용' 과 '입력 모니터링' 에서
               이 프로그램을 실행한 앱(예: Terminal, iTerm)을 허용한 뒤 다시 실행하세요.
            """)
            NSApp.terminate(nil)
            return
        }
        setupStatusItem()
        setupHUD()
        updateUI()
        print("✅ 실행 중. ⌘ + ⇧ + Enter 로 키보드 잠금/해제. (메뉴바 아이콘에서 종료 가능)")
    }

    // MARK: - 권한

    func ensureAccessibility() -> Bool {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(opts)
    }

    // MARK: - 이벤트 탭

    func startEventTap() -> Bool {
        let NX_SYSDEFINED: UInt64 = 14 // 밝기/볼륨/미디어 키
        let mask: CGEventMask =
            (1 << CGEventType.keyDown.rawValue) |
            (1 << CGEventType.keyUp.rawValue) |
            (1 << CGEventType.flagsChanged.rawValue) |
            (1 << NX_SYSDEFINED)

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

        return !locked
    }

    // MARK: - UI

    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        toggleMenuItem = NSMenuItem(title: "", action: #selector(toggleFromMenu), keyEquivalent: "")
        toggleMenuItem.target = self
        menu.addItem(toggleMenuItem)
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

        let title = NSTextField(labelWithString: "🔒 키보드 잠김")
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
