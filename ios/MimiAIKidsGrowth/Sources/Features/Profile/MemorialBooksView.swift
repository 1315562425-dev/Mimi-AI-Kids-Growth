import CoreData
import SwiftUI

/// 家庭年度记忆册 & 十八岁纪念册
struct MemorialBooksView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @State private var selectedYear = Calendar.current.component(.year, from: Date())
    @State private var familyMessage = ""
    @State private var exportedPDFURL: URL?

    @FetchRequest private var memories: FetchedResults<FamilyMemory>

    init(child: ChildProfile) {
        self.child = child
        _memories = FetchRequest<FamilyMemory>(
            entity: FamilyMemory.entity(),
            sortDescriptors: [NSSortDescriptor(key: "year", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            Section("生成家庭年度记忆册") {
                Stepper("记忆年份：\(selectedYear) 年", value: $selectedYear, in: 2010...2050)
                TextField("家庭成员寄语", text: $familyMessage)
                Button("整理并保存 \(selectedYear) 年度记忆册") {
                    generateAnnualMemory()
                }
                .buttonStyle(.borderedProminent)
            }

            Section("十八岁人生纪念册") {
                Text("自动整合从出生至今的成长时间线、学习成果、家庭故事与非私密时间胶囊，支持 PDF 导出。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("一键生成十八岁纪念册 PDF") {
                    generateEighteenthEditionPDF()
                }
                .buttonStyle(.bordered)
            }

            if let exportedPDFURL {
                Section("导出文件就绪") {
                    ShareLink(item: exportedPDFURL) {
                        Label("分享 / 保存纪念册 PDF", systemImage: "square.and.arrow.up")
                    }
                }
            }

            Section("已保存的记忆册 (\(memories.count))") {
                ForEach(memories) { mem in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(mem.title).font(.headline)
                        Text(mem.summary).font(.subheadline).lineLimit(5)
                        Button("导出此册 PDF") {
                            exportedPDFURL = try? PDFExportService.exportMarkdownPDF(
                                title: mem.title,
                                subtitle: "宝宝：\(child.name) · 家庭数字记忆博物馆",
                                bodyText: mem.summary + "\n\n家庭寄语：\n" + (mem.familyMessages ?? "无"),
                                fileNamePrefix: mem.isEighteenthEdition ? "18thMemorial" : "AnnualMemory_\(mem.year)"
                            )
                        }
                        .font(.caption)
                        .buttonStyle(.bordered)
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { offsets in
                    for idx in offsets {
                        memories[idx].isDeletedFlag = true
                        memories[idx].deletedAt = Date()
                    }
                    try? PersistenceController.shared.save(context: viewContext)
                }
            }
        }
        .navigationTitle("家庭记忆册与十八岁纪念")
    }

    private func generateAnnualMemory() {
        let allItems = SearchService.search(query: "", childId: child.id, context: viewContext)
        let yearItems = allItems.filter { Calendar.current.component(.year, from: $0.eventDate) == selectedYear }

        let lines = yearItems.map { "• [\($0.eventDate.formatted(date: .abbreviated, time: .omitted))] [\($0.category)] \($0.title) \($0.snippet)" }
        let summary = lines.isEmpty
            ? "\(selectedYear) 年共收录 0 条文字记录，欢迎继续补充照片、声音与生活记忆。"
            : "\(selectedYear) 年共收录 \(yearItems.count) 条珍贵成长记忆：\n" + lines.joined(separator: "\n")

        let now = Date()
        let mem = FamilyMemory(context: viewContext)
        mem.id = UUID()
        mem.childId = child.id
        mem.createdAt = now
        mem.updatedAt = now
        mem.eventDate = now
        mem.dataSource = "auto_compile"
        mem.isDeletedFlag = false
        mem.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        mem.year = Int32(selectedYear)
        mem.title = "\(child.name)的 \(selectedYear) 家庭年度记忆册"
        mem.summary = summary
        mem.familyMessages = familyMessage.isEmpty ? nil : familyMessage
        mem.isEighteenthEdition = false
        try? PersistenceController.shared.save(context: viewContext)
        appState.showToast("年度记忆册已生成")
    }

    private func generateEighteenthEditionPDF() {
        let allItems = SearchService.search(query: "", childId: child.id, context: viewContext)
        var sections: [String] = [
            "宝贝姓名：\(child.name)",
            "出生日期：\(child.birthday.formatted(date: .long, time: .omitted))",
            "已记录成长天数：\(child.growthDaysSinceBirth) 天",
            "\n--- 成长时间线（共 \(allItems.count) 条）---"
        ]
        for item in allItems.reversed() {
            sections.append("[\(item.eventDate.formatted(date: .numeric, time: .omitted))] [\(item.category)] \(item.title)：\(item.snippet)")
        }
        do {
            exportedPDFURL = try PDFExportService.exportMarkdownPDF(
                title: "《\(child.name)的十八岁人生纪念册》",
                subtitle: "咪咪 AI 宝贝成长档案 · 家庭数字记忆博物馆",
                bodyText: sections.joined(separator: "\n"),
                fileNamePrefix: "EighteenthMemorial"
            )
            appState.showToast("十八岁纪念册 PDF 已生成")
        } catch let err as AppError {
            appState.activeError = err
        } catch {
            appState.activeError = .storageFailure(error.localizedDescription)
        }
    }
}
