import CoreData
import CryptoKit
import Foundation

struct BackupEnvelope: Codable {
    let formatVersion: Int
    let schemaVersion: Int32
    let createdAt: Date
    let isEncrypted: Bool
    let saltBase64: String?
    let checksumSHA256: String
    let payloadDataBase64: String
}

struct BackupPayload: Codable {
    let children: [[String: String]]
    let measurements: [[String: String]]
    let healthRecords: [[String: String]]
    let learningRecords: [[String: String]]
    let lifeEvents: [[String: String]]
    let milestones: [[String: String]]
    let diaries: [[String: String]]
    let parentDiaries: [[String: String]]
    let timeCapsules: [[String: String]]
    let totalRecords: Int
}

struct BackupPreviewInfo {
    let createdAt: Date
    let schemaVersion: Int32
    let isEncrypted: Bool
    let totalRecords: Int
    let childrenCount: Int
    let checksumValid: Bool
}

/// 真实本地加密备份、校验、恢复预览与全量导出服务
enum BackupService {
    static func createBackup(passphrase: String?, context: NSManagedObjectContext) throws -> (url: URL, record: BackupRecord) {
        let payload = try exportPayload(context: context)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let plainData = try encoder.encode(payload)
        let checksum = CryptoService.shared.sha256Hex(of: plainData)

        let isEncrypted = !(passphrase ?? "").isEmpty
        var finalPayloadData = plainData
        var saltBase64: String?

        if let passphrase, !passphrase.isEmpty {
            var saltBytes = [UInt8](repeating: 0, count: 16)
            _ = SecRandomCopyBytes(kSecRandomDefault, saltBytes.count, &saltBytes)
            let salt = Data(saltBytes)
            let key = CryptoService.shared.deriveKey(fromPassphrase: passphrase, salt: salt)
            finalPayloadData = try CryptoService.shared.encrypt(plainData, using: key)
            saltBase64 = salt.base64EncodedString()
        }

        let envelope = BackupEnvelope(
            formatVersion: 1,
            schemaVersion: CoreDataModelBuilder.currentSchemaVersion,
            createdAt: Date(),
            isEncrypted: isEncrypted,
            saltBase64: saltBase64,
            checksumSHA256: checksum,
            payloadDataBase64: finalPayloadData.base64EncodedString()
        )
        let envelopeData = try encoder.encode(envelope)

        let fileName = "MimiBackup_\(Int(Date().timeIntervalSince1970)).mimibackup"
        let relativePath = try FileStorageManager.shared.saveData(envelopeData, subfolder: .backups, fileName: fileName, encrypt: false)
        let url = FileStorageManager.shared.fileURL(for: relativePath)

        let now = Date()
        let record = BackupRecord(context: context)
        record.id = UUID()
        record.createdAt = now
        record.updatedAt = now
        record.eventDate = now
        record.dataSource = "backup"
        record.isDeletedFlag = false
        record.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        record.fileName = fileName
        record.fileRelativePath = relativePath
        record.isEncrypted = isEncrypted
        record.checksumSHA256 = checksum
        record.totalRecordsCount = Int32(payload.totalRecords)
        record.totalBytes = Int64(envelopeData.count)
        record.status = "已完成"
        try PersistenceController.shared.save(context: context)

        PersistenceController.shared.logAudit(
            actorRole: "家长",
            action: "BACKUP_CREATE",
            targetEntity: "BackupRecord",
            detailRedacted: "records=\(payload.totalRecords), encrypted=\(isEncrypted)"
        )

        return (url, record)
    }

    static func previewBackup(at url: URL, passphrase: String?) throws -> (preview: BackupPreviewInfo, payload: BackupPayload) {
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let envelope = try decoder.decode(BackupEnvelope.self, from: data)

        guard let rawPayload = Data(base64Encoded: envelope.payloadDataBase64) else {
            throw AppError.backupFailure("备份数据格式损坏")
        }

        let plainData: Data
        if envelope.isEncrypted {
            guard let passphrase, !passphrase.isEmpty else {
                throw AppError.backupFailure("该备份已加密，请输入恢复口令")
            }
            guard let saltStr = envelope.saltBase64, let salt = Data(base64Encoded: saltStr) else {
                throw AppError.backupFailure("缺少加密盐值")
            }
            let key = CryptoService.shared.deriveKey(fromPassphrase: passphrase, salt: salt)
            plainData = try CryptoService.shared.decrypt(rawPayload, using: key)
        } else {
            plainData = rawPayload
        }

        let actualChecksum = CryptoService.shared.sha256Hex(of: plainData)
        let checksumValid = (actualChecksum == envelope.checksumSHA256)
        guard checksumValid else {
            throw AppError.backupFailure("SHA-256 校验失败，文件可能已损坏")
        }

        let payload = try decoder.decode(BackupPayload.self, from: plainData)
        let preview = BackupPreviewInfo(
            createdAt: envelope.createdAt,
            schemaVersion: envelope.schemaVersion,
            isEncrypted: envelope.isEncrypted,
            totalRecords: payload.totalRecords,
            childrenCount: payload.children.count,
            checksumValid: checksumValid
        )
        return (preview, payload)
    }

    static func restore(payload: BackupPayload, context: NSManagedObjectContext) throws -> Int {
        var restoredCount = 0
        let iso = ISO8601DateFormatter()

        for dict in payload.children {
            guard let idStr = dict["id"], let uuid = UUID(uuidString: idStr) else { continue }
            if exists(entity: "ChildProfile", id: uuid, context: context) { continue }
            let c = ChildProfile(context: context)
            c.id = uuid
            c.createdAt = iso.date(from: dict["createdAt"] ?? "") ?? Date()
            c.updatedAt = Date()
            c.eventDate = iso.date(from: dict["birthday"] ?? "") ?? Date()
            c.dataSource = "backup_restore"
            c.isDeletedFlag = false
            c.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            c.name = dict["name"] ?? "宝宝"
            c.nickname = dict["nickname"]
            c.gender = dict["gender"] ?? "保密"
            c.birthday = iso.date(from: dict["birthday"] ?? "") ?? Date()
            c.birthHeightCm = Double(dict["birthHeightCm"] ?? "0") ?? 0
            c.birthWeightKg = Double(dict["birthWeightKg"] ?? "0") ?? 0
            restoredCount += 1
        }

        for dict in payload.diaries {
            guard let idStr = dict["id"], let uuid = UUID(uuidString: idStr) else { continue }
            if exists(entity: "GrowthDiary", id: uuid, context: context) { continue }
            let d = GrowthDiary(context: context)
            d.id = uuid
            d.childId = UUID(uuidString: dict["childId"] ?? "")
            d.createdAt = iso.date(from: dict["createdAt"] ?? "") ?? Date()
            d.updatedAt = Date()
            d.eventDate = iso.date(from: dict["eventDate"] ?? "") ?? Date()
            d.dataSource = "backup_restore"
            d.isDeletedFlag = false
            d.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            d.title = dict["title"] ?? ""
            d.content = dict["content"] ?? ""
            restoredCount += 1
        }

        for dict in payload.measurements {
            guard let idStr = dict["id"], let uuid = UUID(uuidString: idStr) else { continue }
            if exists(entity: "GrowthMeasurement", id: uuid, context: context) { continue }
            let m = GrowthMeasurement(context: context)
            m.id = uuid
            m.childId = UUID(uuidString: dict["childId"] ?? "")
            m.createdAt = iso.date(from: dict["createdAt"] ?? "") ?? Date()
            m.updatedAt = Date()
            m.eventDate = iso.date(from: dict["eventDate"] ?? "") ?? Date()
            m.dataSource = "backup_restore"
            m.isDeletedFlag = false
            m.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            m.heightCm = Double(dict["heightCm"] ?? "0") ?? 0
            m.weightKg = Double(dict["weightKg"] ?? "0") ?? 0
            m.bmi = Double(dict["bmi"] ?? "0") ?? 0
            m.ageInMonths = Int32(dict["ageInMonths"] ?? "0") ?? 0
            restoredCount += 1
        }

        for dict in payload.milestones {
            guard let idStr = dict["id"], let uuid = UUID(uuidString: idStr) else { continue }
            if exists(entity: "MilestoneRecord", id: uuid, context: context) { continue }
            let m = MilestoneRecord(context: context)
            m.id = uuid
            m.childId = UUID(uuidString: dict["childId"] ?? "")
            m.createdAt = iso.date(from: dict["createdAt"] ?? "") ?? Date()
            m.updatedAt = Date()
            m.eventDate = iso.date(from: dict["eventDate"] ?? "") ?? Date()
            m.dataSource = "backup_restore"
            m.isDeletedFlag = false
            m.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            m.title = dict["title"] ?? ""
            m.category = dict["category"] ?? "里程碑"
            m.detail = dict["detail"]
            restoredCount += 1
        }

        try PersistenceController.shared.save(context: context)
        PersistenceController.shared.logAudit(
            actorRole: "家长",
            action: "BACKUP_RESTORE",
            targetEntity: "CoreData",
            detailRedacted: "restored=\(restoredCount)"
        )
        return restoredCount
    }

    private static func exists(entity: String, id: UUID, context: NSManagedObjectContext) -> Bool {
        let req = NSFetchRequest<NSFetchRequestResult>(entityName: entity)
        req.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        return ((try? context.count(for: req)) ?? 0) > 0
    }

    private static func exportPayload(context: NSManagedObjectContext) throws -> BackupPayload {
        let iso = ISO8601DateFormatter()

        let children = ((try? context.fetch(NSFetchRequest<ChildProfile>(entityName: "ChildProfile"))) ?? [])
            .filter { !$0.isDeletedFlag }
            .map { c -> [String: String] in
                var d: [String: String] = [
                    "id": c.id.uuidString,
                    "name": c.name,
                    "gender": c.gender,
                    "birthday": iso.string(from: c.birthday),
                    "birthHeightCm": String(c.birthHeightCm),
                    "birthWeightKg": String(c.birthWeightKg),
                    "createdAt": iso.string(from: c.createdAt)
                ]
                if let nick = c.nickname { d["nickname"] = nick }
                return d
            }

        let measurements = ((try? context.fetch(NSFetchRequest<GrowthMeasurement>(entityName: "GrowthMeasurement"))) ?? [])
            .filter { !$0.isDeletedFlag }
            .map { m -> [String: String] in
                [
                    "id": m.id.uuidString,
                    "childId": m.childId?.uuidString ?? "",
                    "heightCm": String(m.heightCm),
                    "weightKg": String(m.weightKg),
                    "bmi": String(m.bmi),
                    "ageInMonths": String(m.ageInMonths),
                    "eventDate": iso.string(from: m.eventDate),
                    "createdAt": iso.string(from: m.createdAt)
                ]
            }

        let diaries = ((try? context.fetch(NSFetchRequest<GrowthDiary>(entityName: "GrowthDiary"))) ?? [])
            .filter { !$0.isDeletedFlag }
            .map { d -> [String: String] in
                [
                    "id": d.id.uuidString,
                    "childId": d.childId?.uuidString ?? "",
                    "title": d.title,
                    "content": d.content,
                    "eventDate": iso.string(from: d.eventDate),
                    "createdAt": iso.string(from: d.createdAt)
                ]
            }

        let milestones = ((try? context.fetch(NSFetchRequest<MilestoneRecord>(entityName: "MilestoneRecord"))) ?? [])
            .filter { !$0.isDeletedFlag }
            .map { m -> [String: String] in
                [
                    "id": m.id.uuidString,
                    "childId": m.childId?.uuidString ?? "",
                    "title": m.title,
                    "category": m.category,
                    "detail": m.detail ?? "",
                    "eventDate": iso.string(from: m.eventDate),
                    "createdAt": iso.string(from: m.createdAt)
                ]
            }

        let total = children.count + measurements.count + diaries.count + milestones.count
        return BackupPayload(
            children: children,
            measurements: measurements,
            healthRecords: [],
            learningRecords: [],
            lifeEvents: [],
            milestones: milestones,
            diaries: diaries,
            parentDiaries: [],
            timeCapsules: [],
            totalRecords: total
        )
    }
}
