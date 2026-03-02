import AppKit
import ApplicationServices
import Foundation

enum PermissionHelper {
    struct Snapshot {
        let accessibilityTrusted: Bool
        let eventTapAvailable: Bool

        var isReady: Bool {
            accessibilityTrusted && eventTapAvailable
        }
    }

    static func snapshot() -> Snapshot {
        Snapshot(
            accessibilityTrusted: AXIsProcessTrusted(),
            eventTapAvailable: canCreateKeyboardEventTap()
        )
    }

    static func requestAccessibilityPrompt() {
        let key = kAXTrustedCheckOptionPrompt as String
        let options = [key: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func openAccessibilitySettings() {
        openSettingsURL("x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    }

    static func openInputMonitoringSettings() {
        openSettingsURL("x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")
    }

    static func guidanceText(for snapshot: Snapshot) -> String {
        if snapshot.isReady {
            return "权限已就绪，可以开始锁定键盘。"
        }

        var lines: [String] = ["需要以下权限后才能全局拦截键盘："]

        if !snapshot.accessibilityTrusted {
            lines.append("1. 辅助功能：允许本应用控制电脑")
        }

        if !snapshot.eventTapAvailable {
            lines.append("2. 输入监控：允许本应用监听键盘事件")
        }

        lines.append("授权后请返回本窗口点击“检查权限”。")
        return lines.joined(separator: "\n")
    }

    private static func openSettingsURL(_ value: String) {
        guard let url = URL(string: value) else { return }
        NSWorkspace.shared.open(url)
    }

    private static func canCreateKeyboardEventTap() -> Bool {
        let mask = CGEventMask(1) << CGEventType.keyDown.rawValue
        let callback: CGEventTapCallBack = { _, _, event, _ in
            Unmanaged.passUnretained(event)
        }

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: nil
        ) else {
            return false
        }

        CFMachPortInvalidate(tap)
        return true
    }
}
