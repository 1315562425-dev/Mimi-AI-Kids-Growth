import CoreData
import SwiftUI

struct HealthArchiveView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var selectedSection = 0
    @State private var showAddHealth = false
    @State private var showAddMedication = false
    @State private var searchText = ""

    @FetchRequest private var healthRecords: FetchedResults<HealthRecord>
    @FetchRequest private var medications: FetchedResults<MedicationRecord>
    @FetchRequest private var vaccines: FetchedResults<VaccinationRecord>

    init(child: ChildProfile) {
        self.child = child
        _healthRecords = FetchRequest<HealthRecord>(
            entity: HealthRecord.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
        _medications = FetchRequest<MedicationRecord>(
            entity: MedicationRecord.entity(),
            sortDescriptors: [NSSortDescriptor(key: "startDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
        _vaccines = FetchRequest<VaccinationRecord>(
            entity: VaccinationRecord.entity(),
            sortDescriptors: [NSSortDescriptor(key: "recommendedAgeMonths", ascending: true)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("健康模块", selection: $selectedSection) {
                Text("健康时间轴").tag(0)
                Text("用药历史").tag(1)
                Text("疫苗程序").tag(2)
            }
            .pickerStyle(.segmented)
            .padding()

            if selectedSection == 0 {
                healthTimelineList
            } else if selectedSection == 1 {
                medicationList
            } else {
                vaccineList
            }
        }
        .searchable(text: $searchText, prompt: "搜索就诊、症状、药物或疫苗")
        .navigationTitle("健康档案")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if selectedSection == 1 {
                    Button { showAddMedication = true } label: { Image(systemName: "plus") }
                } else if selectedSection == 0 {
                    Button { showAddHealth = true } label: { Image(systemName: "plus") }
                }
            }
        }
        .onAppear {
            VaccinationScheduleService.seedScheduleIfNeeded(for: child, context: viewContext)
        }
        .sheet(isPresented: $showAddHealth) {
            AddHealthRecordSheet(child: child)
        }
        .sheet(isPresented: $showAddMedication) {
            AddMedicationSheet(child: child)
        }
    }

    private var healthTimelineList: some View {
        let filtered = healthRecords.filter {
            searchText.isEmpty ||
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            ($0.symptoms?.localizedCaseInsensitiveContains(searchText) ?? false) ||
            ($0.hospital?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
        return List {
            if filtered.isEmpty {
                Text("暂无健康档案记录")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(filtered) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("[\(item.recordType)] \(item.title)")
                                .font(.headline)
                            Spacer()
                            Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if let hospital = item.hospital, !hospital.isEmpty {
                            Text("医院/科室：\(hospital) \(item.department ?? "")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if let advice = item.doctorAdvice, !advice.isEmpty {
                            Text("医嘱：\(advice)")
                                .font(.subheadline)
                        }
                        if let followUp = item.followUpDate {
                            Label("复查时间：\(followUp.formatted(date: .abbreviated, time: .omitted))", systemImage: "bell.badge")
                                .font(.caption)
                                .foregroundStyle(MimiTheme.primary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { offsets in
                    for idx in offsets {
                        filtered[idx].isDeletedFlag = true
                        filtered[idx].deletedAt = Date()
                    }
                    try? PersistenceController.shared.save(context: viewContext)
                }
            }
        }
    }

    private var medicationList: some View {
        let filtered = medications.filter {
            searchText.isEmpty || $0.medicationName.localizedCaseInsensitiveContains(searchText)
        }
        return List {
            Section {
                Text("提示：用药记录仅作家庭健康备忘，任何加减药或停药请务必遵从执业医师指导。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("用药历史") {
                if filtered.isEmpty {
                    Text("暂无用药记录").foregroundStyle(.secondary)
                } else {
                    ForEach(filtered) { med in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(med.medicationName).font(.headline)
                            Text("剂量：\(med.dosage) · 频次：\(med.frequency)")
                                .font(.subheadline)
                            Text("开始：\(med.startDate.formatted(date: .abbreviated, time: .omitted))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            filtered[idx].isDeletedFlag = true
                            filtered[idx].deletedAt = Date()
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                    }
                }
            }
        }
    }

    private var vaccineList: some View {
        let filtered = vaccines.filter {
            searchText.isEmpty || $0.vaccineName.localizedCaseInsensitiveContains(searchText)
        }
        return List {
            Section {
                Text("官方来源：\(VaccinationScheduleService.officialSource)\n更新时间：\(VaccinationScheduleService.sourceUpdatedAt)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("疫苗接种计划") {
                ForEach(filtered) { vaccine in
                    HStack {
                        Button {
                            vaccine.isCompleted.toggle()
                            vaccine.administeredDate = vaccine.isCompleted ? Date() : nil
                            vaccine.updatedAt = Date()
                            try? PersistenceController.shared.save(context: viewContext)
                        } label: {
                            Image(systemName: vaccine.isCompleted ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(vaccine.isCompleted ? MimiTheme.secondary : .secondary)
                                .font(.title3)
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(vaccine.vaccineName) 第\(vaccine.doseNumber)剂")
                                .font(.subheadline.weight(.medium))
                            Text("建议月龄：\(vaccine.recommendedAgeMonths)月龄")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if vaccine.isCompleted, let date = vaccine.administeredDate {
                            Text(date.formatted(date: .numeric, time: .omitted))
                                .font(.caption)
                                .foregroundStyle(MimiTheme.secondary)
                        }
                    }
                }
            }
        }
    }
}

private struct AddHealthRecordSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var recordType = "体检"
    @State private var title = ""
    @State private var eventDate = Date()
    @State private var symptoms = ""
    @State private var allergyInfo = ""
    @State private var hospital = ""
    @State private var department = ""
    @State private var doctorAdvice = ""
    @State private var hasFollowUp = false
    @State private var followUpDate = Date().addingTimeInterval(86400 * 7)

    private let types = ["出生资料", "过敏情况", "既往病史", "疾病就诊", "体检", "牙科检查", "视力检查", "检查报告"]

    var body: some View {
        NavigationStack {
            Form {
                Picker("记录类型", selection: $recordType) {
                    ForEach(types, id: \.self) { Text($0) }
                }
                TextField("标题（必填）", text: $title)
                DatePicker("日期", selection: $eventDate, displayedComponents: .date)
                TextField("症状 / 表现", text: $symptoms)
                TextField("过敏信息", text: $allergyInfo)
                TextField("医院名称", text: $hospital)
                TextField("科室", text: $department)
                TextField("医生建议", text: $doctorAdvice)
                Toggle("设置复查提醒", isOn: $hasFollowUp)
                if hasFollowUp {
                    DatePicker("复查日期", selection: $followUpDate, displayedComponents: .date)
                }
            }
            .navigationTitle("新增健康记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else {
                            appState.activeError = .validationFailure("请输入标题")
                            return
                        }
                        let now = Date()
                        let rec = HealthRecord(context: viewContext)
                        rec.id = UUID()
                        rec.childId = child.id
                        rec.createdAt = now
                        rec.updatedAt = now
                        rec.eventDate = eventDate
                        rec.dataSource = "manual"
                        rec.isDeletedFlag = false
                        rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        rec.recordType = recordType
                        rec.title = trimmed
                        rec.symptoms = symptoms.isEmpty ? nil : symptoms
                        rec.allergyInfo = allergyInfo.isEmpty ? nil : allergyInfo
                        rec.hospital = hospital.isEmpty ? nil : hospital
                        rec.department = department.isEmpty ? nil : department
                        rec.doctorAdvice = doctorAdvice.isEmpty ? nil : doctorAdvice
                        rec.followUpDate = hasFollowUp ? followUpDate : nil

                        if hasFollowUp {
                            let reminder = ReminderRecord(context: viewContext)
                            reminder.id = UUID()
                            reminder.childId = child.id
                            reminder.createdAt = now
                            reminder.updatedAt = now
                            reminder.eventDate = followUpDate
                            reminder.dataSource = "manual"
                            reminder.isDeletedFlag = false
                            reminder.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                            reminder.reminderType = "复查提醒"
                            reminder.title = "复查：\(trimmed)"
                            reminder.body = hospital.isEmpty ? "请按时复查" : "前往 \(hospital) 复查"
                            reminder.dueDate = followUpDate
                            reminder.isCompleted = false
                        }

                        try? PersistenceController.shared.save(context: viewContext)
                        appState.triggerRefresh()
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct AddMedicationSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var name = ""
    @State private var dosage = ""
    @State private var frequency = ""
    @State private var startDate = Date()

    var body: some View {
        NavigationStack {
            Form {
                TextField("药品名称", text: $name)
                TextField("单次剂量（如 5ml）", text: $dosage)
                TextField("用药频次（如 每日三次）", text: $frequency)
                DatePicker("开始日期", selection: $startDate, displayedComponents: .date)
            }
            .navigationTitle("新增用药记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else {
                            appState.activeError = .validationFailure("请输入药品名称")
                            return
                        }
                        let now = Date()
                        let med = MedicationRecord(context: viewContext)
                        med.id = UUID()
                        med.childId = child.id
                        med.createdAt = now
                        med.updatedAt = now
                        med.eventDate = startDate
                        med.dataSource = "manual"
                        med.isDeletedFlag = false
                        med.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        med.medicationName = trimmed
                        med.dosage = dosage
                        med.frequency = frequency
                        med.startDate = startDate
                        try? PersistenceController.shared.save(context: viewContext)
                        dismiss()
                    }
                }
            }
        }
    }
}
