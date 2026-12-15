import SwiftUI

struct SettingsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    @State private var aiEnabled: Bool = true
    @State private var requireConfirmBeforeUpload: Bool = true
    @State private var encryptMedia: Bool = true
    @State private var showAboutAlert = false

    var body: some View {
        Form {
            Section("外观模式") {
                Picker("主题模式", selection: Binding(
                    get: { appState.appearanceMode },
                    set: { appState.setAppearance($0) }
                )) {
                    Text("跟随系统").tag("system")
                    Text("浅色模式").tag("light")
                    Text("深色模式").tag("dark")
                }
                .pickerStyle(.segmented)
            }

            Section("隐私与安全") {
                Toggle("上传 AI 前必须家长确认", isOn: $requireConfirmBeforeUpload)
                    .onChange(of: requireConfirmBeforeUpload) { newValue in
                        updateSettings { $0.requireConfirmBeforeAIUpload = newValue }
                    }
                Toggle("本地媒体文件 AES-GCM 加密", isOn: $encryptMedia)
                    .onChange(of: encryptMedia) { newValue in
                        updateSettings { $0.encryptMediaFiles = newValue }
                    }
                Text("所有儿童成长数据默认仅保存在您的设备本地，不建立公开主页、不用于模型训练。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("AI 功能") {
                Toggle("启用 AI 成长分析", isOn: $aiEnabled)
                    .onChange(of: aiEnabled) { newValue in
                        updateSettings { $0.aiEnabled = newValue }
                    }
                Button("前往 AI 成长配置 API Key") {
                    appState.selectedTab = .aiGrowth
                }
            }

            Section("数据备份与导出") {
                NavigationLink("加密备份、导出与恢复") {
                    BackupAndDataView()
                }
                Text("支持 AES-GCM 加密本地备份、文件 App 导出、SHA-256 校验与恢复预览。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("关于软件") {
                HStack {
                    Text("版本")
                    Spacer()
                    Text("1.0.0 (iOS 16.6+)")
                        .foregroundStyle(.secondary)
                }
                Button("隐私与数据承诺") {
                    showAboutAlert = true
                }
            }
        }
        .navigationTitle("基础设置")
        .onAppear {
            let settings = PersistenceController.shared.ensureAppSettings()
            aiEnabled = settings.aiEnabled
            requireConfirmBeforeUpload = settings.requireConfirmBeforeAIUpload
            encryptMedia = settings.encryptMediaFiles
        }
        .alert("咪咪 AI 宝贝成长档案", isPresented: $showAboutAlert) {
            Button("确定", role: .cancel) {}
        } message: {
            Text("专为家庭打造的长期数字记忆博物馆。数据由您完全掌控，支持本地加密存储与完整导出恢复。")
        }
    }

    private func updateSettings(_ mutate: (AppSettings) -> Void) {
        let settings = PersistenceController.shared.ensureAppSettings()
        mutate(settings)
        settings.updatedAt = Date()
        try? PersistenceController.shared.save(context: viewContext)
    }
}
