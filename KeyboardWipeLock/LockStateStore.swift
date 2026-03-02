import Combine
import Foundation

final class LockStateStore: ObservableObject {
    @Published private(set) var isLocked = false
    @Published private(set) var holdProgress: Double = 0
    @Published private(set) var autoUnlockRemaining: TimeInterval = 0
    @Published private(set) var permissionSnapshot = PermissionHelper.snapshot()
    @Published private(set) var statusText = "准备就绪"

    private let eventTapManager: EventTapManager
    private let unlockHoldController: UnlockHoldController
    private let failsafeTimer: FailsafeTimer

    init(
        eventTapManager: EventTapManager = EventTapManager(),
        unlockHoldController: UnlockHoldController = UnlockHoldController(),
        failsafeTimer: FailsafeTimer = FailsafeTimer()
    ) {
        self.eventTapManager = eventTapManager
        self.unlockHoldController = unlockHoldController
        self.failsafeTimer = failsafeTimer

        bindModules()
        refreshPermission()
    }

    var canStartLock: Bool {
        !isLocked
    }

    var permissionGuidance: String {
        PermissionHelper.guidanceText(for: permissionSnapshot)
    }

    func refreshPermission(requestPrompt: Bool = false) {
        if requestPrompt {
            PermissionHelper.requestAccessibilityPrompt()
        }

        permissionSnapshot = PermissionHelper.snapshot()

        if permissionSnapshot.isReady {
            if !isLocked {
                statusText = "权限已就绪，可开始锁定。"
            }
        } else {
            statusText = "权限未完整授权，请先按提示授权。"
        }
    }

    func lockKeyboard() {
        guard !isLocked else { return }
        refreshPermission(requestPrompt: true)
        guard permissionSnapshot.isReady else { return }

        guard eventTapManager.start() else {
            statusText = "无法开启键盘拦截，请确认输入监控权限后重试。"
            return
        }

        isLocked = true
        holdProgress = 0
        statusText = "键盘已锁定。左键按住 3 秒可解锁。"

        unlockHoldController.startListening(holdDuration: 3)
        failsafeTimer.start(timeout: 10 * 60)
    }

    func unlockKeyboardManually() {
        unlock(reason: "已手动解锁。")
    }

    func openAccessibilitySettings() {
        PermissionHelper.openAccessibilitySettings()
    }

    func openInputMonitoringSettings() {
        PermissionHelper.openInputMonitoringSettings()
    }

    func formattedRemainingTime() -> String {
        let totalSeconds = Int(autoUnlockRemaining.rounded(.up))
        let minutes = max(totalSeconds, 0) / 60
        let seconds = max(totalSeconds, 0) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private func bindModules() {
        eventTapManager.shouldBlockKeyEvents = { [weak self] in
            self?.isLocked == true
        }
        eventTapManager.onTapDisabled = { [weak self] in
            DispatchQueue.main.async {
                self?.unlock(reason: "事件拦截失效，已自动解锁。")
            }
        }

        unlockHoldController.onProgressChanged = { [weak self] progress in
            DispatchQueue.main.async {
                self?.holdProgress = progress
            }
        }

        unlockHoldController.onHoldCompleted = { [weak self] in
            DispatchQueue.main.async {
                self?.unlock(reason: "已通过左键长按 3 秒解锁。")
            }
        }

        failsafeTimer.onTick = { [weak self] remaining in
            DispatchQueue.main.async {
                self?.autoUnlockRemaining = remaining
            }
        }

        failsafeTimer.onTimeout = { [weak self] in
            DispatchQueue.main.async {
                self?.unlock(reason: "已到 10 分钟上限，自动解锁。")
            }
        }
    }

    private func unlock(reason: String) {
        guard isLocked else { return }

        isLocked = false
        holdProgress = 0
        autoUnlockRemaining = 0

        unlockHoldController.stopListening()
        failsafeTimer.stop(notifyTick: false)
        eventTapManager.stop()

        statusText = reason
    }
}
