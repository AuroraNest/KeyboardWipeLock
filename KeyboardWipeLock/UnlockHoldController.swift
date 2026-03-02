import AppKit
import Foundation

final class UnlockHoldController {
    var onProgressChanged: ((Double) -> Void)?
    var onHoldCompleted: (() -> Void)?

    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var holdTimer: Timer?

    private var holdStartDate: Date?
    private var holdDuration: TimeInterval = 3
    private var didCompleteCurrentHold = false

    func startListening(holdDuration: TimeInterval = 3) {
        self.holdDuration = max(holdDuration, 0.5)

        if globalMonitor == nil {
            globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp]) { [weak self] event in
                self?.handle(event.type)
            }
        }

        if localMonitor == nil {
            localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp]) { [weak self] event in
                self?.handle(event.type)
                return event
            }
        }

        resetProgress()
    }

    func stopListening() {
        if let monitor = globalMonitor {
            NSEvent.removeMonitor(monitor)
            globalMonitor = nil
        }

        if let monitor = localMonitor {
            NSEvent.removeMonitor(monitor)
            localMonitor = nil
        }

        stopTimer()
        holdStartDate = nil
        didCompleteCurrentHold = false
        resetProgress()
    }

    deinit {
        stopListening()
    }

    private func handle(_ type: NSEvent.EventType) {
        switch type {
        case .leftMouseDown:
            beginHold()
        case .leftMouseUp:
            cancelHold()
        default:
            break
        }
    }

    private func beginHold() {
        guard holdStartDate == nil else { return }
        holdStartDate = Date()
        didCompleteCurrentHold = false

        holdTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            self?.updateProgress()
        }

        if let holdTimer {
            RunLoop.main.add(holdTimer, forMode: .common)
        }

        updateProgress()
    }

    private func cancelHold() {
        holdStartDate = nil
        didCompleteCurrentHold = false
        stopTimer()
        resetProgress()
    }

    private func updateProgress() {
        guard let holdStartDate else {
            resetProgress()
            return
        }

        let elapsed = Date().timeIntervalSince(holdStartDate)
        let progress = min(max(elapsed / holdDuration, 0), 1)
        onProgressChanged?(progress)

        if progress >= 1, !didCompleteCurrentHold {
            didCompleteCurrentHold = true
            onHoldCompleted?()
        }
    }

    private func stopTimer() {
        holdTimer?.invalidate()
        holdTimer = nil
    }

    private func resetProgress() {
        onProgressChanged?(0)
    }
}
