import CoreData
import SwiftUI

struct QuickRecordSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var selectedType: QuickType = .diary
    @State private var title: String = ""
    @State private var content: String = ""
    @State private var heightText: String = ""
    @State private var weightText: String = ""
    @State private var eventDate: Date = Date()
    @State private var attachments: [PendingMediaAttachment] = []

    enum QuickType: String, CaseIterable, Identifiable {
        case diary = "成长日记"
        case measurement = "身高体重"
        case learning = "学习记录"
        case health = "健康记录"
        case milestone = "里程碑"

        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("记录类型") {
                    Picker("类型", selection: $selectedType) {
                        ForEach(QuickType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    DatePicker("日期", selection: $eventDate, displayedComponents: [.date, .hourAndMinute])
                }

                if selectedType == .measurement {
                    Section("身体测量") {
                        TextField("身高 (cm)", text: $heightText)
                            .keyboardType(.decimalPad)
                        TextField("体重 (kg)", text: $weightText)
                            .keyboardType(.decimalPad)
                    }
                } else {
                    Section("记录内容") {
                        TextField("标题", text: $title)
                        TextEditor(text: $content)
                            .frame(minHeight: 110)
                    }
                    MediaAttachmentPickerSection(attachments: $attachments)
                }
            }
            .navigationTitle("快捷记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { saveQuickRecord() }
                }
            }
        }
    }

    private func saveQuickRecord() {
        let now = Date()
        var targetEntity: String?
        var targetId: UUID?
        var mediaTitle = title

        switch selectedType {
        case .measurement:
            let h = Double(heightText) ?? 0
            let w = Double(weightText) ?? 0
            guard h > 0 || w > 0 else {
                appState.activeError = .validationFailure("请输入有效的身高或体重")
                return
            }
            let record = GrowthMeasurement(context: viewContext)
            record.id = UUID()
            record.childId = child.id
            record.createdAt = now
            record.updatedAt = now
            record.eventDate = eventDate
            record.dataSource = "manual"
            record.isDeletedFlag = false
            record.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            record.heightCm = h
            record.weightKg = w
            record.bmi = (h > 0 && w > 0) ? w / pow(h / 100.0, 2) : 0
            record.ageInMonths = Int32(child.ageInMonthsNow)

        case .diary:
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty || !content.isEmpty else {
                appState.activeError = .validationFailure("请输入标题或内容")
                return
            }
            let diary = GrowthDiary(context: viewContext)
            diary.id = UUID()
            diary.childId = child.id
            diary.createdAt = now
            diary.updatedAt = now
            diary.eventDate = eventDate
            diary.dataSource = "manual"
            diary.isDeletedFlag = false
            diary.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            diary.title = trimmed.isEmpty ? "日常记录" : trimmed
            diary.content = content
            targetEntity = "GrowthDiary"
            targetId = diary.id
            mediaTitle = diary.title

        case .learning:
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                appState.activeError = .validationFailure("请输入学习内容标题")
                return
            }
            let rec = LearningRecord(context: viewContext)
            rec.id = UUID()
            rec.childId = child.id
            rec.createdAt = now
            rec.updatedAt = now
            rec.eventDate = eventDate
            rec.dataSource = "manual"
            rec.isDeletedFlag = false
            rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            rec.category = "阅读"
            rec.title = trimmed
            rec.learningContent = content
            targetEntity = "LearningRecord"
            targetId = rec.id
            mediaTitle = rec.title

        case .health:
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                appState.activeError = .validationFailure("请输入健康记录标题")
                return
            }
            let rec = HealthRecord(context: viewContext)
            rec.id = UUID()
            rec.childId = child.id
            rec.createdAt = now
            rec.updatedAt = now
            rec.eventDate = eventDate
            rec.dataSource = "manual"
            rec.isDeletedFlag = false
            rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            rec.recordType = "日常健康"
            rec.title = trimmed
            rec.notes = content
            targetEntity = "HealthRecord"
            targetId = rec.id
            mediaTitle = rec.title

        case .milestone:
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                appState.activeError = .validationFailure("请输入里程碑标题")
                return
            }
            let rec = MilestoneRecord(context: viewContext)
            rec.id = UUID()
            rec.childId = child.id
            rec.createdAt = now
            rec.updatedAt = now
            rec.eventDate = eventDate
            rec.dataSource = "manual"
            rec.isDeletedFlag = false
            rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            rec.title = trimmed
            rec.category = "自定义里程碑"
            rec.detail = content
            rec.isCustom = true
            rec.ageDescription = child.formattedAge
            targetEntity = "MilestoneRecord"
            targetId = rec.id
            mediaTitle = rec.title
        }

        do {
            try PersistenceController.shared.save(context: viewContext)

            if let targetEntity, let targetId {
                for att in attachments {
                    if att.mediaType == "photo", let img = att.image {
                        _ = try? MediaService.importPhoto(
                            image: img,
                            rawData: att.rawData,
                            child: child,
                            title: mediaTitle,
                            captureDate: eventDate,
                            linkedEntity: targetEntity,
                            linkedRecordId: targetId,
                            context: viewContext
                        )
                    } else if att.mediaType == "video", let url = att.videoURL {
                        _ = try? MediaService.importVideo(
                            from: url,
                            child: child,
                            title: mediaTitle,
                            captureDate: eventDate,
                            linkedEntity: targetEntity,
                            linkedRecordId: targetId,
                            context: viewContext
                        )
                        try? FileManager.default.removeItem(at: url)
                    }
                }
            }

            appState.triggerRefresh()
            appState.showToast("已保存\(selectedType.rawValue)")
            dismiss()
        } catch let error as AppError {
            appState.activeError = error
        } catch {
            appState.activeError = .persistenceFailure(error.localizedDescription)
        }
    }
}
