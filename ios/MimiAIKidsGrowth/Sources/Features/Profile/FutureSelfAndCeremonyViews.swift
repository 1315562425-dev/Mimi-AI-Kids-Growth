import CoreData
import SwiftUI

// MARK: - 十一、给未来的自己（每年独立成长档案）
struct FutureSelfView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @State private var showAdd = false
    @FetchRequest private var entries: FetchedResults<InterviewRecord>

    init(child: ChildProfile) {
        self.child = child
        _entries = FetchRequest<InterviewRecord>(
            entity: InterviewRecord.entity(),
            sortDescriptors: [NSSortDescriptor(key: "ageYear", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND dataSource == 'future_self' AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            Section {
                Text("每年为未来的自己留下一段话与年度愿望，十八岁时可以完整回看自己每一年心境的变化。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("年度「给未来的自己」档案 (\(entries.count))") {
                if entries.isEmpty {
                    Text("暂无记录，点击右上角 + 写下或录下今年给未来自己的话")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(entries) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("\(item.ageYear) 岁的自己")
                                    .font(.headline)
                                    .foregroundStyle(MimiTheme.primary)
                                Spacer()
                                Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Text(item.rawAnswer)
                                .font(.subheadline)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("给未来的自己")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddFutureSelfSheet(child: child)
        }
    }
}

private struct AddFutureSelfSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var ageYear = 1
    @State private var favoriteThing = ""
    @State private var happiestMoment = ""
    @State private var unforgettableEvent = ""
    @State private var wish = ""
    @State private var messageToFuture = ""

    var body: some View {
        NavigationStack {
            Form {
                Stepper("当前年龄：\(ageYear) 岁", value: $ageYear, in: 1...25)
                TextField("今年最喜欢的事情", text: $favoriteThing)
                TextField("今年最开心的事情", text: $happiestMoment)
                TextField("今年最难忘的事情", text: $unforgettableEvent)
                TextField("长大后的愿望", text: $wish)
                Section("想对未来自己说的话") {
                    TextEditor(text: $messageToFuture).frame(minHeight: 110)
                }
            }
            .navigationTitle("写给未来的自己")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let summary = """
                        最喜欢的事：\(favoriteThing)
                        最开心的事：\(happiestMoment)
                        最难忘的事：\(unforgettableEvent)
                        长大后的愿望：\(wish)
                        对未来的自己说：\(messageToFuture)
                        """
                        let now = Date()
                        let rec = InterviewRecord(context: viewContext)
                        rec.id = UUID()
                        rec.childId = child.id
                        rec.createdAt = now
                        rec.updatedAt = now
                        rec.eventDate = now
                        rec.dataSource = "future_self"
                        rec.isDeletedFlag = false
                        rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        rec.ageYear = Int32(ageYear)
                        rec.question = "\(ageYear)岁给未来的自己"
                        rec.rawAnswer = summary
                        rec.answerMediaType = "text"
                        try? PersistenceController.shared.save(context: viewContext)
                        appState.showToast("已保存至「给未来的自己」")
                        dismiss()
                    }
                }
            }
            .onAppear {
                ageYear = max(1, child.ageInMonthsNow / 12)
            }
        }
    }
}

// MARK: - 十二、生日成长仪式
struct BirthdayCeremonyView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @State private var targetYear = Calendar.current.component(.year, from: Date())
    @State private var parentMessage = ""
    @State private var newYearWish = ""
    @State private var exportedPDFURL: URL?

    var body: some View {
        let allItems = SearchService.search(query: "", childId: child.id, context: viewContext)
        let yearItems = allItems.filter { Calendar.current.component(.year, from: $0.eventDate) == targetYear }

        let artReq = NSFetchRequest<NSFetchRequestResult>(entityName: "ArtworkRecord")
        let _ = artReq.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        let artworkCount = (try? viewContext.count(for: artReq)) ?? 0

        let voiceReq = NSFetchRequest<NSFetchRequestResult>(entityName: "VoiceRecord")
        let _ = voiceReq.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        let voiceCount = (try? viewContext.count(for: voiceReq)) ?? 0

        List {
            Section("仪式年份") {
                Stepper("生日仪式年份：\(targetYear) 年", value: $targetYear, in: 2010...2050)
            }

            Section("年度自动盘点") {
                LabeledContent("当年成长记录", value: "\(yearItems.count) 条")
                LabeledContent("累计作品集", value: "\(artworkCount) 件")
                LabeledContent("累计声音档案", value: "\(voiceCount) 段")
                LabeledContent("成长天数", value: "第 \(child.growthDaysSinceBirth) 天")
            }

            Section("生日仪式寄语与愿望") {
                TextField("父母生日寄语", text: $parentMessage)
                TextField("新一年的成长愿望", text: $newYearWish)
                Button("生成生日纪念册 PDF") {
                    exportCeremonyPDF(yearItems: yearItems, artworkCount: artworkCount, voiceCount: voiceCount)
                }
                .buttonStyle(.borderedProminent)
            }

            if let exportedPDFURL {
                Section("导出就绪") {
                    ShareLink(item: exportedPDFURL) {
                        Label("分享 / 保存生日纪念册 PDF", systemImage: "gift.fill")
                    }
                }
            }
        }
        .navigationTitle("生日成长仪式")
    }

    private func exportCeremonyPDF(yearItems: [GlobalSearchResult], artworkCount: Int, voiceCount: Int) {
        var lines: [String] = [
            "宝贝姓名：\(child.name)",
            "仪式年份：\(targetYear) 年",
            "当年成长事件：\(yearItems.count) 条 · 作品：\(artworkCount) 件 · 声音：\(voiceCount) 段",
            "父母寄语：\(parentMessage.isEmpty ? "愿你健康快乐成长！" : parentMessage)",
            "新年愿望：\(newYearWish.isEmpty ? "每天都有新发现！" : newYearWish)",
            "\n--- 当年成长精选 ---"
        ]
        for item in yearItems.prefix(40) {
            lines.append("[\(item.eventDate.formatted(date: .abbreviated, time: .omitted))] [\(item.category)] \(item.title)：\(item.snippet)")
        }

        do {
            exportedPDFURL = try PDFExportService.exportMarkdownPDF(
                title: "\(child.name) \(targetYear) 岁生日成长纪念册",
                subtitle: "咪咪 AI 宝贝成长档案 · 生日成长仪式",
                bodyText: lines.joined(separator: "\n"),
                fileNamePrefix: "BirthdayCeremony_\(targetYear)"
            )
            appState.showToast("生日纪念册 PDF 已生成")
        } catch let err as AppError {
            appState.activeError = err
        } catch {
            appState.activeError = .storageFailure(error.localizedDescription)
        }
    }
}
