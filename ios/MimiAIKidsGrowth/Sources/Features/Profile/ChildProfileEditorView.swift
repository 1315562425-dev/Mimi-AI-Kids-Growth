import PhotosUI
import SwiftUI

struct ChildProfileEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let existingChild: ChildProfile?

    @State private var name: String = ""
    @State private var nickname: String = ""
    @State private var gender: String = "女"
    @State private var birthday: Date = Date()
    @State private var birthHeightText: String = "50.0"
    @State private var birthWeightText: String = "3.30"
    @State private var bloodType: String = ""
    @State private var fatherName: String = ""
    @State private var motherName: String = ""
    @State private var notes: String = ""

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var avatarImage: UIImage?

    private let genders = ["男", "女", "保密"]
    private let bloodTypes = ["", "A", "B", "AB", "O", "未知"]

    var body: some View {
        NavigationStack {
            Form {
                Section("头像") {
                    HStack(spacing: 16) {
                        if let avatarImage {
                            Image(uiImage: avatarImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 64, height: 64)
                                .clipShape(Circle())
                        } else {
                            Circle()
                                .fill(MimiTheme.primary.opacity(0.15))
                                .frame(width: 64, height: 64)
                                .overlay {
                                    Image(systemName: "camera.fill")
                                        .foregroundStyle(MimiTheme.primary)
                                }
                        }

                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            Text("选择宝宝头像")
                        }
                    }
                }

                Section("基础信息") {
                    TextField("宝宝姓名（必填）", text: $name)
                    TextField("昵称 / 小名", text: $nickname)
                    Picker("性别", selection: $gender) {
                        ForEach(genders, id: \.self) { Text($0) }
                    }
                    DatePicker("出生日期", selection: $birthday, in: ...Date(), displayedComponents: .date)
                }

                Section("出生体格与血型") {
                    HStack {
                        Text("出生身长 (cm)")
                        Spacer()
                        TextField("50.0", text: $birthHeightText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("出生体重 (kg)")
                        Spacer()
                        TextField("3.30", text: $birthWeightText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    Picker("血型（可选）", selection: $bloodType) {
                        ForEach(bloodTypes, id: \.self) { type in
                            Text(type.isEmpty ? "不填写" : type).tag(type)
                        }
                    }
                }

                Section("父母资料") {
                    TextField("爸爸姓名 / 称呼", text: $fatherName)
                    TextField("妈妈姓名 / 称呼", text: $motherName)
                }

                Section("备注") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 80)
                }
            }
            .navigationTitle(existingChild == nil ? "创建宝宝档案" : "编辑宝宝资料")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { saveProfile() }
                }
            }
            .onAppear(perform: loadExisting)
            .onChange(of: selectedPhotoItem) { newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        await MainActor.run {
                            self.avatarImage = image
                        }
                    }
                }
            }
        }
    }

    private func loadExisting() {
        guard let existingChild else { return }
        name = existingChild.name
        nickname = existingChild.nickname ?? ""
        gender = existingChild.gender
        birthday = existingChild.birthday
        birthHeightText = existingChild.birthHeightCm > 0 ? String(format: "%.1f", existingChild.birthHeightCm) : ""
        birthWeightText = existingChild.birthWeightKg > 0 ? String(format: "%.2f", existingChild.birthWeightKg) : ""
        bloodType = existingChild.bloodType ?? ""
        fatherName = existingChild.fatherName ?? ""
        motherName = existingChild.motherName ?? ""
        notes = existingChild.notes ?? ""
        avatarImage = FileStorageManager.shared.loadImage(relativePath: existingChild.avatarPath)
    }

    private func saveProfile() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            appState.activeError = .validationFailure("请输入宝宝姓名")
            return
        }

        let now = Date()
        let child = existingChild ?? ChildProfile(context: viewContext)
        if existingChild == nil {
            child.id = UUID()
            child.createdAt = now
            child.dataSource = "manual"
            child.isDeletedFlag = false
            child.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        }
        child.updatedAt = now
        child.eventDate = birthday
        child.name = trimmedName
        child.nickname = nickname.isEmpty ? nil : nickname
        child.gender = gender
        child.birthday = birthday
        child.birthHeightCm = Double(birthHeightText) ?? 0
        child.birthWeightKg = Double(birthWeightText) ?? 0
        child.bloodType = bloodType.isEmpty ? nil : bloodType
        child.fatherName = fatherName.isEmpty ? nil : fatherName
        child.motherName = motherName.isEmpty ? nil : motherName
        child.notes = notes.isEmpty ? nil : notes

        if let avatarImage {
            if let saved = try? FileStorageManager.shared.saveImage(avatarImage, subfolder: .avatars, baseName: "avatar_\(child.id.uuidString)", encrypt: false) {
                child.avatarPath = saved.originalPath
            }
        }

        do {
            try PersistenceController.shared.save(context: viewContext)
            appState.selectChild(child)
            appState.showToast("宝宝档案已保存")
            dismiss()
        } catch let error as AppError {
            appState.activeError = error
        } catch {
            appState.activeError = .persistenceFailure(error.localizedDescription)
        }
    }
}
