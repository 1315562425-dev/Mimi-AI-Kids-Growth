import CoreData
import SwiftUI

struct AISettingsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    @State private var provider: AIProviderType = .deepseek
    @State private var endpoint: String = ""
    @State private var modelName: String = ""
    @State private var apiKey: String = ""
    @State private var aiEnabled: Bool = true
    @State private var requireConfirm: Bool = true
    @State private var totalTokens: Int64 = 0
    @State private var totalCostRMB: Double = 0
    @State private var isTesting = false
    @State private var testResult: String?

    @FetchRequest(
        entity: AuditLog.entity(),
        sortDescriptors: [NSSortDescriptor(key: "createdAt", ascending: false)],
        predicate: NSPredicate(format: "action == 'AI_CALL'")
    ) private var aiLogs: FetchedResults<AuditLog>

    var body: some View {
        Form {
            Section("AI 总开关与隐私") {
                Toggle("启用 AI 成长功能", isOn: $aiEnabled)
                Toggle("发送数据前必须家长确认", isOn: $requireConfirm)
                Text("AI 默认不接收原始照片或视频，仅在家长明确确认后发送脱敏后的文本摘要。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("模型与接口配置（DeepSeek 优先）") {
                Picker("服务商", selection: $provider) {
                    ForEach(AIProviderType.allCases) { p in
                        Text(p.displayName).tag(p)
                    }
                }
                .onChange(of: provider) { newProvider in
                    endpoint = newProvider.defaultEndpoint
                    modelName = newProvider.defaultModel
                    apiKey = AIService.shared.loadAPIKey(provider: newProvider.rawValue)
                }

                TextField("API Endpoint", text: $endpoint)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                TextField("模型名称（如 deepseek-chat）", text: $modelName)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                SecureField("API Key（保存在系统 Keychain）", text: $apiKey)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                Button("保存配置") {
                    saveConfig()
                }
                .buttonStyle(.borderedProminent)

                Button(isTesting ? "正在测试连接..." : "测试连接") {
                    saveConfig()
                    Task { await runConnectionTest() }
                }
                .disabled(isTesting)

                if let testResult {
                    Text(testResult)
                        .font(.caption)
                        .foregroundStyle(testResult.contains("成功") ? MimiTheme.secondary : .red)
                }
            }

            Section("用量与费用统计") {
                HStack {
                    Text("累计 Token 用量")
                    Spacer()
                    Text("\(totalTokens)")
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("估算费用 (RMB)")
                    Spacer()
                    Text(String(format: "¥%.4f", totalCostRMB))
                        .foregroundStyle(.secondary)
                }
            }

            Section("AI 使用记录（近 \(min(aiLogs.count, 10)) 条）") {
                if aiLogs.isEmpty {
                    Text("暂无 AI 调用记录").foregroundStyle(.secondary)
                } else {
                    ForEach(aiLogs.prefix(10)) { log in
                        HStack {
                            Text(log.targetEntity)
                                .font(.subheadline)
                            Spacer()
                            Text(log.detailRedacted)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(log.createdAt.formatted(date: .omitted, time: .shortened))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("AI 模型与隐私设置")
        .onAppear(perform: loadConfig)
    }

    private func loadConfig() {
        let settings = PersistenceController.shared.ensureAppSettings()
        provider = AIProviderType(rawValue: settings.aiProvider) ?? .deepseek
        endpoint = settings.aiEndpoint
        modelName = settings.aiModelName
        aiEnabled = settings.aiEnabled
        requireConfirm = settings.requireConfirmBeforeAIUpload
        totalTokens = settings.totalAITokensUsed
        totalCostRMB = settings.estimatedAICostRMB
        apiKey = AIService.shared.loadAPIKey(provider: provider.rawValue)
    }

    private func saveConfig() {
        let settings = PersistenceController.shared.ensureAppSettings()
        settings.aiProvider = provider.rawValue
        settings.aiEndpoint = endpoint
        settings.aiModelName = modelName
        settings.aiEnabled = aiEnabled
        settings.requireConfirmBeforeAIUpload = requireConfirm
        settings.updatedAt = Date()
        do {
            try AIService.shared.saveAPIKey(apiKey, provider: provider.rawValue)
            try PersistenceController.shared.save(context: viewContext)
            appState.showToast("AI 配置已安全保存")
        } catch let err as AppError {
            appState.activeError = err
        } catch {
            appState.activeError = .persistenceFailure(error.localizedDescription)
        }
    }

    private func runConnectionTest() async {
        isTesting = true
        defer { isTesting = false }
        do {
            let reply = try await AIService.shared.testConnection(context: viewContext)
            testResult = "连接成功：\(reply)"
        } catch let err as AppError {
            testResult = "连接失败：\(err.localizedDescription)"
        } catch {
            testResult = "连接失败：\(error.localizedDescription)"
        }
    }
}
