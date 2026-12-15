import CoreData
import SwiftUI
import UniformTypeIdentifiers

struct BackupAndDataView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    @State private var passphrase = ""
    @State private var restorePassphrase = ""
    @State private var exportedBackupURL: URL?
    @State private var showFileImporter = false
    @State private var pendingImportURL: URL?
    @State private var previewResult: (preview: BackupPreviewInfo, payload: BackupPayload)?
    @State private var showRestoreConfirm = false
    @State private var exportedGenericURL: URL?
    @State private var integrityReport: IntegrityCheckReport?

    @FetchRequest(
        entity: BackupRecord.entity(),
        sortDescriptors: [NSSortDescriptor(key: "createdAt", ascending: false)],
        predicate: NSPredicate(format: "isDeletedFlag == NO")
    ) private var backups: FetchedResults<BackupRecord>

    @FetchRequest(
        entity: AuditLog.entity(),
        sortDescriptors: [NSSortDescriptor(key: "createdAt", ascending: false)]
    ) private var auditLogs: FetchedResults<AuditLog>

    var body: some View {
        List {
            Section("创建本地加密备份") {
                SecureField("加密口令（留空则生成未加密备份）", text: $passphrase)
                Text("重要提示：请妥善抄写并保存加密恢复口令（勿仅存于本机）。遗失口令将无法解密恢复加密备份。")
                    .font(.caption)
                    .foregroundStyle(MimiTheme.accentGold)
                Button("立即生成真实备份文件") {
                    do {
                        let result = try BackupService.createBackup(
                            passphrase: passphrase.isEmpty ? nil : passphrase,
                            context: viewContext
                        )
                        exportedBackupURL = result.url
                        passphrase = ""
                        appState.showToast("备份文件已生成并完成 SHA-256 校验")
                    } catch let err as AppError {
                        appState.activeError = err
                    } catch {
                        appState.activeError = .backupFailure(error.localizedDescription)
                    }
                }
                .buttonStyle(.borderedProminent)

                if let exportedBackupURL {
                    ShareLink(item: exportedBackupURL) {
                        Label("导出到「文件」App / 电脑 / 外置硬盘", systemImage: "externaldrive.badge.plus")
                    }
                }
            }

            Section("从备份文件校验与恢复") {
                SecureField("若备份已加密，请输入恢复口令", text: $restorePassphrase)
                Button("选择 .mimibackup 文件并预览") {
                    showFileImporter = true
                }
                .buttonStyle(.bordered)
            }

            Section("历史备份记录 (\(backups.count))") {
                if backups.isEmpty {
                    Text("暂无备份记录").foregroundStyle(.secondary)
                } else {
                    ForEach(backups) { b in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(b.fileName).font(.subheadline.weight(.medium))
                                Spacer()
                                Text(b.isEncrypted ? "AES-GCM 加密" : "未加密")
                                    .font(.caption)
                                    .foregroundStyle(b.isEncrypted ? MimiTheme.secondary : .secondary)
                            }
                            Text("记录数：\(b.totalRecordsCount) · 大小：\(b.totalBytes) B · SHA-256: \(b.checksumSHA256.prefix(12))...")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("通用长期可读导出 (JSON / CSV)") {
                if let child = appState.activeChild {
                    HStack {
                        Button("导出 JSON 档案") {
                            exportedGenericURL = try? ExportService.exportChildArchiveJSON(child: child, context: viewContext)
                        }
                        .buttonStyle(.bordered)

                        Button("导出 CSV 表格") {
                            exportedGenericURL = try? ExportService.exportChildRecordsCSV(child: child, context: viewContext)
                        }
                        .buttonStyle(.bordered)
                    }
                    if let exportedGenericURL {
                        ShareLink(item: exportedGenericURL) {
                            Label("分享 / 保存导出文件", systemImage: "square.and.arrow.up")
                        }
                    }
                } else {
                    Text("请先在首页选择或创建宝宝档案").foregroundStyle(.secondary)
                }
            }

            Section("数据完整性检查") {
                Button("执行完整性体检") {
                    integrityReport = DataIntegrityService.runFullCheck(context: viewContext)
                }
                .buttonStyle(.bordered)

                if let report = integrityReport {
                    Text("数据版本：v\(report.schemaVersion) · 已检媒体：\(report.totalMediaChecked) 项 · 问题数：\(report.issues.count)")
                        .font(.caption)
                        .foregroundStyle(report.isHealthy ? MimiTheme.secondary : MimiTheme.primary)
                    ForEach(report.issues) { issue in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(issue.category).font(.caption.bold())
                            Text(issue.description).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    if report.issues.contains(where: \.canAutoRepair) {
                        Button("安全修复缺失缩略图引用") {
                            let fixed = DataIntegrityService.repairMissingThumbnails(context: viewContext)
                            integrityReport = DataIntegrityService.runFullCheck(context: viewContext)
                            appState.showToast("已安全修复 \(fixed) 项缩略图引用")
                        }
                        .font(.caption)
                    }
                }
            }

            Section("安全与操作审计日志（脱敏）") {
                ForEach(auditLogs.prefix(10)) { log in
                    HStack {
                        Text(log.action).font(.caption.bold())
                        Text(log.detailRedacted).font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Text(log.createdAt.formatted(date: .omitted, time: .shortened))
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("备份、恢复与数据安全")
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.data]) { result in
            switch result {
            case .success(let url):
                let accessing = url.startAccessingSecurityScopedResource()
                defer { if accessing { url.stopAccessingSecurityScopedResource() } }
                do {
                    previewResult = try BackupService.previewBackup(
                        at: url,
                        passphrase: restorePassphrase.isEmpty ? nil : restorePassphrase
                    )
                    showRestoreConfirm = true
                } catch let err as AppError {
                    appState.activeError = err
                } catch {
                    appState.activeError = .backupFailure(error.localizedDescription)
                }
            case .failure(let err):
                appState.activeError = .backupFailure(err.localizedDescription)
            }
        }
        .alert("备份校验通过 — 确认恢复？", isPresented: $showRestoreConfirm) {
            Button("取消", role: .cancel) {}
            Button("确认恢复") {
                guard let payload = previewResult?.payload else { return }
                do {
                    let count = try BackupService.restore(payload: payload, context: viewContext)
                    appState.loadInitialState()
                    appState.triggerRefresh()
                    appState.showToast("已成功恢复 \(count) 条记录")
                } catch let err as AppError {
                    appState.activeError = err
                } catch {
                    appState.activeError = .backupFailure(error.localizedDescription)
                }
            }
        } message: {
            if let p = previewResult?.preview {
                Text("备份时间：\(p.createdAt.formatted(date: .abbreviated, time: .shortened))\n包含宝宝档案：\(p.childrenCount) 个\n包含记录总数：\(p.totalRecords) 条\nSHA-256 校验：\(p.checksumValid ? "通过" : "失败")")
            }
        }
    }
}
