//
//  Lunar.swift
//  农历核心算法：公历 ↔ 农历 转换、干支纪年、生肖、二十四节气、传统节日
//  纯离线实现，数据覆盖 1900–2100 年
//

import Foundation

// MARK: - 农历日期结构

struct LunarDate {
    let year: Int          // 农历年（如 2026）
    let month: Int         // 农历月（1-12，闰月用负数表示，如 -4 表示闰四月）
    let day: Int           // 农历日（1-30）
    let isLeap: Bool       // 是否闰月

    var monthName: String { LunarData.monthNames[month] }
    var dayName: String { LunarData.dayName(day) }

    /// 完整描述，如「丙午年 冬月初三」
    var fullName: String {
        "\(ganzhiYear)年 \(monthName)\(dayName)"
    }

    /// 干支纪年（如「丙午」）
    var ganzhiYear: String {
        let idx = (year - 4) % 60
        let g = LunarData.tianGan[idx % 10]
        let z = LunarData.diZhi[idx % 12]
        return "\(g)\(z)"
    }

    /// 生肖（如「马」）
    var zodiac: String {
        LunarData.shengXiao[(year - 4) % 12]
    }
}

// MARK: - 农历核心数据

enum LunarData {

    /// 农历月份名
    static let monthNames: [String] = ["", "正月", "二月", "三月", "四月", "五月", "六月",
                                       "七月", "八月", "九月", "十月", "冬月", "腊月"]

    /// 农历日期名
    static func dayName(_ day: Int) -> String {
        let prefix = ["初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
                      "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
                      "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十"]
        return prefix[day - 1]
    }

    static let tianGan = ["甲", "乙", "丙", "丁", "戊", "己", "庚", "辛", "壬", "癸"]
    static let diZhi   = ["子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥"]
    static let shengXiao = ["鼠", "牛", "虎", "兔", "龙", "蛇", "马", "羊", "猴", "鸡", "狗", "猪"]

    /// 农历数据表（1900-2100）。
    /// 每个元素为十六进制数，编码规则：
    ///   bit 0-3   ：该年闰月的月份（0 = 无闰月）
    ///   bit 4-7   ：该年闰月的大小月（1 = 大月30天，0 = 小月29天）
    ///   bit 8-19  ：1-12 月的大小月（1 = 大月30天，0 = 小月29天，从高位到低位对应 1-12 月）
    static let lunarInfo: [Int] = [
        0x04bd8, 0x04ae0, 0x0a570, 0x054d5, 0x0d260, 0x0d950, 0x16554, 0x056a0, 0x09ad0, 0x055d2, // 1900-1909
        0x04ae0, 0x0a5b6, 0x0a4d0, 0x0d250, 0x1d255, 0x0b540, 0x0d6a0, 0x0ada2, 0x095b0, 0x14977, // 1910-1919
        0x04970, 0x0a4b0, 0x0b4b5, 0x06a50, 0x06d40, 0x1ab54, 0x02b60, 0x09570, 0x052f2, 0x04970, // 1920-1929
        0x06566, 0x0d4a0, 0x0ea50, 0x06e95, 0x05ad0, 0x02b60, 0x186e3, 0x092e0, 0x1c8d7, 0x0c950, // 1930-1939
        0x0d4a0, 0x1d8a6, 0x0b550, 0x056a0, 0x1a5b4, 0x025d0, 0x092d0, 0x0d2b2, 0x0a950, 0x0b557, // 1940-1949
        0x06ca0, 0x0b550, 0x15355, 0x04da0, 0x0a5d0, 0x14573, 0x052d0, 0x0a9a8, 0x0e950, 0x06aa0, // 1950-1959
        0x0aea6, 0x0ab50, 0x04b60, 0x0aae4, 0x0a570, 0x05260, 0x0f263, 0x0d950, 0x05b57, 0x056a0, // 1960-1969
        0x096d0, 0x04dd5, 0x04ad0, 0x0a4d0, 0x0d4d4, 0x0d250, 0x0d558, 0x0b540, 0x0b5a0, 0x195a6, // 1970-1979
        0x095b0, 0x049b0, 0x0a974, 0x0a4b0, 0x0b27a, 0x06a50, 0x06d40, 0x0af46, 0x0ab60, 0x09570, // 1980-1989
        0x04af5, 0x04970, 0x064b0, 0x074a3, 0x0ea50, 0x06b58, 0x055c0, 0x0ab60, 0x096d5, 0x092e0, // 1990-1999
        0x0c960, 0x0d954, 0x0d4a0, 0x0da50, 0x07552, 0x056a0, 0x0abb7, 0x025d0, 0x092d0, 0x0cab5, // 2000-2009
        0x0a950, 0x0b4a0, 0x0baa4, 0x0ad50, 0x055d9, 0x04ba0, 0x0a5b0, 0x15176, 0x052b0, 0x0a930, // 2010-2019
        0x07954, 0x06aa0, 0x0ad50, 0x05b52, 0x04b60, 0x0a6e6, 0x0a4e0, 0x0d260, 0x0ea65, 0x0d530, // 2020-2029
        0x05aa0, 0x076a3, 0x096d0, 0x04afb, 0x04ad0, 0x0a4d0, 0x1d0b6, 0x0d250, 0x0d520, 0x0dd45, // 2030-2039
        0x0b5a0, 0x056d0, 0x055b2, 0x049b0, 0x0a577, 0x0a4b0, 0x0aa50, 0x1b255, 0x06d20, 0x0ada0, // 2040-2049
        0x14b63, 0x09370, 0x049f8, 0x04970, 0x064b0, 0x168a6, 0x0ea50, 0x06b20, 0x1a6c4, 0x0aae0, // 2050-2059
        0x0a2e0, 0x0d2e3, 0x0c960, 0x0d557, 0x0d4a0, 0x0da50, 0x05d55, 0x056a0, 0x0a6d0, 0x055d4, // 2060-2069
        0x052d0, 0x0a9b8, 0x0a950, 0x0b4a0, 0x0b6a6, 0x0ad50, 0x055a0, 0x0aba4, 0x0a5b0, 0x052b0, // 2070-2079
        0x0b273, 0x06930, 0x07337, 0x06aa0, 0x0ad50, 0x14b55, 0x04b60, 0x0a570, 0x054e4, 0x0d160, // 2080-2089
        0x0e968, 0x0d520, 0x0daa0, 0x16aa6, 0x056d0, 0x04ae0, 0x0a9d4, 0x0a2d0, 0x0d150, 0x0f252, // 2090-2099
        0x0d520                                                                    // 2100
    ]

    /// 24 节气对应公历月份（用于快速定位，精确日期由天文计算得出）
    static let solarTerms = [
        "小寒", "大寒", "立春", "雨水", "惊蛰", "春分", "清明", "谷雨",
        "立夏", "小满", "芒种", "夏至", "小暑", "大暑", "立秋", "处暑",
        "白露", "秋分", "寒露", "霜降", "立冬", "小雪", "大雪", "冬至"
    ]

    /// 24 节气在 1900 年的基础角度（每节气相隔 15°）
    static let baseTermAngle: Double = 3.0 // 1900-01-06 小寒 对应约 3° 的日心黄经
}

// MARK: - 农历转换器

enum Lunar {

    static let minYear = 1900
    static let maxYear = 2100

    /// 公历转农历
    static func fromSolar(_ date: Date) -> LunarDate {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!

        // 基准：1900-01-31 = 农历 1900 年正月初一
        var baseComp = DateComponents()
        baseComp.year = 1900; baseComp.month = 1; baseComp.day = 31
        let baseDate = cal.date(from: baseComp)!

        // 计算公历日期到基准日期的天数差
        let days = cal.dateComponents([.day], from: baseDate, to: date).day ?? 0
        guard days >= 0 else { return LunarDate(year: 1900, month: 1, day: 1, isLeap: false) }

        // 逐年递减，定位农历年
        var lunarYear = 1900
        var remain = days
        var yearDays = yearTotalDays(lunarYear)
        while remain >= yearDays {
            remain -= yearDays
            lunarYear += 1
            if lunarYear > maxYear { lunarYear = maxYear; remain = 0; break }
            yearDays = yearTotalDays(lunarYear)
        }

        // 逐月递减，定位农历月与日
        let leapMonth = leapMonthOfYear(lunarYear)
        var month = 1
        var isLeap = false

        for i in 1...12 {
            // 处理正常月 i
            let mDays = daysOfMonth(lunarYear, month: i)
            if remain < mDays {
                // 落在正常月 i 内
                month = i
                break
            }
            remain -= mDays

            // 若 i 是闰月，处理紧随其后的闰月
            if leapMonth == i {
                let leapDays = leapMonthDays(lunarYear)
                if remain < leapDays {
                    month = i
                    isLeap = true
                    break
                }
                remain -= leapDays
            }
        }

        let day = remain + 1
        return LunarDate(year: lunarYear, month: month, day: day, isLeap: isLeap)
    }

    /// 农历转公历
    static func toSolar(year: Int, month: Int, day: Int, isLeap: Bool = false) -> Date {
        guard year >= minYear && year <= maxYear else { return Date() }
        var totalDays = 0

        // 累加 1900 到 year-1 的农历总天数
        if year > minYear {
            for y in minYear..<year {
                totalDays += yearTotalDays(y)
            }
        }

        // 累加当年 1 到 month-1 的天数
        let leapMonth = leapMonthOfYear(year)
        for m in 1..<month {
            totalDays += daysOfMonth(year, month: m)
            if isLeap && leapMonth == m {
                totalDays += leapMonthDays(year)
            }
        }
        // 若目标月为闰月，需加上正常月天数
        if isLeap && month > 0 {
            totalDays += daysOfMonth(year, month: month)
        }

        totalDays += day - 1

        // 1900-01-31 是农历 1900 正月初一
        var comp = DateComponents()
        comp.year = minYear
        comp.month = 1
        comp.day = 31
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        let base = cal.date(from: comp)!
        return cal.date(byAdding: .day, value: totalDays, to: base)!
    }

    // MARK: - 内部工具

    /// 某年闰月月份（0 = 无）
    static func leapMonthOfYear(_ year: Int) -> Int {
        guard year >= minYear && year <= maxYear else { return 0 }
        return LunarData.lunarInfo[year - minYear] & 0xf
    }

    /// 某年闰月天数
    static func leapMonthDays(_ year: Int) -> Int {
        guard leapMonthOfYear(year) > 0 else { return 0 }
        return (LunarData.lunarInfo[year - minYear] & 0x10000) != 0 ? 30 : 29
    }

    /// 某农历月天数
    static func daysOfMonth(_ year: Int, month: Int) -> Int {
        guard month >= 1 && month <= 12 else { return 0 }
        return (LunarData.lunarInfo[year - minYear] & (0x10000 >> month)) != 0 ? 30 : 29
    }

    /// 某年农历总天数
    static func yearTotalDays(_ year: Int) -> Int {
        let info = LunarData.lunarInfo[year - minYear]
        var bigMonthCount = 0
        for m in 1...12 {
            if (info & (0x10000 >> m)) != 0 { bigMonthCount += 1 }
        }
        var sum = 348 + bigMonthCount
        sum += leapMonthDays(year)
        return sum
    }

    /// 公历某日期是当年的第几天（0 起）
    static func dayOffsetInYear(_ year: Int, month: Int, day: Int) -> Int {
        let monthDays = [0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        var offset = 0
        for m in 1..<month {
            offset += monthDays[m]
        }
        if month > 2 && isLeapYear(year) {
            offset += 1
        }
        return offset + day - 1
    }

    static func isLeapYear(_ year: Int) -> Bool {
        return (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
    }

    /// 判断某年闰月是否出现在 month 之前（用于正确处理闰月后的月份索引）
    static func hasLeapBefore(_ year: Int, month: Int) -> Bool {
        let lm = leapMonthOfYear(year)
        return lm > 0 && lm < month
    }
}

// MARK: - 二十四节气（天文近似计算）

enum SolarTerm {

    /// 返回某公历日期前后的节气（精确到天）。返回 (节气名, 日期) 或 nil
    static func term(on date: Date) -> (name: String, date: Date)? {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        let y = cal.component(.year, from: date)
        let startOfDay = cal.startOfDay(for: date)

        // 检查 24 个节气，找出与当天匹配的
        for i in 0..<24 {
            if let t = termDate(year: y, index: i) {
                if cal.isDate(t, inSameDayAs: startOfDay) {
                    return (LunarData.solarTerms[i], t)
                }
            }
        }
        // 也检查上年末的节气（如小寒在 1 月 5-6 日）
        for i in 0..<24 {
            if let t = termDate(year: y - 1, index: i) {
                if cal.isDate(t, inSameDayAs: startOfDay) {
                    return (LunarData.solarTerms[i], t)
                }
            }
        }
        return nil
    }

    /// sTermInfo：24 节气在 1900 年基准的相对分钟偏移
    /// 从「小寒」开始，每节气间隔约 15.2 天
    private static let sTermInfo: [Int] = [
        0, 21208, 42467, 63836, 85337, 107014, 128867, 150921,
        173149, 195551, 218072, 240693, 263343, 285989, 308563, 331033,
        353350, 375494, 397447, 419210, 440795, 462224, 483532, 504758
    ]

    /// 计算某年第 index 个节气的公历日期（精确到分钟级）
    /// index 从 0 开始，对应「小寒」
    static func termDate(year: Int, index: Int) -> Date? {
        guard index >= 0 && index < 24 else { return nil }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!

        // 基准：1900-01-06 00:00（小寒）
        var comp = DateComponents()
        comp.year = 1900; comp.month = 1; comp.day = 6; comp.hour = 0; comp.minute = 0; comp.second = 0
        guard let base = cal.date(from: comp) else { return nil }

        // 完整公式：
        //   总秒数 = 回归年 × (year-1900) × 86400 + sTermInfo[index] × 60
        //   回归年取 365.2422 天，覆盖到 2100 年误差极小。
        let y = year - 1900
        let offsetSeconds = 365.2422 * Double(y) * 86400.0 + Double(sTermInfo[index]) * 60.0

        return base.addingTimeInterval(offsetSeconds)
    }
}

// MARK: - 传统节日与农历节日

enum Festival {

    /// 公历节日（固定日期）
    static func solarFestival(month: Int, day: Int) -> String? {
        switch (month, day) {
        case (1, 1): return "元旦"
        case (2, 14): return "情人节"
        case (3, 8): return "妇女节"
        case (3, 12): return "植树节"
        case (4, 1): return "愚人节"
        case (5, 1): return "劳动节"
        case (5, 4): return "青年节"
        case (6, 1): return "儿童节"
        case (7, 1): return "建党节"
        case (8, 1): return "建军节"
        case (9, 10): return "教师节"
        case (10, 1): return "国庆节"
        case (12, 25): return "圣诞节"
        default: return nil
        }
    }

    /// 农历节日
    static func lunarFestival(month: Int, day: Int, isLeap: Bool) -> String? {
        guard !isLeap else { return nil }
        switch (month, day) {
        case (1, 1): return "春节"
        case (1, 15): return "元宵节"
        case (2, 2): return "龙抬头"
        case (5, 5): return "端午节"
        case (7, 7): return "七夕"
        case (7, 15): return "中元节"
        case (8, 15): return "中秋节"
        case (9, 9): return "重阳节"
        case (12, 8): return "腊八节"
        case (12, 23): return "小年(北)"
        case (12, 24): return "小年(南)"
        case (12, 30): return "除夕"
        default: return nil
        }
    }
}
