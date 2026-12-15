//
//  ICSFileParser.swift
//  ICS (RFC 5545) 文件解析器
//

import Foundation

enum ICSFileParser {

    /// 解析 ICS 文本，提取 VEVENT 事件
    static func parse(_ text: String) -> [CalendarEvent] {
        // 展开折行（RFC 5545 规定：以空格或 tab 开头的行是上一行的续行）
        let unfolded = unfold(text)

        // 提取 VEVENT 块
        var events: [CalendarEvent] = []
        let lines = unfolded.components(separatedBy: "\n")

        var inEvent = false
        var currentLines: [String] = []

        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("BEGIN:VEVENT") {
                inEvent = true
                currentLines = []
                continue
            }
            if line.hasPrefix("END:VEVENT") {
                inEvent = false
                if let ev = parseEvent(lines: currentLines) {
                    events.append(ev)
                }
                continue
            }
            if inEvent {
                currentLines.append(line)
            }
        }

        return events
    }

    /// 解析单个 VEVENT
    private static func parseEvent(lines: [String]) -> CalendarEvent? {
        var summary = ""
        var dtstart: Date?
        var dtend: Date?
        var isAllDay = false

        for line in lines {
            let upper = line.uppercased()
            if upper.hasPrefix("SUMMARY:") || upper.hasPrefix("SUMMARY;") {
                summary = unescape(String(line.dropFirst(line.firstIndex(of: ":")!.utf16Offset(in: line) + 1)))
            } else if upper.hasPrefix("DTSTART") {
                if let colon = line.firstIndex(of: ":") {
                    let value = String(line[line.index(after: colon)...])
                    let (date, allDay) = parseDateValue(value)
                    dtstart = date
                    isAllDay = allDay
                }
            } else if upper.hasPrefix("DTEND") {
                if let colon = line.firstIndex(of: ":") {
                    let value = String(line[line.index(after: colon)...])
                    let (date, _) = parseDateValue(value)
                    dtend = date
                }
            }
        }

        guard let start = dtstart else { return nil }
        // DTEND 缺省时，全天事件为 start+1 天，定时事件为 start
        let end: Date
        if let e = dtend {
            end = e
        } else if isAllDay {
            end = start.addingTimeInterval(86400)
        } else {
            end = start
        }

        return CalendarEvent(summary: summary, startDate: start, endDate: end, isAllDay: isAllDay)
    }

    /// 解析日期值：区分全天（DATE:YYYYMMDD）与带时间（YYYYMMDDTHHMMSSZ）
    private static func parseDateValue(_ value: String) -> (Date, Bool) {
        // 处理 VALUE=DATE: 前缀
        var v = value
        if v.uppercased().hasPrefix("VALUE=DATE:") {
            v = String(v.dropFirst("VALUE=DATE:".count))
        }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!

        // 全天日期：YYYYMMDD
        if v.count == 8, let y = Int(v.prefix(4)), let m = Int(v.dropFirst(4).prefix(2)), let d = Int(v.dropFirst(6)) {
            var comp = DateComponents()
            comp.year = y; comp.month = m; comp.day = d
            comp.hour = 0; comp.minute = 0; comp.second = 0
            return (cal.date(from: comp) ?? Date(), true)
        }

        // 带时间：YYYYMMDDTHHMMSS[Z] 或 YYYYMMDDTHHMMSS
        let cleaned = v.replacingOccurrences(of: "T", with: "")
        let digits = cleaned.filter { $0.isNumber }
        guard digits.count >= 8 else { return (Date(), false) }

        let y = Int(digits.prefix(4)) ?? 1970
        let mo = Int(digits.dropFirst(4).prefix(2)) ?? 1
        let d = Int(digits.dropFirst(6).prefix(2)) ?? 1
        let h = digits.count >= 10 ? Int(digits.dropFirst(8).prefix(2)) ?? 0 : 0
        let mi = digits.count >= 12 ? Int(digits.dropFirst(10).prefix(2)) ?? 0 : 0
        let s = digits.count >= 14 ? Int(digits.dropFirst(12).prefix(2)) ?? 0 : 0

        var comp = DateComponents()
        comp.year = y; comp.month = mo; comp.day = d
        comp.hour = h; comp.minute = mi; comp.second = s

        if v.hasSuffix("Z") || v.uppercased().hasSuffix("Z") {
            cal.timeZone = TimeZone(identifier: "UTC")!
        } else {
            // 无时区标记，按本地时区处理
            cal.timeZone = TimeZone.current
        }
        return (cal.date(from: comp) ?? Date(), false)
    }

    /// 展开折行
    private static func unfold(_ text: String) -> String {
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        let lines = normalized.components(separatedBy: "\n")
        var result: [String] = []
        for line in lines {
            if line.hasPrefix(" ") || line.hasPrefix("\t") {
                if !result.isEmpty {
                    result[result.count - 1] += String(line.dropFirst())
                }
            } else {
                result.append(line)
            }
        }
        return result.joined(separator: "\n")
    }

    /// 反转义 ICS 文本
    private static func unescape(_ s: String) -> String {
        return s
            .replacingOccurrences(of: "\\n", with: "\n")
            .replacingOccurrences(of: "\\,", with: ",")
            .replacingOccurrences(of: "\\;", with: ";")
            .replacingOccurrences(of: "\\\\", with: "\\")
    }
}
