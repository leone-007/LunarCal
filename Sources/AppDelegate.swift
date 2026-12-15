//
//  AppDelegate.swift
//  菜单栏应用入口与状态栏管理
//

import AppKit
import SwiftUI

@main
struct LunarCalApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory) // 不显示 Dock 图标
        app.run()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var timer: Timer?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        setupPopover()
        startTimer()
        // 后台刷新订阅（异步，不阻塞启动）
        Task {
            await SubscriptionManager.shared.refreshAll()
        }
    }

    // MARK: - 状态栏

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(togglePopover(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        updateStatusTitle()
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateStatusTitle()
            self?.updateCalendarIfNeeded()
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    private func updateStatusTitle() {
        guard let button = statusItem.button else { return }
        let settings = AppSettings.shared
        let now = Date()

        var parts: [String] = []

        if settings.showDate {
            parts.append(Self.format(now, using: settings.dateFormat))
        }
        if settings.showTime {
            parts.append(Self.format(now, using: settings.timeFormat))
        }

        let text = parts.joined(separator: " ")
        button.title = text.isEmpty ? "📅" : text

        // 自定义颜色
        if let colorHex = settings.customColorHex,
           let color = NSColor(hex: colorHex) {
            button.attributedTitle = NSAttributedString(string: text, attributes: [
                .foregroundColor: color,
                .font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
            ])
        } else {
            button.attributedTitle = NSAttributedString(string: text, attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
            ])
        }
    }

    static func format(_ date: Date, using format: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = format
        return formatter.string(from: date)
    }

    // MARK: - 弹窗

    private func setupPopover() {
        popover = NSPopover()
        popover.behavior = .transient
        // 让弹窗高度自适应内容，避免标题被裁切
        let hosting = NSHostingController(rootView: CalendarPanelView())
        hosting.sizingOptions = .preferredContentSize
        popover.contentViewController = hosting
    }

    @objc private func togglePopover(_ sender: NSStatusBarButton) {
        if popover.isShown {
            closePopover()
        } else {
            showPopover()
        }
    }

    private func showPopover() {
        if let button = statusItem.button {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func closePopover() {
        popover.performClose(nil)
    }

    private func updateCalendarIfNeeded() {
        // 每分钟刷新日历面板的「当前时间」显示（若已打开）
        NotificationCenter.default.post(name: .tickNotification, object: nil)
    }

    // MARK: - 设置窗口

    @objc func openSettings() {
        if settingsWindow == nil {
            let hosting = NSHostingController(rootView: SettingsView())
            settingsWindow = NSWindow(contentViewController: hosting)
            settingsWindow?.title = "农历日历设置"
            settingsWindow?.setContentSize(NSSize(width: 480, height: 560))
            settingsWindow?.styleMask = [.titled, .closable, .miniaturizable]
            settingsWindow?.center()
        }
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - 退出

    @objc func quit() {
        NSApp.terminate(nil)
    }
}

// MARK: - 通知

extension Notification.Name {
    static let tickNotification = Notification.Name("tickNotification")
}

// MARK: - NSColor 扩展

extension NSColor {
    convenience init?(hex: String) {
        var hexStr = hex.trimmingCharacters(in: .whitespaces)
        if hexStr.hasPrefix("#") { hexStr.removeFirst() }
        guard hexStr.count == 6, let value = UInt32(hexStr, radix: 16) else { return nil }
        self.init(
            red: CGFloat((value >> 16) & 0xff) / 255.0,
            green: CGFloat((value >> 8) & 0xff) / 255.0,
            blue: CGFloat(value & 0xff) / 255.0,
            alpha: 1.0
        )
    }
}
