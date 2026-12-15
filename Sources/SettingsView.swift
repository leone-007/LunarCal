//
//  SettingsView.swift
//  设置界面
//

import SwiftUI

struct SettingsView: View {

    @ObservedObject var settings = AppSettings.shared
    @ObservedObject var subscriptionManager = SubscriptionManager.shared
    @State private var customFormat: String = ""
    @State private var selectedPreset: String = ""
    @State private var newURL: String = ""
    @State private var newName: String = ""
    @State private var isRefreshing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    menuBarSection
                    Divider()
                    dateFormatSection
                    Divider()
                    lunarSection
                    Divider()
                    calendarSection
                    Divider()
                    subscriptionSection
                    Divider()
                    generalSection
                }
                .padding(20)
            }
        }
        .frame(width: 480, height: 560)
        .onAppear {
            customFormat = settings.dateFormat
        }
    }

    // MARK: - 菜单栏显示

    private var menuBarSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("菜单栏显示")

            Toggle("显示日期", isOn: $settings.showDate)
            Toggle("显示时间", isOn: $settings.showTime)
            Toggle("显示秒", isOn: $settings.showSeconds)

            Picker("时间制式", selection: $settings.use24Hour) {
                Text("24 小时制").tag(true)
                Text("12 小时制").tag(false)
            }
            .pickerStyle(.segmented)

            HStack {
                Text("文字颜色")
                Spacer()
                ColorPicker("", selection: Binding(
                    get: {
                        if let hex = settings.customColorHex, let c = NSColor(hex: hex) {
                            return Color(c)
                        }
                        return Color.primary
                    },
                    set: { newColor in
                        let ns = NSColor(newColor)
                        settings.customColorHex = ns.hexString
                    }
                ))
                Button("默认") {
                    settings.customColorHex = nil
                }
                .font(.caption)
            }
        }
    }

    // MARK: - 日期格式

    private var dateFormatSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("日期格式")

            ForEach(AppSettings.dateFormatPresets, id: \.format) { preset in
                HStack {
                    Button {
                        settings.dateFormat = preset.format
                        customFormat = preset.format
                    } label: {
                        HStack {
                            Image(systemName: settings.dateFormat == preset.format ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(settings.dateFormat == preset.format ? .accentColor : .secondary)
                            Text(AppDelegate.format(Date(), using: preset.format))
                                .foregroundColor(.primary)
                        }
                    }
                    .buttonStyle(.borderless)
                    Spacer()
                }
            }

            HStack {
                Text("自定义 (strftime)")
                Spacer()
            }
            TextField("如 yyyy-MM-dd EEEE", text: $customFormat)
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    settings.dateFormat = customFormat
                }
        }
    }

    // MARK: - 农历

    private var lunarSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("农历")

            Toggle("显示农历", isOn: $settings.showLunar)
            Toggle("显示节气/节日", isOn: $settings.showSolarTerm)
        }
    }

    // MARK: - 日历

    private var calendarSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("日历")

            Picker("一周起始日", selection: $settings.firstWeekday) {
                Text("周一").tag(1)
                Text("周日").tag(0)
            }
            .pickerStyle(.segmented)
        }
    }

    // MARK: - 日历订阅

    private var subscriptionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionTitle("日历订阅")
                Spacer()
                Button(action: refreshSubscriptions) {
                    if isRefreshing {
                        ProgressView().controlSize(.small)
                    } else {
                        Label("刷新", systemImage: "arrow.clockwise")
                    }
                }
                .buttonStyle(.borderless)
                .font(.caption)
                .disabled(isRefreshing)
            }

            // 已订阅列表
            if subscriptionManager.subscriptions.isEmpty {
                Text("暂无订阅，可添加下方推荐的中国节假日日历。")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                ForEach(subscriptionManager.subscriptions) { sub in
                    HStack {
                        Toggle("", isOn: Binding(
                            get: { sub.enabled },
                            set: { newVal in
                                if let idx = subscriptionManager.subscriptions.firstIndex(where: { $0.url == sub.url }) {
                                    subscriptionManager.subscriptions[idx].enabled = newVal
                                }
                            }
                        ))
                        .toggleStyle(.switch)
                        .labelsHidden()

                        VStack(alignment: .leading, spacing: 1) {
                            Text(sub.name)
                                .font(.body)
                                .lineLimit(1)
                            Text(sub.url)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }

                        Spacer()

                        Button(role: .destructive) {
                            subscriptionManager.removeSubscription(sub)
                        } label: {
                            Image(systemName: "trash")
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }

            Divider()

            // 推荐订阅源
            Text("推荐：中国节假日排班日历")
                .font(.caption.weight(.semibold))
                .foregroundColor(.secondary)

            ForEach(PresetSubscriptions.presets, id: \.url) { preset in
                let alreadyAdded = subscriptionManager.subscriptions.contains { $0.url == preset.url }
                HStack {
                    Text(preset.name)
                        .font(.caption)
                        .lineLimit(1)
                    Spacer()
                    Button(alreadyAdded ? "已添加" : "添加") {
                        if !alreadyAdded {
                            subscriptionManager.addSubscription(url: preset.url, name: preset.name)
                            Task { await subscriptionManager.refresh(subscription: CalendarSubscription(url: preset.url, name: preset.name)) }
                        }
                    }
                    .buttonStyle(.borderless)
                    .font(.caption)
                    .foregroundColor(alreadyAdded ? .secondary : .accentColor)
                    .disabled(alreadyAdded)
                }
            }

            Divider()

            // 自定义订阅
            Text("自定义订阅")
                .font(.caption.weight(.semibold))
                .foregroundColor(.secondary)

            TextField("日历名称（可选）", text: $newName)
                .textFieldStyle(.roundedBorder)
            TextField("ICS 订阅地址（https://…）", text: $newURL)
                .textFieldStyle(.roundedBorder)
                .onSubmit { addCustomSubscription() }

            Button("添加订阅") {
                addCustomSubscription()
            }
            .buttonStyle(.borderedProminent)
            .disabled(newURL.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private func addCustomSubscription() {
        let url = newURL.trimmingCharacters(in: .whitespaces)
        let name = newName.trimmingCharacters(in: .whitespaces)
        guard !url.isEmpty else { return }
        subscriptionManager.addSubscription(url: url, name: name)
        let sub = CalendarSubscription(url: url, name: name.isEmpty ? url : name)
        Task { await subscriptionManager.refresh(subscription: sub) }
        newURL = ""
        newName = ""
    }

    private func refreshSubscriptions() {
        isRefreshing = true
        Task {
            await subscriptionManager.refreshAll()
            await MainActor.run { isRefreshing = false }
        }
    }

    // MARK: - 通用

    private var generalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("通用")

            Toggle("开机自动启动", isOn: $settings.launchAtLogin)

            Text("启用后，登录 macOS 时自动在菜单栏显示日历。")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.headline)
    }
}

// MARK: - NSColor → hex

extension NSColor {
    var hexString: String? {
        guard let rgb = usingColorSpace(.sRGB) else { return nil }
        let r = Int(round(rgb.redComponent * 255))
        let g = Int(round(rgb.greenComponent * 255))
        let b = Int(round(rgb.blueComponent * 255))
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
