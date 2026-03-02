import AppKit
import SwiftUI

struct MainView: View {
    @ObservedObject var store: LockStateStore

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("键盘擦拭锁")
                .font(.system(size: 30, weight: .bold))

            Text("状态：\(store.isLocked ? "已锁定" : "未锁定")")
                .font(.headline)
                .foregroundStyle(store.isLocked ? Color.red : Color.green)

            Text(store.statusText)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if !store.permissionSnapshot.isReady {
                permissionCard
            }

            if store.isLocked {
                lockInfoCard
            }

            HStack(spacing: 12) {
                Button("开始锁定键盘") {
                    store.lockKeyboard()
                }
                .disabled(!store.canStartLock)

                Button("立即解锁") {
                    store.unlockKeyboardManually()
                }
                .disabled(!store.isLocked)
            }

            Text("说明：锁定后会全局拦截键盘输入；左键按住 3 秒解锁；10 分钟自动解锁。")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(minWidth: 500, minHeight: 380)
        .onAppear {
            store.refreshPermission()
        }
    }

    private var permissionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("权限引导")
                .font(.headline)

            Text(store.permissionGuidance)
                .font(.callout)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Button("检查权限") {
                    store.refreshPermission(requestPrompt: true)
                }

                Button("打开辅助功能设置") {
                    store.openAccessibilitySettings()
                }

                Button("打开输入监控设置") {
                    store.openInputMonitoringSettings()
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(NSColor.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var lockInfoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("解锁方式")
                .font(.headline)

            ProgressView(value: store.holdProgress)
                .progressViewStyle(.linear)

            Text("左键长按进度：\(Int(store.holdProgress * 100))%")
                .font(.callout)

            Text("自动解锁倒计时：\(store.formattedRemainingTime())")
                .font(.callout)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(NSColor.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
