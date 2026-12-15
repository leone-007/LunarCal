//
//  CalendarSubscription.swift
//  日历订阅模型：订阅源 + 日程事件
//

import Foundation

/// 一条订阅
struct CalendarSubscription: Identifiable, Codable, Equatable {
    var id: String { url }
    let url: String
    let name: String
    var enabled: Bool = true

    static func == (lhs: CalendarSubscription, rhs: CalendarSubscription) -> Bool {
        lhs.url == rhs.url
    }
}

/// 一个日程事件
struct CalendarEvent: Identifiable {
    let id = UUID()
    let summary: String        // 标题，如「春节」
    let startDate: Date
    let endDate: Date          // 全天事件的结束日（不含）
    let isAllDay: Bool

    /// 事件类型（根据 summary 判断）
    enum EventKind {
        case holiday      // 放假
        case workday      // 补班（周末调休上班）
        case normal       // 其他
    }

    var kind: EventKind {
        if summary.contains("补班") || summary.contains("调休") || summary.contains("上班") {
            return .workday
        }
        if summary.contains("假期") || summary.contains("放假") || summary.contains("休息") {
            return .holiday
        }
        return .normal
    }

    /// 是否覆盖某一天（判断该「天」与事件时间区间 [startDate, endDate) 是否有重叠）
    func contains(day: Date, calendar: Calendar) -> Bool {
        let dayStart = calendar.startOfDay(for: day)
        let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart)!

        // 事件的实际起止时间（全天事件用整天，定时事件用具体时刻）
        let start: Date
        let end: Date
        if isAllDay {
            start = calendar.startOfDay(for: startDate)
            end = calendar.startOfDay(for: endDate)
        } else {
            start = startDate
            end = endDate
        }

        // 区间重叠判断：dayEnd > start && dayStart < end
        return dayEnd > start && dayStart < end
    }
}

/// 订阅管理器：负责订阅列表持久化、ICS 拉取与解析
final class SubscriptionManager: ObservableObject {

    static let shared = SubscriptionManager()

    @Published var subscriptions: [CalendarSubscription] {
        didSet { save() }
    }

    /// 缓存：url -> [事件]
    @Published private(set) var eventsByURL: [String: [CalendarEvent]] = [:]

    private let storageKey = "calendarSubscriptions"
    private let cacheDirName = "CalendarCache"

    private init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([CalendarSubscription].self, from: data) {
            subscriptions = decoded
        } else {
            subscriptions = []
        }
    }

    // MARK: - 持久化

    private func save() {
        if let data = try? JSONEncoder().encode(subscriptions) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    // MARK: - 订阅管理

    func addSubscription(url: String, name: String) {
        guard !url.isEmpty else { return }
        let sub = CalendarSubscription(url: url, name: name.isEmpty ? url : name)
        if !subscriptions.contains(sub) {
            subscriptions.append(sub)
        }
    }

    func removeSubscription(_ sub: CalendarSubscription) {
        subscriptions.removeAll { $0.url == sub.url }
        eventsByURL.removeValue(forKey: sub.url)
        clearCache(for: sub.url)
    }

    // MARK: - 获取事件（含缓存）

    func events(for url: String) -> [CalendarEvent] {
        return eventsByURL[url] ?? loadCache(for: url) ?? []
    }

    /// 某一天的所有事件
    func events(on day: Date, calendar: Calendar) -> [CalendarEvent] {
        var result: [CalendarEvent] = []
        for sub in subscriptions where sub.enabled {
            for ev in events(for: sub.url) where ev.contains(day: day, calendar: calendar) {
                result.append(ev)
            }
        }
        return result.sorted { $0.startDate < $1.startDate }
    }

    /// 某一天的事件类型（用于圆点颜色）：优先显示补班（红），其次放假（绿）
    func eventKind(on day: Date, calendar: Calendar) -> CalendarEvent.EventKind? {
        let dayEvents = events(on: day, calendar: calendar)
        if dayEvents.isEmpty { return nil }
        if dayEvents.contains(where: { $0.kind == .workday }) { return .workday }
        if dayEvents.contains(where: { $0.kind == .holiday }) { return .holiday }
        return .normal
    }

    // MARK: - 网络拉取

    /// 刷新所有订阅
    func refreshAll() async {
        for sub in subscriptions where sub.enabled {
            await refresh(subscription: sub)
        }
    }

    func refresh(subscription: CalendarSubscription) async {
        guard let url = URL(string: subscription.url) else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let text = String(data: data, encoding: .utf8)
                ?? String(data: data, encoding: .isoLatin1)
                ?? ""
            let events = ICSFileParser.parse(text)
            await MainActor.run {
                self.eventsByURL[subscription.url] = events
                self.saveCache(events, for: subscription.url)
            }
        } catch {
            // 拉取失败：保留旧缓存
        }
    }

    // MARK: - 缓存

    private var cacheDir: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent(cacheDirName)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func cacheFile(for url: String) -> URL {
        let name = url.data(using: .utf8)!.base64EncodedString()
            .replacingOccurrences(of: "/", with: "_")
        return cacheDir.appendingPathComponent("\(name).json")
    }

    private func saveCache(_ events: [CalendarEvent], for url: String) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        let wrapper = events.map { ev in
            [
                "summary": ev.summary,
                "start": ev.startDate.timeIntervalSince1970,
                "end": ev.endDate.timeIntervalSince1970,
                "allDay": ev.isAllDay
            ] as [String: Any]
        }
        if let data = try? JSONSerialization.data(withJSONObject: wrapper) {
            try? data.write(to: cacheFile(for: url))
        }
    }

    private func loadCache(for url: String) -> [CalendarEvent]? {
        guard let data = try? Data(contentsOf: cacheFile(for: url)),
              let wrapper = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return nil
        }
        return wrapper.compactMap { dict in
            guard let summary = dict["summary"] as? String,
                  let start = dict["start"] as? Double,
                  let end = dict["end"] as? Double else { return nil }
            return CalendarEvent(
                summary: summary,
                startDate: Date(timeIntervalSince1970: start),
                endDate: Date(timeIntervalSince1970: end),
                isAllDay: (dict["allDay"] as? Bool) ?? false
            )
        }
    }

    private func clearCache(for url: String) {
        try? FileManager.default.removeItem(at: cacheFile(for: url))
    }
}

// MARK: - 内置中国节假日订阅源

enum PresetSubscriptions {
    /// 推荐的中国节假日排班日历订阅源
    static let presets: [(name: String, url: String)] = [
        ("中国节假日（放假+补班）", "https://www.shuyz.com/githubfiles/china-holiday-calender/master/holidayCal.ics"),
        ("中国节假日（完整版）", "https://yangh9.github.io/ChinaCalendar/calendar.ics"),
        ("假期（仅放假）", "https://ical.muhan.org/rest.ics"),
        ("补班（仅调休）", "https://ical.muhan.org/work.ics"),
    ]
}
