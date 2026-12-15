//
//  AppSettings.swift
//  应用设置：日期/时间格式、农历开关、周起始日等
//

import Foundation
import SwiftUI
import ServiceManagement

final class AppSettings: ObservableObject {

    static let shared = AppSettings()

    // 菜单栏显示
    @Published var showDate: Bool {
        didSet { UserDefaults.standard.set(showDate, forKey: "showDate") }
    }
    @Published var showTime: Bool {
        didSet { UserDefaults.standard.set(showTime, forKey: "showTime") }
    }
    @Published var showSeconds: Bool {
        didSet { UserDefaults.standard.set(showSeconds, forKey: "showSeconds") }
    }
    @Published var use24Hour: Bool {
        didSet { UserDefaults.standard.set(use24Hour, forKey: "use24Hour") }
    }

    // 日期格式（自定义 strftime 风格）
    @Published var dateFormat: String {
        didSet { UserDefaults.standard.set(dateFormat, forKey: "dateFormat") }
    }

    // 农历
    @Published var showLunar: Bool {
        didSet { UserDefaults.standard.set(showLunar, forKey: "showLunar") }
    }
    @Published var showSolarTerm: Bool {
        didSet { UserDefaults.standard.set(showSolarTerm, forKey: "showSolarTerm") }
    }

    // 周起始日（0=周日，1=周一）
    @Published var firstWeekday: Int {
        didSet { UserDefaults.standard.set(firstWeekday, forKey: "firstWeekday") }
    }

    // 菜单栏颜色
    @Published var customColorHex: String? {
        didSet { UserDefaults.standard.set(customColorHex, forKey: "customColorHex") }
    }

    // 开机启动
    @Published var launchAtLogin: Bool {
        didSet {
            UserDefaults.standard.set(launchAtLogin, forKey: "launchAtLogin")
            LaunchAtLoginHelper.setEnabled(launchAtLogin)
        }
    }

    private init() {
        let d = UserDefaults.standard
        showDate = d.object(forKey: "showDate") as? Bool ?? true
        showTime = d.object(forKey: "showTime") as? Bool ?? true
        showSeconds = d.object(forKey: "showSeconds") as? Bool ?? false
        use24Hour = d.object(forKey: "use24Hour") as? Bool ?? true
        dateFormat = d.string(forKey: "dateFormat") ?? "M月d日 EEE"
        showLunar = d.object(forKey: "showLunar") as? Bool ?? true
        showSolarTerm = d.object(forKey: "showSolarTerm") as? Bool ?? true
        firstWeekday = d.object(forKey: "firstWeekday") as? Int ?? 1
        customColorHex = d.string(forKey: "customColorHex")
        launchAtLogin = d.object(forKey: "launchAtLogin") as? Bool ?? false
    }

    /// 生成当前时间格式字符串
    var timeFormat: String {
        if use24Hour {
            return showSeconds ? "HH:mm:ss" : "HH:mm"
        } else {
            return showSeconds ? "h:mm:ss a" : "h:mm a"
        }
    }

    /// 预设的日期格式选项
    static let dateFormatPresets: [(name: String, format: String)] = [
        ("3月15日 周二", "M月d日 EEE"),
        ("2026-03-15", "yyyy-MM-dd"),
        ("2026年3月15日", "yyyy年M月d日"),
        ("03/15/2026", "MM/dd/yyyy"),
        ("2026/03/15", "yyyy/MM/dd"),
        ("15 Mar 2026", "dd MMM yyyy"),
    ]
}

// MARK: - 开机启动辅助

enum LaunchAtLoginHelper {

    /// 当前是否已启用开机启动
    static func isEnabled() -> Bool {
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        } else {
            return false
        }
    }

    /// 设置开机启动
    static func setEnabled(_ enabled: Bool) {
        guard #available(macOS 13.0, *) else { return }
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                }
            }
        } catch {
            // 注册失败时回滚显示状态（比如应用未在 /Applications 中）
            DispatchQueue.main.async {
                AppSettings.shared.launchAtLogin = SMAppService.mainApp.status == .enabled
            }
        }
    }
}
