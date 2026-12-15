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

                    Section("家庭共享与未来纪念") {
                        NavigationLink {
                            FamilyManagementView()
                        } label: {
                            Label("家庭成员与权限管理", systemImage: "person.3.fill")
                        }

                        NavigationLink {
                            FamilyRelationshipsView(child: child)
                        } label: {
                            Label("家庭人物关系档案", systemImage: "figure.2.and.child.holdinghands")
                        }

                        NavigationLink {
                            ParentDiaryView(child: child)
                        } label: {
                            Label("父母私人日记", systemImage: "lock.doc.fill")
                        }

                        NavigationLink {
                            TimeCapsuleView(child: child)
                        } label: {
                            Label("未来时间胶囊", systemImage: "hourglass")
                        }

                        NavigationLink {
                            MemorialBooksView(child: child)
                        } label: {
                            Label("家庭年度记忆册与十八岁纪念", systemImage: "books.vertical.fill")
                        }

                        NavigationLink {
                            FutureSelfView(child: child)
                        } label: {
                            Label("给未来的自己", systemImage: "person.wave.2.fill")
                        }

                        NavigationLink {
                            BirthdayCeremonyView(child: child)
                        } label: {
                            Label("生日成长仪式", systemImage: "birthday.cake.fill")
                        }
                    }
                }

                Section("档案与系统设置") {
                    Button("新建宝贝档案") {
                        showNewChild = true
                    }
                    NavigationLink("数据备份与恢复") {
                        BackupAndDataView()
                    }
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
