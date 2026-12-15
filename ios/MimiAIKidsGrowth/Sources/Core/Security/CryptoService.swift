import Foundation
import CryptoKit

/// 基于 CryptoKit AES-GCM 的本地数据与媒体加密服务
final class CryptoService {
    static let shared = CryptoService()
    private let masterKeyAccount = "mimi.master.aes256.key"
    private let fallbackLock = NSLock()
    private var inMemoryFallbackKey: SymmetricKey?

    private init() {}

    /// 获取或生成 256 位主密钥（优先存储在 Keychain）
    func masterKey() throws -> SymmetricKey {
        fallbackLock.lock()
        defer { fallbackLock.unlock() }

        if let existingData = KeychainService.shared.loadData(forKey: masterKeyAccount),
           existingData.count == 32 {
            return SymmetricKey(data: existingData)
        }

        let newKey = SymmetricKey(size: .bits256)
        let keyData = newKey.withUnsafeBytes { Data($0) }
        do {
            try KeychainService.shared.save(keyData, forKey: masterKeyAccount)
            return newKey
        } catch {
            // 在无签名或特定模拟器测试环境下若 Keychain 受限，使用内存回退并记录脱敏日志
            AppLogger.security.warning("Keychain unavailable, using session key fallback")
            if let cached = inMemoryFallbackKey {
                return cached
            }
            inMemoryFallbackKey = newKey
            return newKey
        }
    }

    func encrypt(_ data: Data, using key: SymmetricKey? = nil) throws -> Data {
        do {
            let activeKey = try key ?? masterKey()
            let sealedBox = try AES.GCM.seal(data, using: activeKey)
            guard let combined = sealedBox.combined else {
                throw AppError.encryptionFailure("无法生成加密组合数据")
            }
            return combined
        } catch let error as AppError {
            throw error
        } catch {
            throw AppError.encryptionFailure(error.localizedDescription)
        }
    }

    func decrypt(_ combinedData: Data, using key: SymmetricKey? = nil) throws -> Data {
        do {
            let activeKey = try key ?? masterKey()
            let sealedBox = try AES.GCM.SealedBox(combined: combinedData)
            return try AES.GCM.open(sealedBox, using: activeKey)
        } catch let error as AppError {
            throw error
        } catch {
            throw AppError.encryptionFailure(error.localizedDescription)
        }
    }

    func encryptString(_ text: String, using key: SymmetricKey? = nil) throws -> Data {
        guard let data = text.data(using: .utf8) else {
            throw AppError.encryptionFailure("字符串编码失败")
        }
        return try encrypt(data, using: key)
    }

    func decryptString(_ data: Data, using key: SymmetricKey? = nil) throws -> String {
        let decrypted = try decrypt(data, using: key)
        guard let text = String(data: decrypted, encoding: .utf8) else {
            throw AppError.encryptionFailure("字符串解码失败")
        }
        return text
    }

    func sha256Hex(of data: Data) -> String {
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    /// 使用用户口令派生加密密钥（用于加密导出备份文件）
    func deriveKey(fromPassphrase passphrase: String, salt: Data) -> SymmetricKey {
        let passwordData = Data(passphrase.utf8)
        let inputKey = SymmetricKey(data: SHA256.hash(data: passwordData + salt))
        return HKDF<SHA256>.deriveKey(
            inputKeyMaterial: inputKey,
            salt: salt,
            info: Data("MimiAIKidsGrowthBackup".utf8),
            outputByteCount: 32
        )
    }
}
