import Foundation

/// 统一应用错误类型
enum AppError: LocalizedError, Identifiable {
    case persistenceFailure(String)
    case storageFailure(String)
    case encryptionFailure(String)
    case keychainFailure(String)
    case aiServiceFailure(String)
    case permissionDenied(String)
    case validationFailure(String)
    case backupFailure(String)
    case networkUnavailable

    var id: String { localizedDescription }

    var errorDescription: String? {
        switch self {
        case .persistenceFailure(let detail):
            return "数据库操作失败：\(detail)"
        case .storageFailure(let detail):
            return "文件存储失败：\(detail)"
        case .encryptionFailure(let detail):
            return "数据加密/解密失败：\(detail)"
        case .keychainFailure(let detail):
            return "安全钥匙串访问失败：\(detail)"
        case .aiServiceFailure(let detail):
            return "AI 服务异常：\(detail)"
        case .permissionDenied(let detail):
            return "权限不足：\(detail)"
        case .validationFailure(let detail):
            return "输入校验失败：\(detail)"
        case .backupFailure(let detail):
            return "备份或恢复失败：\(detail)"
        case .networkUnavailable:
            return "当前网络连接不可用，本地记录已安全保存"
        }
    }
}
