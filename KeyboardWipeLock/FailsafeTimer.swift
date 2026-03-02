import Foundation

final class FailsafeTimer {
    var onTick: ((TimeInterval) -> Void)?
    var onTimeout: (() -> Void)?

    private var timer: DispatchSourceTimer?
    private var deadline: Date?

    func start(timeout: TimeInterval) {
        stop(notifyTick: false)

        let validTimeout = max(timeout, 1)
        deadline = Date().addingTimeInterval(validTimeout)
        onTick?(validTimeout)

        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + 1, repeating: 1)

        timer.setEventHandler { [weak self] in
            guard let self else { return }
            guard let deadline = self.deadline else {
                self.stop()
                return
            }

            let remaining = max(deadline.timeIntervalSinceNow, 0)
            self.onTick?(remaining)

            if remaining <= 0 {
                self.stop(notifyTick: false)
                self.onTimeout?()
            }
        }

        self.timer = timer
        timer.resume()
    }

    func stop(notifyTick: Bool = true) {
        timer?.cancel()
        timer = nil
        deadline = nil

        if notifyTick {
            onTick?(0)
        }
    }

    deinit {
        stop()
    }
}
