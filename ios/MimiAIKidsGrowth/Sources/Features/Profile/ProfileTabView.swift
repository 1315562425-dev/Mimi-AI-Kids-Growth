import SwiftUI

struct ProfileTabView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showEditChild = false
    @State private var showNewChild = false

    var body: some View {
        NavigationStack {
            List {
                if let child = appState.activeChild {
                    Section("当前宝贝档案") {
                        HStack(spacing: 12) {
                            if let avatar = FileStorageManager.shared.loadImage(relativePath: child.avatarPath) {
                                Image(uiImage: avatar)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 52, height: 52)
                                    .clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(MimiTheme.primary.opacity(0.15))
                                    .frame(width: 52, height: 52)
                                    .overlay {
                                        Text(String(child.name.prefix(1)))
                                            .font(.title3.bold())
                                            .foregroundStyle(MimiTheme.primary)
                                    }
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text(child.name)
                                    .font(.headline)
                                Text("\(child.formattedAge) · 已成长 \(child.growthDaysSinceBirth) 天")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Button("编辑宝贝资料") {
                            showEditChild = true
                        }
                    }
                }

                Section("家庭与未来纪念") {
                    Button("新建宝贝档案") {
                        showNewChild = true
                    }
                }

                Section("系统设置") {
                    NavigationLink("基础设置与隐私") {
                        SettingsView()
                    }
                }
            }
            .navigationTitle("我的")
            .sheet(isPresented: $showEditChild) {
                if let child = appState.activeChild {
                    ChildProfileEditorView(existingChild: child)
                }
            }
            .sheet(isPresented: $showNewChild) {
                ChildProfileEditorView(existingChild: nil)
            }
        }
    }
}
