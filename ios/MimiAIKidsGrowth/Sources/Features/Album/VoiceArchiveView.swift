import CoreData
import SwiftUI

struct VoiceArchiveView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    @StateObject private var audioService = AudioRecorderService()

    let child: ChildProfile
    @State private var speakerRole = "宝宝说话"
    @State private var title = ""
    @State private var notes = ""
    @State private var selectedAgeFilter = "全部年龄"
    @State private var showRecordSheet = false

    @FetchRequest private var voices: FetchedResults<VoiceRecord>

    private let roles = ["宝宝说话", "宝宝唱歌", "宝宝讲故事", "爸爸讲故事", "妈妈讲故事", "父母寄语", "家庭聊天", "日常声音"]

    init(child: ChildProfile) {
        self.child = child
        _voices = FetchRequest<VoiceRecord>(
            entity: VoiceRecord.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        let ageLabels = ["全部年龄"] + Array(Set(voices.compactMap(\.ageLabel))).sorted()
        let filtered = voices.filter {
            selectedAgeFilter == "全部年龄" || $0.ageLabel == selectedAgeFilter
        }

        List {
            Section {
                Text("原始录音永久保留在本地；语音转文字失败绝不影响原始录音。绝不未经授权克隆任何家庭成员声音。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if ageLabels.count > 1 {
                Section("按年龄对比与筛选") {
                    Picker("年龄阶段", selection: $selectedAgeFilter) {
                        ForEach(ageLabels, id: \.self) { Text($0) }
                    }
                }
            }

            Section("声音成长时间轴（\(filtered.count) 段）") {
                if filtered.isEmpty {
                    Text("暂无声音记录，点击右上角麦克风开始录制")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(filtered) { voice in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(voice.speakerRole)
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(MimiTheme.softPurple.opacity(0.15))
                                    .foregroundStyle(MimiTheme.softPurple)
                                    .clipShape(Capsule())
                                Text(voice.title)
                                    .font(.headline)
                                Spacer()
                                Button {
                                    voice.isFavorite.toggle()
                                    try? PersistenceController.shared.save(context: viewContext)
                                } label: {
                                    Image(systemName: voice.isFavorite ? "heart.fill" : "heart")
                                        .foregroundStyle(voice.isFavorite ? .red : .secondary)
                                }
                                .buttonStyle(.plain)
                            }

                            HStack(spacing: 12) {
                                Button {
                                    if audioService.activePlayingPath == voice.audioRelativePath {
                                        audioService.togglePlayPause()
                                    } else {
                                        do {
                                            try audioService.play(relativePath: voice.audioRelativePath)
                                        } catch let err as AppError {
                                            appState.activeError = err
                                        } catch {
                                            appState.activeError = .storageFailure(error.localizedDescription)
                                        }
                                    }
                                } label: {
                                    Image(systemName: (audioService.activePlayingPath == voice.audioRelativePath && audioService.isPlaying) ? "pause.circle.fill" : "play.circle.fill")
                                        .font(.title2)
                                        .foregroundStyle(MimiTheme.primary)
                                }
                                .buttonStyle(.plain)

                                if audioService.activePlayingPath == voice.audioRelativePath {
                                    Slider(
                                        value: Binding(
                                            get: { audioService.playbackProgress },
                                            set: { audioService.seek(to: $0) }
                                        ),
                                        in: 0...1
                                    )
                                } else {
                                    Text("时长 \(Int(voice.durationSeconds)) 秒 · \(voice.ageLabel ?? "")")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            if let transcript = voice.transcript, !transcript.isEmpty {
                                Text("转写文字：\(transcript)")
                                    .font(.subheadline)
                                    .padding(8)
                                    .background(MimiTheme.subtleFill)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }

                            HStack {
                                Text(voice.eventDate.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Button("本地语音转文字") {
                                    Task {
                                        if let text = await audioService.transcribeAudio(relativePath: voice.audioRelativePath) {
                                            voice.transcript = text
                                            voice.transcriptStatus = "已转写"
                                            try? PersistenceController.shared.save(context: viewContext)
                                        } else {
                                            voice.transcriptStatus = "转写失败（原始录音已保留）"
                                            try? PersistenceController.shared.save(context: viewContext)
                                            appState.showToast("本地转写未成功，原始录音已安全保留")
                                        }
                                    }
                                }
                                .font(.caption)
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
        .navigationTitle("声音成长档案")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showRecordSheet = true } label: {
                    Image(systemName: "mic.badge.plus")
                }
            }
        }
        .sheet(isPresented: $showRecordSheet) {
            RecordVoiceSheet(child: child, audioService: audioService, roles: roles)
        }
    }
}

private struct RecordVoiceSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @ObservedObject var audioService: AudioRecorderService
    let roles: [String]

    @State private var role = "宝宝说话"
    @State private var title = ""
    @State private var notes = ""
    @State private var recordedURL: URL?
    @State private var recordedDuration: TimeInterval = 0

    var body: some View {
        NavigationStack {
            Form {
                Picker("声音角色", selection: $role) {
                    ForEach(roles, id: \.self) { Text($0) }
                }
                TextField("标题（如 第一次背古诗）", text: $title)
                TextField("说明备注", text: $notes)

                Section("录音控制") {
                    HStack {
                        Button(audioService.isRecording ? "停止录音" : "开始录音") {
                            if audioService.isRecording {
                                if let result = audioService.stopRecording() {
                                    recordedURL = result.url
                                    recordedDuration = result.duration
                                }
                            } else {
                                do {
                                    recordedURL = try audioService.startRecording()
                                } catch {
                                    appState.activeError = .permissionDenied("请允许访问麦克风：\(error.localizedDescription)")
                                }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(audioService.isRecording ? .red : MimiTheme.primary)

                        Spacer()
                        Text(String(format: "%.1f 秒", audioService.isRecording ? audioService.recordingDuration : recordedDuration))
                            .monospacedDigit()
                    }
                }
            }
            .navigationTitle("录制声音档案")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        if audioService.isRecording { _ = audioService.stopRecording() }
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        guard let url = recordedURL else {
                            appState.activeError = .validationFailure("请先完成录音")
                            return
                        }
                        let now = Date()
                        let rec = VoiceRecord(context: viewContext)
                        rec.id = UUID()
                        rec.childId = child.id
                        rec.createdAt = now
                        rec.updatedAt = now
                        rec.eventDate = now
                        rec.dataSource = "manual"
                        rec.isDeletedFlag = false
                        rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        rec.speakerRole = role
                        rec.title = title.isEmpty ? "\(role) \(now.formatted(date: .abbreviated, time: .omitted))" : title
                        rec.notes = notes.isEmpty ? nil : notes
                        rec.audioRelativePath = "\(FileStorageManager.Subfolder.voices.rawValue)/\(url.lastPathComponent)"
                        rec.durationSeconds = recordedDuration
                        rec.transcriptStatus = "未转写"
                        rec.ageLabel = child.formattedAge
                        try? PersistenceController.shared.save(context: viewContext)
                        appState.triggerRefresh()
                        dismiss()
                    }
                }
            }
        }
    }
}
