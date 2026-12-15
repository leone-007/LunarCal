# 农历日历（LunarCal）

一款模仿 [Dato](https://sindresorhus.com/dato) 的 macOS 菜单栏日历应用，支持自定义日期/时间格式，并内置完整的农历显示。

## 功能特性

- **菜单栏显示**：日期 + 时间，支持显示秒、24/12 小时制切换、自定义文字颜色
- **弹出月历**：点击菜单栏图标弹出日历面板，含农历、节气、节日标注
- **完整农历**：农历日期、干支纪年、生肖、二十四节气、传统节日（春节/中秋等）
- **格式自定义**：6 种预设日期格式 + 自定义 strftime 格式
- **周起始日**：周一 / 周日可切换
- **日历订阅**：支持添加任意 ICS 订阅地址，内置中国节假日排班日历推荐源
- **日程标记**：月历上以红点标记有日程的日期，底部显示当天日程列表
- **开机自启**：可设置登录 macOS 时自动启动
- **纯离线农历**：农历算法完全本地计算，覆盖 1900–2100 年（仅订阅日程需联网）

## 使用方式

直接双击 `build/农历日历.app` 即可运行。

> 首次运行若提示「无法打开」，请到 **系统设置 → 隐私与安全性** 中点击「仍要打开」。

## 构建

```bash
cd LunarCal
./build.sh
```

产物输出到 `build/农历日历.app`。

### 环境要求

- macOS 13.0+
- Apple Silicon（arm64）
- Swift 6.x（本机 CommandLineTools 即可，无需完整 Xcode）

> 注意：本机 CommandLineTools 的 Swift 6.3.3 与系统 SDK 27.0 存在版本不匹配，`build.sh` 已显式指定使用 `MacOSX26.sdk` 规避。若你的环境 SDK 路径不同，请修改 `build.sh` 中的 `-sdk` 参数。

## 目录结构

```
LunarCal/
├── Sources/
│   ├── Lunar.swift            # 农历核心算法（公历↔农历、干支、生肖、节气、节日）
│   ├── AppDelegate.swift      # 应用入口、状态栏、弹窗管理
│   ├── AppSettings.swift      # 设置模型（UserDefaults 持久化）+ 开机自启
│   ├── CalendarPanelView.swift # 月历面板视图 + 日程标记
│   ├── SettingsView.swift     # 设置界面 + 订阅管理
│   ├── CalendarSubscription.swift # 订阅管理（持久化/网络拉取/缓存）
│   └── ICSFileParser.swift    # ICS (RFC 5545) 解析器
├── Info.plist                 # 应用元信息
├── build.sh                   # 编译打包脚本
└── verify.swift               # 农历算法单元验证（可选）
```

## 农历算法说明

- 采用业内标准的 `lunarInfo` 农历数据表（1900–2100），编码闰月与大月信息
- 二十四节气采用 `sTermInfo` 查表 + 回归年修正，误差 < 1 分钟
- 干支纪年 = `(year - 4) % 60`，生肖 = `(year - 4) % 12`
- 已通过已知日期（春节、闰月、节气）的单元测试验证

## 日历订阅

设置 → 日历订阅 中可管理订阅源：

- **一键添加**内置推荐的中国节假日排班日历（放假 + 补班）
- **自定义订阅**：粘贴任意 ICS 订阅地址
- 应用启动时自动拉取订阅，并在本地缓存；点击「刷新」可手动更新

内置推荐源：

| 名称 | 地址 |
|------|------|
| 中国节假日（放假+补班） | `https://www.shuyz.com/githubfiles/china-holiday-calender/master/holidayCal.ics` |
| 中国节假日（完整版） | `https://yangh9.github.io/ChinaCalendar/calendar.ics` |
| 假期（仅放假） | `https://ical.muhan.org/rest.ics` |
| 补班（仅调休） | `https://ical.muhan.org/work.ics` |

## 已知限制

- 仅支持 arm64（Apple Silicon），如需 Intel 版可改 `build.sh` 的 `-target`
- 农历数据覆盖 1900–2100 年，超出范围不保证准确
- 日历订阅仅解析基础 VEVENT（SUMMARY + 全天/定时事件），不处理复杂的 RRULE 重复规则
- 「开机自动启动」需将应用放入 `/Applications` 才能正常注册（SMAppService 限制）
