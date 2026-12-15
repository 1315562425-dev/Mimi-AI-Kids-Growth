import Foundation
import os

/// 隐私脱敏日志工具：绝不记录 API Key、儿童姓名、出生日期或具体医疗内容
enum AppLogger {
    private static let subsystem = "com.mimikids.MimiAIKidsGrowth"

    static let persistence = Logger(subsystem: subsystem, category: "Persistence")
    static let storage = Logger(subsystem: subsystem, category: "Storage")
    static let security = Logger(subsystem: subsystem, category: "Security")
    static let ai = Logger(subsystem: subsystem, category: "AI")
    static let ui = Logger(subsystem: subsystem, category: "UI")
    static let backup = Logger(subsystem: subsystem, category: "Backup")

    static func redactSecret(_ value: String) -> String {
        guard value.count > 8 else { return "***" }
        let prefix = value.prefix(4)
        let suffix = value.suffix(2)
        return "\(prefix)***\(suffix)"
    }
}
