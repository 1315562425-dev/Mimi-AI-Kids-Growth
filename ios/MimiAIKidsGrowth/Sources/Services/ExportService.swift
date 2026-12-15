import CoreData
import Foundation

/// 2.0 通用长期可读导出服务（JSON 元数据、CSV 表格、文件清单）
enum ExportService {
    static func exportChildArchiveJSON(child: ChildProfile, context: NSManagedObjectContext) throws -> URL {
        let items = SearchService.search(query: "", childId: child.id, context: context)
        let records = items.map { item in
            [
                "id": item.id.uuidString,
                "entity": item.entityName,
                "category": item.category,
                "title": item.title,
                "snippet": item.snippet,
                "eventDate": ISO8601DateFormatter().string(from: item.eventDate)
            ]
        }
        let root: [String: Any] = [
            "format": "MimiAIKidsGrowth-Archive-v2",
            "exportedAt": ISO8601DateFormatter().string(from: Date()),
            "child": [
                "id": child.id.uuidString,
                "name": child.name,
                "gender": child.gender,
                "birthday": ISO8601DateFormatter().string(from: child.birthday)
            ],
            "totalRecords": records.count,
            "records": records
        ]

        let data = try JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys])
        let fileName = "MimiArchive_\(child.name)_\(Int(Date().timeIntervalSince1970)).json"
        let rel = try FileStorageManager.shared.saveData(data, subfolder: .exports, fileName: fileName, encrypt: false)
        recordExport(childId: child.id, format: "JSON", fileName: fileName, path: rel, count: records.count, context: context)
        return FileStorageManager.shared.fileURL(for: rel)
    }

    static func exportChildRecordsCSV(child: ChildProfile, context: NSManagedObjectContext) throws -> URL {
        let items = SearchService.search(query: "", childId: child.id, context: context)
        var lines = ["Date,Category,Title,Content"]
        let iso = ISO8601DateFormatter()
        for item in items {
            let cleanTitle = escapeCSV(item.title)
            let cleanSnippet = escapeCSV(item.snippet)
            lines.append("\(iso.string(from: item.eventDate)),\(escapeCSV(item.category)),\(cleanTitle),\(cleanSnippet)")
        }
        let csvString = lines.joined(separator: "\n")
        guard let data = csvString.data(using: .utf8) else {
            throw AppError.storageFailure("CSV 编码失败")
        }
        let fileName = "MimiRecords_\(child.name)_\(Int(Date().timeIntervalSince1970)).csv"
        let rel = try FileStorageManager.shared.saveData(data, subfolder: .exports, fileName: fileName, encrypt: false)
        recordExport(childId: child.id, format: "CSV", fileName: fileName, path: rel, count: items.count, context: context)
        return FileStorageManager.shared.fileURL(for: rel)
    }

    private static func escapeCSV(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }

    private static func recordExport(childId: UUID, format: String, fileName: String, path: String, count: Int, context: NSManagedObjectContext) {
        let now = Date()
        let rec = ExportRecord(context: context)
        rec.id = UUID()
        rec.childId = childId
        rec.createdAt = now
        rec.updatedAt = now
        rec.eventDate = now
        rec.dataSource = "export"
        rec.isDeletedFlag = false
        rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        rec.exportFormat = format
        rec.fileName = fileName
        rec.fileRelativePath = path
        rec.totalItems = Int32(count)
        try? PersistenceController.shared.save(context: context)
    }
}
