import Charts
import CoreData
import SwiftUI

struct PhysicalGrowthView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var showAddSheet = false
    @State private var chartMetric: ChartMetric = .height

    enum ChartMetric: String, CaseIterable, Identifiable {
        case height = "身高曲线 (cm)"
        case weight = "体重曲线 (kg)"
        var id: String { rawValue }
    }

    @FetchRequest private var measurements: FetchedResults<GrowthMeasurement>

    init(child: ChildProfile) {
        self.child = child
        _measurements = FetchRequest<GrowthMeasurement>(
            entity: GrowthMeasurement.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: true)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            Section {
                Picker("图表指标", selection: $chartMetric) {
                    ForEach(ChartMetric.allCases) { metric in
                        Text(metric.rawValue).tag(metric)
                    }
                }
                .pickerStyle(.segmented)

                if measurements.isEmpty {
                    Text("添加测量记录后，将在此展示儿童生长曲线与同龄参考标准。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 12)
                } else {
                    Chart {
                        ForEach(measurements) { item in
                            let val = chartMetric == .height ? item.heightCm : item.weightKg
                            if val > 0 {
                                LineMark(
                                    x: .value("月龄", item.ageInMonths),
                                    y: .value("实测值", val)
                                )
                                .foregroundStyle(MimiTheme.primary)
                                PointMark(
                                    x: .value("月龄", item.ageInMonths),
                                    y: .value("实测值", val)
                                )
                                .foregroundStyle(MimiTheme.primary)

                                let ref = GrowthStandardsService.reference(ageMonths: Int(item.ageInMonths), gender: child.gender)
                                let refVal = chartMetric == .height ? ref.medianHeightCm : ref.medianWeightKg
                                LineMark(
                                    x: .value("月龄", item.ageInMonths),
                                    y: .value("参考中位数", refVal),
                                    series: .value("系列", "参考中位数")
                                )
                                .foregroundStyle(MimiTheme.secondary.opacity(0.6))
                                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                            }
                        }
                    }
                    .frame(height: 200)
                    .chartXAxisLabel("月龄 (个月)")

                    Text("参考标准：\(GrowthStandardsService.sourceName)（更新：\(GrowthStandardsService.sourceUpdatedAt)）。实线为实测值，虚线为同龄同性别参考中位数。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("生长曲线")
            }

            Section("历史测量记录（共 \(measurements.count) 条）") {
                if measurements.isEmpty {
                    Text("暂无测量记录")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(measurements.reversed()) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                    .font(.headline)
                                Text("(\(item.ageInMonths) 个月)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                if item.heightCm > 0 {
                                    Text(String(format: "%.1f cm", item.heightCm))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(MimiTheme.secondary)
                                }
                                if item.weightKg > 0 {
                                    Text(String(format: "%.2f kg", item.weightKg))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(MimiTheme.softBlue)
                                }
                            }
                            if let bmiNote = item.bmiPercentileNote, !bmiNote.isEmpty {
                                Text(bmiNote)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            if item.headCircumferenceCm > 0 || item.teethCount > 0 || item.visionLeft != nil {
                                HStack(spacing: 12) {
                                    if item.headCircumferenceCm > 0 {
                                        Text(String(format: "头围 %.1fcm", item.headCircumferenceCm))
                                    }
                                    if item.teethCount > 0 {
                                        Text("牙齿 \(item.teethCount)颗")
                                    }
                                    if let vl = item.visionLeft, !vl.isEmpty {
                                        Text("左视力 \(vl)")
                                    }
                                    if let vr = item.visionRight, !vr.isEmpty {
                                        Text("右视力 \(vr)")
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete(perform: deleteMeasurements)
                }
            }
        }
        .navigationTitle("身体发育")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            AddMeasurementSheet(child: child)
        }
    }

    private func deleteMeasurements(offsets: IndexSet) {
        let reversed = Array(measurements.reversed())
        for idx in offsets {
            let item = reversed[idx]
            item.isDeletedFlag = true
            item.deletedAt = Date()
        }
        try? PersistenceController.shared.save(context: viewContext)
        appState.triggerRefresh()
    }
}

private struct AddMeasurementSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var eventDate = Date()
    @State private var heightText = ""
    @State private var weightText = ""
    @State private var headText = ""
    @State private var visionLeft = ""
    @State private var visionRight = ""
    @State private var teethCountText = ""
    @State private var toothChangeNote = ""
    @State private var postureNote = ""
    @State private var otherNote = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("测量日期") {
                    DatePicker("日期", selection: $eventDate, in: child.birthday...Date(), displayedComponents: .date)
                }
                Section("基础体格") {
                    TextField("身高 (cm)", text: $heightText).keyboardType(.decimalPad)
                    TextField("体重 (kg)", text: $weightText).keyboardType(.decimalPad)
                    TextField("头围 (cm，可选)", text: $headText).keyboardType(.decimalPad)
                }
                Section("视力、牙齿与体态") {
                    TextField("左眼视力 (如 5.0)", text: $visionLeft)
                    TextField("右眼视力 (如 5.0)", text: $visionRight)
                    TextField("牙齿颗数", text: $teethCountText).keyboardType(.numberPad)
                    TextField("换牙情况", text: $toothChangeNote)
                    TextField("体态观察", text: $postureNote)
                    TextField("其他备注", text: $otherNote)
                }
            }
            .navigationTitle("新增身体发育记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存") { save() } }
            }
        }
    }

    private func save() {
        let h = Double(heightText) ?? 0
        let w = Double(weightText) ?? 0
        let head = Double(headText) ?? 0
        guard h > 0 || w > 0 || head > 0 else {
            appState.activeError = .validationFailure("请至少输入身高、体重或头围")
            return
        }

        let months = max(0, Calendar.current.dateComponents([.month], from: child.birthday, to: eventDate).month ?? 0)
        let eval = GrowthStandardsService.evaluate(heightCm: h, weightKg: w, ageMonths: months, gender: child.gender)

        let m = GrowthMeasurement(context: viewContext)
        let now = Date()
        m.id = UUID()
        m.childId = child.id
        m.createdAt = now
        m.updatedAt = now
        m.eventDate = eventDate
        m.dataSource = "manual"
        m.isDeletedFlag = false
        m.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        m.heightCm = h
        m.weightKg = w
        m.bmi = (h > 0 && w > 0) ? w / pow(h / 100.0, 2) : 0
        m.headCircumferenceCm = head
        m.visionLeft = visionLeft.isEmpty ? nil : visionLeft
        m.visionRight = visionRight.isEmpty ? nil : visionRight
        m.teethCount = Int32(teethCountText) ?? 0
        m.toothChangeNote = toothChangeNote.isEmpty ? nil : toothChangeNote
        m.postureNote = postureNote.isEmpty ? nil : postureNote
        m.otherNote = otherNote.isEmpty ? nil : otherNote
        m.ageInMonths = Int32(months)
        m.bmiPercentileNote = eval.bmiNote

        do {
            try PersistenceController.shared.save(context: viewContext)
            appState.triggerRefresh()
            if let firstAlert = eval.alerts.first {
                appState.showToast("已保存；提示：\(firstAlert)")
            } else {
                appState.showToast("身体发育记录已保存")
            }
            dismiss()
        } catch let error as AppError {
            appState.activeError = error
        } catch {
            appState.activeError = .persistenceFailure(error.localizedDescription)
        }
    }
}
