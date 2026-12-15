//
//  CalendarPanelView.swift
//  弹出的月历面板
//

import SwiftUI

struct CalendarPanelView: View {

    @ObservedObject var settings = AppSettings.shared
    @ObservedObject var subscriptionManager = SubscriptionManager.shared
    @State private var displayedMonth: Date = Date()
    @State private var selectedDay: Date = Date()
    @State private var now: Date = Date()

    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = settings.firstWeekday == 0 ? 1 : 2 // 1=周日 2=周一
        return c
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            weekdayHeader
            daysGrid
            Divider()
            detailFooter
        }
        .padding(12)
        .frame(width: 320)
        .fixedSize(horizontal: true, vertical: false)
        .onReceive(NotificationCenter.default.publisher(for: .tickNotification)) { _ in
            now = Date()
        }
    }

    // MARK: - 头部：年月切换 + 当前时间

    private var header: some View {
        HStack {
            Image(systemName: "chevron.left")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 28, height: 24)
                .contentShape(Rectangle())
                .onTapGesture { changeMonth(-1) }

            Spacer()

            VStack(spacing: 2) {
                Text(yearMonthString)
                    .font(.title3.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if settings.showLunar {
                    Text(lunarYearString)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
            .onTapGesture {
                displayedMonth = Date() // 回到今天
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 28, height: 24)
                .contentShape(Rectangle())
                .onTapGesture { changeMonth(1) }
        }
        .padding(.bottom, 8)
    }

    private var yearMonthString: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy年 M月"
        return f.string(from: displayedMonth)
    }

    private var lunarYearString: String {
        let lunar = Lunar.fromSolar(displayedMonth)
        return "\(lunar.ganzhiYear)年 · \(lunar.zodiac)年"
    }

    // MARK: - 星期表头

    private var weekdayHeader: some View {
        HStack(spacing: 0) {
            ForEach(weekdaySymbols, id: \.self) { day in
                Text(day)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(weekendSymbols.contains(day) ? .secondary : .primary)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 6)
    }

    private var weekdaySymbols: [String] {
        let symbols = ["日", "一", "二", "三", "四", "五", "六"]
        if settings.firstWeekday == 1 {
            return ["一", "二", "三", "四", "五", "六", "日"]
        }
        return symbols
    }

    private var weekendSymbols: Set<String> { ["日", "六"] }

    // MARK: - 日期网格

    private var daysGrid: some View {
        let days = monthDays
        let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
        return LazyVGrid(columns: columns, spacing: 0) {
            ForEach(days, id: \.self) { date in
                DayCell(
                    date: date,
                    isSelected: calendar.isDate(date, inSameDayAs: selectedDay),
                    isToday: calendar.isDate(date, inSameDayAs: now),
                    isCurrentMonth: calendar.isDate(date, equalTo: displayedMonth, toGranularity: .month),
                    eventKind: subscriptionManager.eventKind(on: date, calendar: calendar),
                    settings: settings
                )
                .onTapGesture { selectedDay = date }
            }
        }
    }

    private var monthDays: [Date] {
        // 计算当月第一天所在周的开始
        let comps = calendar.dateComponents([.year, .month], from: displayedMonth)
        let firstDay = calendar.date(from: comps)!
        let weekday = calendar.component(.weekday, from: firstDay) // 1=周日
        let firstWeekdayValue = settings.firstWeekday == 0 ? 1 : 2
        var offset = weekday - firstWeekdayValue
        if offset < 0 { offset += 7 }

        let start = calendar.date(byAdding: .day, value: -offset, to: firstDay)!
        var days: [Date] = []
        for i in 0..<42 {
            days.append(calendar.date(byAdding: .day, value: i, to: start)!)
        }
        return days
    }

    private func changeMonth(_ delta: Int) {
        displayedMonth = calendar.date(byAdding: .month, value: delta, to: displayedMonth)!
    }

    // MARK: - 底部详情：选中日期的农历/节气/节日

    private var detailFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(selectedDayString)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                if let term = SolarTerm.term(on: selectedDay) {
                    Text(term.name)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.15))
                        .cornerRadius(4)
                }
            }

            if settings.showLunar {
                Text(lunarDetail)
                    .font(.subheadline)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                if let festival = festivalString {
                    Label(festival, systemImage: "sparkles")
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }

            // 当天日程列表
            let dayEvents = subscriptionManager.events(on: selectedDay, calendar: calendar)
            if !dayEvents.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(dayEvents.prefix(3)) { ev in
                        HStack(spacing: 4) {
                            Circle()
                                .fill(eventDotColor(ev.kind))
                                .frame(width: 5, height: 5)
                            Text(ev.summary)
                                .font(.caption)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                    }
                    if dayEvents.count > 3 {
                        Text("…等 \(dayEvents.count) 项日程")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }

            HStack {
                Spacer()
                Text("设置…")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        NSApp.sendAction(#selector(AppDelegate.openSettings), to: nil, from: nil)
                    }

                Text("退出")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        NSApp.sendAction(#selector(AppDelegate.quit), to: nil, from: nil)
                    }
            }
        }
        .padding(.top, 10)
    }

    private var selectedDayString: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 EEEE"
        return f.string(from: selectedDay)
    }

    private var lunarDetail: String {
        let lunar = Lunar.fromSolar(selectedDay)
        var s = "农历\(lunar.monthName)\(lunar.dayName)"
        if lunar.isLeap { s = "农历闰\(lunar.monthName)\(lunar.dayName)" }
        s += " · \(lunar.ganzhiYear)\(lunar.zodiac)年"
        return s
    }

    private var festivalString: String? {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone.current
        let m = cal.component(.month, from: selectedDay)
        let d = cal.component(.day, from: selectedDay)
        if let f = Festival.solarFestival(month: m, day: d) { return f }
        let lunar = Lunar.fromSolar(selectedDay)
        if let f = Festival.lunarFestival(month: lunar.month, day: lunar.day, isLeap: lunar.isLeap) { return f }
        if let term = SolarTerm.term(on: selectedDay) { return term.name }
        return nil
    }

    private func eventDotColor(_ kind: CalendarEvent.EventKind) -> Color {
        switch kind {
        case .workday: return .red
        case .holiday: return .green
        case .normal: return .orange
        }
    }
}

// MARK: - 单个日期格子

struct DayCell: View {
    let date: Date
    let isSelected: Bool
    let isToday: Bool
    let isCurrentMonth: Bool
    let eventKind: CalendarEvent.EventKind?
    let settings: AppSettings

    private var calendar: Calendar { Calendar(identifier: .gregorian) }

    var body: some View {
        let day = calendar.component(.day, from: date)
        let lunar = Lunar.fromSolar(date)
        let term = SolarTerm.term(on: date)
        let festival = festivalFor(date, lunar: lunar)

        VStack(spacing: 1) {
            Text("\(day)")
                .font(.system(size: 15, weight: isToday ? .bold : .regular))
                .foregroundColor(isSelected ? .white : dayColor)
                .frame(width: 28, height: 22)
                .background(cellBackground)

            // 农历或节气/节日
            if settings.showLunar {
                Text(subLabel(for: date, lunar: lunar, term: term, festival: festival))
                    .font(.system(size: 9))
                    .foregroundColor(subLabelColor(term: term, festival: festival))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else {
                Color.clear.frame(height: 11)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 40)
        .contentShape(Rectangle())
        // 日程标记点：定位到格子右上角，根据类型着色（放假绿 / 补班红）
        .overlay(alignment: .topTrailing) {
            if let kind = eventKind {
                Circle()
                    .fill(dotColor(for: kind))
                    .frame(width: 5, height: 5)
                    .padding(.top, 2)
                    .padding(.trailing, 3)
            }
        }
        .opacity(isCurrentMonth ? 1.0 : 0.3)
    }

    private func dotColor(for kind: CalendarEvent.EventKind) -> Color {
        switch kind {
        case .workday: return .red      // 补班（周末调休上班）
        case .holiday: return .green    // 放假
        case .normal: return .orange
        }
    }

    private var dayColor: Color {
        let wd = calendar.component(.weekday, from: date)
        if wd == 1 || wd == 7 { return .secondary }
        return .primary
    }

    @ViewBuilder
    private var cellBackground: some View {
        if isSelected {
            Circle()
                .fill(Color.accentColor)
                .frame(width: 28, height: 22)
        } else if isToday {
            Circle()
                .stroke(Color.accentColor, lineWidth: 1.5)
                .frame(width: 28, height: 22)
        }
    }

    private func subLabel(for date: Date, lunar: LunarDate, term: (name: String, date: Date)?, festival: String?) -> String {
        if let f = festival { return f }
        if let t = term { return t.name }
        if lunar.day == 1 {
            return lunar.isLeap ? "闰\(lunar.monthName)" : lunar.monthName
        }
        return lunar.dayName
    }

    private func subLabelColor(term: (name: String, date: Date)?, festival: String?) -> Color {
        if festival != nil { return .red }
        if term != nil { return .orange }
        return .secondary
    }

    private func festivalFor(_ date: Date, lunar: LunarDate) -> String? {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone.current
        let m = cal.component(.month, from: date)
        let d = cal.component(.day, from: date)
        if let f = Festival.solarFestival(month: m, day: d) { return f }
        if let f = Festival.lunarFestival(month: lunar.month, day: lunar.day, isLeap: lunar.isLeap) { return f }
        return nil
    }
}
