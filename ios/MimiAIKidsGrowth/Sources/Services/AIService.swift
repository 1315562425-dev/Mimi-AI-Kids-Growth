import CoreData
import Foundation

enum AIProviderType: String, CaseIterable, Identifiable {
    case deepseek = "deepseek"
    case openaiCompatible = "openai_compatible"
    case local = "local"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .deepseek: return "DeepSeek API (首选)"
        case .openaiCompatible: return "OpenAI 兼容接口"
        case .local: return "本地模型接口 (预留)"
        }
    }

    var defaultEndpoint: String {
        switch self {
        case .deepseek: return "https://api.deepseek.com/v1/chat/completions"
        case .openaiCompatible: return "https://api.openai.com/v1/chat/completions"
        case .local: return "http://127.0.0.1:11434/v1/chat/completions"
        }
    }

    var defaultModel: String {
        switch self {
        case .deepseek: return "deepseek-chat"
        case .openaiCompatible: return "gpt-4o-mini"
        case .local: return "qwen2.5:7b"
        }
    }
}

struct AIResponsePayload {
    let content: String
    let promptTokens: Int
    let completionTokens: Int
    let model: String
}

/// DeepSeek 优先 + OpenAI 兼容 AI 服务，支持 Keychain 密钥、重连重试、用量统计与真实档案检索
@MainActor
final class AIService: ObservableObject {
    static let shared = AIService()
    private let apiKeyPrefix = "mimi.ai.apikey."

    private init() {}

    func saveAPIKey(_ key: String, provider: String) throws {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            KeychainService.shared.delete(forKey: apiKeyPrefix + provider)
            return
        }
        try KeychainService.shared.saveString(trimmed, forKey: apiKeyPrefix + provider)
    }

    func loadAPIKey(provider: String) -> String {
        KeychainService.shared.loadString(forKey: apiKeyPrefix + provider) ?? ""
    }

    func testConnection(context: NSManagedObjectContext) async throws -> String {
        let result = try await sendChatCompletion(
            systemPrompt: "你是连接测试助手，请简短回复：连接成功。",
            userPrompt: "请回复连接状态。",
            context: context,
            maxTokens: 32
        )
        return result.content
    }

    func sendChatCompletion(
        systemPrompt: String,
        userPrompt: String,
        context: NSManagedObjectContext,
        maxTokens: Int = 1200
    ) async throws -> AIResponsePayload {
        let settings = PersistenceController.shared.ensureAppSettings()
        guard settings.aiEnabled else {
            throw AppError.aiServiceFailure("AI 功能已在设置中关闭")
        }

        let apiKey = loadAPIKey(provider: settings.aiProvider)
        if settings.aiProvider != AIProviderType.local.rawValue && apiKey.isEmpty {
            throw AppError.aiServiceFailure("请先在 AI 设置中配置 API Key（保存在系统 Keychain 中）")
        }

        guard let url = URL(string: settings.aiEndpoint) else {
            throw AppError.aiServiceFailure("无效的 API Endpoint")
        }

        let requestBody: [String: Any] = [
            "model": settings.aiModelName,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt]
            ],
            "max_tokens": maxTokens,
            "temperature": 0.4
        ]
        let bodyData = try JSONSerialization.data(withJSONObject: requestBody)

        var lastError: Error?
        for attempt in 0..<3 {
            do {
                var request = URLRequest(url: url)
                request.httpMethod = "POST"
                request.timeoutInterval = 45
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                if !apiKey.isEmpty {
                    request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                }
                request.httpBody = bodyData

                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw AppError.aiServiceFailure("无效的网络响应")
                }
                guard (200...299).contains(http.statusCode) else {
                    let msg = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
                    throw AppError.aiServiceFailure("接口返回错误 (\(http.statusCode))：\(msg.prefix(180))")
                }

                let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
                let choices = json?["choices"] as? [[String: Any]]
                let message = choices?.first?["message"] as? [String: Any]
                let content = (message?["content"] as? String) ?? ""

                let usage = json?["usage"] as? [String: Any]
                let promptTokens = (usage?["prompt_tokens"] as? Int) ?? 0
                let completionTokens = (usage?["completion_tokens"] as? Int) ?? 0

                // 统计真实用量与估算费用（DeepSeek 约 ¥0.002 / 1k tokens）
                let total = promptTokens + completionTokens
                settings.totalAITokensUsed += Int64(total)
                settings.estimatedAICostRMB += Double(total) / 1000.0 * 0.002
                settings.updatedAt = Date()
                try? PersistenceController.shared.save(context: context)

                PersistenceController.shared.logAudit(
                    actorRole: "家长",
                    action: "AI_CALL",
                    targetEntity: settings.aiModelName,
                    detailRedacted: "tokens=\(total)"
                )

                return AIResponsePayload(
                    content: content,
                    promptTokens: promptTokens,
                    completionTokens: completionTokens,
                    model: settings.aiModelName
                )
            } catch {
                lastError = error
                if attempt < 2 {
                    try? await Task.sleep(nanoseconds: UInt64(pow(2.0, Double(attempt))) * 800_000_000)
                }
            }
        }

        throw AppError.aiServiceFailure(lastError?.localizedDescription ?? "AI 请求失败")
    }

    /// 从真实 Core Data 档案构建可追溯上下文（绝不读取未授权私人日记）
    func buildGroundedArchiveContext(child: ChildProfile, query: String, context: NSManagedObjectContext) -> (contextText: String, citations: [String]) {
        let allRecords = SearchService.search(query: "", childId: child.id, context: context)
        let qLower = query.lowercased()

        // 优先匹配相关关键词，同时补充最近记录
        let matched = allRecords.filter {
            $0.title.lowercased().contains(qLower) ||
            $0.snippet.lowercased().contains(qLower) ||
            $0.category.lowercased().contains(qLower) ||
            ($0.place?.lowercased().contains(qLower) ?? false)
        }
        let selected = Array((matched.isEmpty ? allRecords : matched).prefix(30))

        var lines: [String] = [
            "宝宝基础信息：姓名=\(child.name)，性别=\(child.gender)，年龄=\(child.formattedAge)，出生日期=\(child.birthday.formatted(date: .numeric, time: .omitted))。"
        ]
        var citations: [String] = []

        for item in selected {
            let dateStr = item.eventDate.formatted(date: .numeric, time: .omitted)
            let line = "[\(dateStr) | \(item.category)] \(item.title)：\(item.snippet)"
            lines.append(line)
            citations.append("\(dateStr) · \(item.category) · \(item.title)")
        }

        if selected.isEmpty {
            lines.append("当前档案中暂无任何匹配的成长记录。")
        }

        return (lines.joined(separator: "\n"), citations)
    }
}
