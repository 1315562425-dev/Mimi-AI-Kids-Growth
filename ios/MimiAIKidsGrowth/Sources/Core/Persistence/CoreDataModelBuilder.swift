import CoreData
import Foundation

/// 编程式构建完整 32 实体 Core Data 模型，支持版本迁移与单元测试隔离
enum CoreDataModelBuilder {
    static let currentSchemaVersion: Int32 = 3

    static func buildModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        // 1. ChildProfile
        let childProfile = makeEntity("ChildProfile", className: NSStringFromClass(ChildProfile.self), attributes: [
            attr("name", .stringAttributeType, defaultValue: ""),
            attr("nickname", .stringAttributeType, optional: true),
            attr("gender", .stringAttributeType, defaultValue: "未设置"),
            attr("birthday", .dateAttributeType, defaultValue: Date()),
            attr("birthHeightCm", .doubleAttributeType, defaultValue: 0.0),
            attr("birthWeightKg", .doubleAttributeType, defaultValue: 0.0),
            attr("bloodType", .stringAttributeType, optional: true),
            attr("avatarPath", .stringAttributeType, optional: true),
            attr("fatherName", .stringAttributeType, optional: true),
            attr("motherName", .stringAttributeType, optional: true),
            attr("notes", .stringAttributeType, optional: true),
            attr("homeCardOrderJSON", .stringAttributeType, optional: true),
            attr("hiddenHomeCardsJSON", .stringAttributeType, optional: true)
        ])

        // 2. GrowthMeasurement
        let growthMeasurement = makeEntity("GrowthMeasurement", className: NSStringFromClass(GrowthMeasurement.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("heightCm", .doubleAttributeType, defaultValue: 0.0),
            attr("weightKg", .doubleAttributeType, defaultValue: 0.0),
            attr("bmi", .doubleAttributeType, defaultValue: 0.0),
            attr("headCircumferenceCm", .doubleAttributeType, defaultValue: 0.0),
            attr("visionLeft", .stringAttributeType, optional: true),
            attr("visionRight", .stringAttributeType, optional: true),
            attr("teethCount", .integer32AttributeType, defaultValue: 0),
            attr("toothChangeNote", .stringAttributeType, optional: true),
            attr("postureNote", .stringAttributeType, optional: true),
            attr("otherNote", .stringAttributeType, optional: true),
            attr("ageInMonths", .integer32AttributeType, defaultValue: 0),
            attr("bmiPercentileNote", .stringAttributeType, optional: true)
        ])

        // 3. HealthRecord
        let healthRecord = makeEntity("HealthRecord", className: NSStringFromClass(HealthRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("recordType", .stringAttributeType, defaultValue: "体检"),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("symptoms", .stringAttributeType, optional: true),
            attr("allergyInfo", .stringAttributeType, optional: true),
            attr("medicalHistory", .stringAttributeType, optional: true),
            attr("hospital", .stringAttributeType, optional: true),
            attr("department", .stringAttributeType, optional: true),
            attr("doctorAdvice", .stringAttributeType, optional: true),
            attr("reportSummary", .stringAttributeType, optional: true),
            attr("followUpDate", .dateAttributeType, optional: true),
            attr("notes", .stringAttributeType, optional: true)
        ])

        // 4. MedicationRecord
        let medicationRecord = makeEntity("MedicationRecord", className: NSStringFromClass(MedicationRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("healthRecordId", .UUIDAttributeType, optional: true),
            attr("medicationName", .stringAttributeType, defaultValue: ""),
            attr("dosage", .stringAttributeType, defaultValue: ""),
            attr("frequency", .stringAttributeType, defaultValue: ""),
            attr("startDate", .dateAttributeType, defaultValue: Date()),
            attr("endDate", .dateAttributeType, optional: true),
            attr("prescribedBy", .stringAttributeType, optional: true),
            attr("notes", .stringAttributeType, optional: true)
        ])

        // 5. VaccinationRecord
        let vaccinationRecord = makeEntity("VaccinationRecord", className: NSStringFromClass(VaccinationRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("vaccineName", .stringAttributeType, defaultValue: ""),
            attr("doseNumber", .integer32AttributeType, defaultValue: 1),
            attr("recommendedAgeMonths", .integer32AttributeType, defaultValue: 0),
            attr("isCompleted", .booleanAttributeType, defaultValue: false),
            attr("administeredDate", .dateAttributeType, optional: true),
            attr("clinicName", .stringAttributeType, optional: true),
            attr("batchNumber", .stringAttributeType, optional: true),
            attr("officialSource", .stringAttributeType, defaultValue: "国家免疫规划疫苗儿童免疫程序（2021年版）"),
            attr("sourceUpdatedAt", .stringAttributeType, defaultValue: "2021-03"),
            attr("notes", .stringAttributeType, optional: true)
        ])

        // 6. LearningRecord
        let learningRecord = makeEntity("LearningRecord", className: NSStringFromClass(LearningRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("category", .stringAttributeType, defaultValue: "阅读"),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("learningContent", .stringAttributeType, defaultValue: ""),
            attr("performance", .stringAttributeType, optional: true),
            attr("parentObservation", .stringAttributeType, optional: true),
            attr("aiSummary", .stringAttributeType, optional: true),
            attr("durationMinutes", .integer32AttributeType, defaultValue: 0)
        ])

        // 7. LifeEvent
        let lifeEvent = makeEntity("LifeEvent", className: NSStringFromClass(LifeEvent.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("category", .stringAttributeType, defaultValue: "生活记录"),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("detail", .stringAttributeType, defaultValue: ""),
            attr("locationName", .stringAttributeType, optional: true),
            attr("participants", .stringAttributeType, optional: true),
            attr("isFirstTime", .booleanAttributeType, defaultValue: false)
        ])

        // 8. MilestoneRecord
        let milestoneRecord = makeEntity("MilestoneRecord", className: NSStringFromClass(MilestoneRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("category", .stringAttributeType, defaultValue: "成长里程碑"),
            attr("detail", .stringAttributeType, optional: true),
            attr("isCustom", .booleanAttributeType, defaultValue: false),
            attr("ageDescription", .stringAttributeType, optional: true)
        ])

        // 9. EmotionObservation
        let emotionObservation = makeEntity("EmotionObservation", className: NSStringFromClass(EmotionObservation.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("emotionType", .stringAttributeType, defaultValue: "开心"),
            attr("objectiveEvent", .stringAttributeType, defaultValue: ""),
            attr("triggerReason", .stringAttributeType, optional: true),
            attr("parentInteraction", .stringAttributeType, optional: true),
            attr("peerInteraction", .stringAttributeType, optional: true),
            attr("expressionNote", .stringAttributeType, optional: true),
            attr("parentSubjectiveNote", .stringAttributeType, optional: true)
        ])

        // 10. GrowthDiary
        let growthDiary = makeEntity("GrowthDiary", className: NSStringFromClass(GrowthDiary.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("content", .stringAttributeType, defaultValue: ""),
            attr("tagsJSON", .stringAttributeType, optional: true),
            attr("weather", .stringAttributeType, optional: true),
            attr("mood", .stringAttributeType, optional: true)
        ])

        // 11. ParentDiary
        let parentDiary = makeEntity("ParentDiary", className: NSStringFromClass(ParentDiary.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("authorMemberId", .UUIDAttributeType, optional: true),
            attr("authorRole", .stringAttributeType, defaultValue: "妈妈"),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("content", .stringAttributeType, defaultValue: ""),
            attr("visibility", .stringAttributeType, defaultValue: "仅自己可见"),
            attr("deliverToChildAtAge", .integer32AttributeType, defaultValue: 0),
            attr("allowAIProcessing", .booleanAttributeType, defaultValue: false)
        ])

        // 12. MediaAsset
        let mediaAsset = makeEntity("MediaAsset", className: NSStringFromClass(MediaAsset.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("mediaType", .stringAttributeType, defaultValue: "photo"),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("caption", .stringAttributeType, optional: true),
            attr("category", .stringAttributeType, defaultValue: "日常"),
            attr("tagsJSON", .stringAttributeType, optional: true),
            attr("originalRelativePath", .stringAttributeType, defaultValue: ""),
            attr("thumbnailRelativePath", .stringAttributeType, optional: true),
            attr("isEncrypted", .booleanAttributeType, defaultValue: false),
            attr("isFavorite", .booleanAttributeType, defaultValue: false),
            attr("durationSeconds", .doubleAttributeType, defaultValue: 0.0),
            attr("fileSizeBytes", .integer64AttributeType, defaultValue: 0),
            attr("ageMonthsAtCapture", .integer32AttributeType, defaultValue: 0),
            attr("growthStage", .stringAttributeType, optional: true),
            attr("isCover", .booleanAttributeType, defaultValue: false),
            attr("linkedRecordId", .UUIDAttributeType, optional: true),
            attr("linkedRecordType", .stringAttributeType, optional: true)
        ])

        // 13. VoiceRecord
        let voiceRecord = makeEntity("VoiceRecord", className: NSStringFromClass(VoiceRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("speakerRole", .stringAttributeType, defaultValue: "宝宝说话"),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("notes", .stringAttributeType, optional: true),
            attr("audioRelativePath", .stringAttributeType, defaultValue: ""),
            attr("durationSeconds", .doubleAttributeType, defaultValue: 0.0),
            attr("transcript", .stringAttributeType, optional: true),
            attr("transcriptStatus", .stringAttributeType, defaultValue: "未转写"),
            attr("tagsJSON", .stringAttributeType, optional: true),
            attr("isFavorite", .booleanAttributeType, defaultValue: false),
            attr("ageLabel", .stringAttributeType, optional: true)
        ])

        // 14. ArtworkRecord
        let artworkRecord = makeEntity("ArtworkRecord", className: NSStringFromClass(ArtworkRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("artworkType", .stringAttributeType, defaultValue: "绘画"),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("descriptionText", .stringAttributeType, optional: true),
            attr("ocrText", .stringAttributeType, optional: true),
            attr("isOCRVerified", .booleanAttributeType, defaultValue: false),
            attr("imageRelativePath", .stringAttributeType, optional: true),
            attr("childQuote", .stringAttributeType, optional: true),
            attr("parentReview", .stringAttributeType, optional: true),
            attr("ageLabel", .stringAttributeType, optional: true)
        ])

        // 15. TravelRecord
        let travelRecord = makeEntity("TravelRecord", className: NSStringFromClass(TravelRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("city", .stringAttributeType, defaultValue: ""),
            attr("spotName", .stringAttributeType, defaultValue: ""),
            attr("tripTitle", .stringAttributeType, defaultValue: ""),
            attr("diary", .stringAttributeType, optional: true),
            attr("latitude", .doubleAttributeType, defaultValue: 0.0),
            attr("longitude", .doubleAttributeType, defaultValue: 0.0),
            attr("isPrivateLocation", .booleanAttributeType, defaultValue: true)
        ])

        // 16. SkillRecord
        let skillRecord = makeEntity("SkillRecord", className: NSStringFromClass(SkillRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("category", .stringAttributeType, defaultValue: "运动"),
            attr("skillName", .stringAttributeType, defaultValue: ""),
            attr("stage", .stringAttributeType, defaultValue: "萌芽期"),
            attr("interestLevel", .integer32AttributeType, defaultValue: 3),
            attr("progressNote", .stringAttributeType, optional: true)
        ])

        // 17. HabitRecord
        let habitRecord = makeEntity("HabitRecord", className: NSStringFromClass(HabitRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("habitType", .stringAttributeType, defaultValue: "阅读"),
            attr("isCompleted", .booleanAttributeType, defaultValue: true),
            attr("streakDays", .integer32AttributeType, defaultValue: 1),
            attr("reminderTime", .stringAttributeType, optional: true),
            attr("notes", .stringAttributeType, optional: true)
        ])

        // 18. InterviewRecord
        let interviewRecord = makeEntity("InterviewRecord", className: NSStringFromClass(InterviewRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("ageYear", .integer32AttributeType, defaultValue: 1),
            attr("question", .stringAttributeType, defaultValue: ""),
            attr("rawAnswer", .stringAttributeType, defaultValue: ""),
            attr("answerMediaPath", .stringAttributeType, optional: true),
            attr("answerMediaType", .stringAttributeType, defaultValue: "text")
        ])

        // 19. FamilyMember
        let familyMember = makeEntity("FamilyMember", className: NSStringFromClass(FamilyMember.self), attributes: [
            attr("name", .stringAttributeType, defaultValue: ""),
            attr("role", .stringAttributeType, defaultValue: "妈妈"),
            attr("isAdmin", .booleanAttributeType, defaultValue: false),
            attr("canViewHealth", .booleanAttributeType, defaultValue: false),
            attr("canViewPrivateDiary", .booleanAttributeType, defaultValue: false),
            attr("canViewTimeCapsule", .booleanAttributeType, defaultValue: false),
            attr("allowedModulesJSON", .stringAttributeType, optional: true),
            attr("isRevoked", .booleanAttributeType, defaultValue: false),
            attr("syncStatus", .stringAttributeType, defaultValue: "仅本地")
        ])

        // 20. FamilyRelationship
        let familyRelationship = makeEntity("FamilyRelationship", className: NSStringFromClass(FamilyRelationship.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("personName", .stringAttributeType, defaultValue: ""),
            attr("relationToChild", .stringAttributeType, defaultValue: ""),
            attr("birthday", .dateAttributeType, optional: true),
            attr("avatarPath", .stringAttributeType, optional: true),
            attr("familyStory", .stringAttributeType, optional: true),
            attr("preciousMemories", .stringAttributeType, optional: true)
        ])

        // 21. AIReport
        let aiReport = makeEntity("AIReport", className: NSStringFromClass(AIReport.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("reportType", .stringAttributeType, defaultValue: "月度报告"),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("periodLabel", .stringAttributeType, defaultValue: ""),
            attr("contentMarkdown", .stringAttributeType, defaultValue: ""),
            attr("sourceRecordIDsJSON", .stringAttributeType, optional: true),
            attr("modelUsed", .stringAttributeType, defaultValue: "deepseek-chat"),
            attr("tokenCount", .integer32AttributeType, defaultValue: 0)
        ])

        // 22. AITask
        let aiTask = makeEntity("AITask", className: NSStringFromClass(AITask.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("taskType", .stringAttributeType, defaultValue: "自动整理"),
            attr("status", .stringAttributeType, defaultValue: "待确认"),
            attr("inputSummary", .stringAttributeType, defaultValue: ""),
            attr("draftTitle", .stringAttributeType, optional: true),
            attr("draftCategory", .stringAttributeType, optional: true),
            attr("draftKeywords", .stringAttributeType, optional: true),
            attr("draftSummary", .stringAttributeType, optional: true),
            attr("isConfirmedByParent", .booleanAttributeType, defaultValue: false)
        ])

        // 23. AIAssistantConversation
        let aiConversation = makeEntity("AIAssistantConversation", className: NSStringFromClass(AIAssistantConversation.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("question", .stringAttributeType, defaultValue: ""),
            attr("answer", .stringAttributeType, defaultValue: ""),
            attr("citationsJSON", .stringAttributeType, optional: true),
            attr("modelUsed", .stringAttributeType, defaultValue: "deepseek-chat"),
            attr("promptTokens", .integer32AttributeType, defaultValue: 0),
            attr("completionTokens", .integer32AttributeType, defaultValue: 0)
        ])

        // 24. ReminderRecord
        let reminderRecord = makeEntity("ReminderRecord", className: NSStringFromClass(ReminderRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("reminderType", .stringAttributeType, defaultValue: "疫苗提醒"),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("body", .stringAttributeType, defaultValue: ""),
            attr("dueDate", .dateAttributeType, defaultValue: Date()),
            attr("isCompleted", .booleanAttributeType, defaultValue: false),
            attr("notificationIdentifier", .stringAttributeType, optional: true)
        ])

        // 25. TimeCapsule
        let timeCapsule = makeEntity("TimeCapsule", className: NSStringFromClass(TimeCapsule.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("authorMemberId", .UUIDAttributeType, optional: true),
            attr("authorRole", .stringAttributeType, defaultValue: "妈妈"),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("letterContent", .stringAttributeType, defaultValue: ""),
            attr("targetAgeYears", .integer32AttributeType, defaultValue: 18),
            attr("unlockDate", .dateAttributeType, defaultValue: Date()),
            attr("isPrivate", .booleanAttributeType, defaultValue: false),
            attr("isUnlocked", .booleanAttributeType, defaultValue: false),
            attr("readReflection", .stringAttributeType, optional: true),
            attr("childWish", .stringAttributeType, optional: true)
        ])

        // 26. FamilyMemory
        let familyMemory = makeEntity("FamilyMemory", className: NSStringFromClass(FamilyMemory.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("year", .integer32AttributeType, defaultValue: 2026),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("summary", .stringAttributeType, defaultValue: ""),
            attr("familyMessages", .stringAttributeType, optional: true),
            attr("isEighteenthEdition", .booleanAttributeType, defaultValue: false)
        ])

        // 27. StoryBook
        let storyBook = makeEntity("StoryBook", className: NSStringFromClass(StoryBook.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("bookType", .stringAttributeType, defaultValue: "睡前故事"),
            attr("title", .stringAttributeType, defaultValue: ""),
            attr("chaptersMarkdown", .stringAttributeType, defaultValue: ""),
            attr("realFactsSummary", .stringAttributeType, optional: true),
            attr("fictionalDisclaimer", .stringAttributeType, defaultValue: "包含 AI 创作的虚构故事情节，仅供亲子阅读，不作为真实成长档案。"),
            attr("isApprovedByParent", .booleanAttributeType, defaultValue: false)
        ])

        // 28. SearchIndex
        let searchIndex = makeEntity("SearchIndex", className: NSStringFromClass(SearchIndex.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("entityName", .stringAttributeType, defaultValue: ""),
            attr("targetRecordId", .UUIDAttributeType, defaultValue: UUID()),
            attr("category", .stringAttributeType, defaultValue: ""),
            attr("searchableText", .stringAttributeType, defaultValue: ""),
            attr("keywords", .stringAttributeType, optional: true),
            attr("people", .stringAttributeType, optional: true),
            attr("place", .stringAttributeType, optional: true),
            attr("ageMonths", .integer32AttributeType, defaultValue: 0)
        ])

        // 29. DataSource
        let dataSource = makeEntity("DataSource", className: NSStringFromClass(DataSource.self), attributes: [
            attr("sourceName", .stringAttributeType, defaultValue: ""),
            attr("sourceType", .stringAttributeType, defaultValue: "官方参考"),
            attr("region", .stringAttributeType, defaultValue: "中国"),
            attr("referenceURL", .stringAttributeType, optional: true),
            attr("publishedVersion", .stringAttributeType, defaultValue: ""),
            attr("notes", .stringAttributeType, optional: true)
        ])

        // 30. BackupRecord
        let backupRecord = makeEntity("BackupRecord", className: NSStringFromClass(BackupRecord.self), attributes: [
            attr("fileName", .stringAttributeType, defaultValue: ""),
            attr("fileRelativePath", .stringAttributeType, defaultValue: ""),
            attr("isEncrypted", .booleanAttributeType, defaultValue: true),
            attr("checksumSHA256", .stringAttributeType, defaultValue: ""),
            attr("totalRecordsCount", .integer32AttributeType, defaultValue: 0),
            attr("totalBytes", .integer64AttributeType, defaultValue: 0),
            attr("status", .stringAttributeType, defaultValue: "已完成")
        ])

        // 31. AuditLog
        let auditLog = makeEntity("AuditLog", className: NSStringFromClass(AuditLog.self), attributes: [
            attr("actorRole", .stringAttributeType, defaultValue: "家长"),
            attr("action", .stringAttributeType, defaultValue: ""),
            attr("targetEntity", .stringAttributeType, defaultValue: ""),
            attr("detailRedacted", .stringAttributeType, defaultValue: "")
        ])

        // 32. AppSettings
        let appSettings = makeEntity("AppSettings", className: NSStringFromClass(AppSettings.self), attributes: [
            attr("appearanceMode", .stringAttributeType, defaultValue: "system"),
            attr("aiEnabled", .booleanAttributeType, defaultValue: true),
            attr("aiProvider", .stringAttributeType, defaultValue: "deepseek"),
            attr("aiEndpoint", .stringAttributeType, defaultValue: "https://api.deepseek.com/v1/chat/completions"),
            attr("aiModelName", .stringAttributeType, defaultValue: "deepseek-chat"),
            attr("requireConfirmBeforeAIUpload", .booleanAttributeType, defaultValue: true),
            attr("encryptMediaFiles", .booleanAttributeType, defaultValue: true),
            attr("activeChildId", .UUIDAttributeType, optional: true),
            attr("activeMemberId", .UUIDAttributeType, optional: true),
            attr("totalAITokensUsed", .integer64AttributeType, defaultValue: 0),
            attr("estimatedAICostRMB", .doubleAttributeType, defaultValue: 0.0)
        ])

        // 33. PhotoMetadata (2.0)
        let photoMetadata = makeEntity("PhotoMetadata", className: NSStringFromClass(PhotoMetadata.self), attributes: [
            attr("mediaAssetId", .UUIDAttributeType, optional: true),
            attr("capturedAt", .dateAttributeType, optional: true),
            attr("cameraModel", .stringAttributeType, optional: true),
            attr("pixelWidth", .integer32AttributeType, defaultValue: 0),
            attr("pixelHeight", .integer32AttributeType, defaultValue: 0)
        ])

        // 34. VideoMetadata (2.0)
        let videoMetadata = makeEntity("VideoMetadata", className: NSStringFromClass(VideoMetadata.self), attributes: [
            attr("mediaAssetId", .UUIDAttributeType, optional: true),
            attr("durationSeconds", .doubleAttributeType, defaultValue: 0.0),
            attr("resolution", .stringAttributeType, optional: true),
            attr("hasAudioTrack", .booleanAttributeType, defaultValue: true)
        ])

        // 35. MediaTag (2.0)
        let mediaTag = makeEntity("MediaTag", className: NSStringFromClass(MediaTag.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("tagName", .stringAttributeType, defaultValue: ""),
            attr("tagCategory", .stringAttributeType, defaultValue: "通用")
        ])

        // 36. MediaRelationship (2.0)
        let mediaRelationship = makeEntity("MediaRelationship", className: NSStringFromClass(MediaRelationship.self), attributes: [
            attr("mediaAssetId", .UUIDAttributeType, optional: true),
            attr("targetEntity", .stringAttributeType, defaultValue: ""),
            attr("targetRecordId", .UUIDAttributeType, optional: true)
        ])

        // 37. AIReviewItem (2.0 待确认中心)
        let aiReviewItem = makeEntity("AIReviewItem", className: NSStringFromClass(AIReviewItem.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("sourceEntity", .stringAttributeType, defaultValue: ""),
            attr("sourceRecordId", .UUIDAttributeType, optional: true),
            attr("rawContent", .stringAttributeType, defaultValue: ""),
            attr("suggestedTitle", .stringAttributeType, defaultValue: ""),
            attr("suggestedCategory", .stringAttributeType, defaultValue: ""),
            attr("suggestedTags", .stringAttributeType, optional: true),
            attr("relatedRecordHint", .stringAttributeType, optional: true),
            attr("confidenceScore", .doubleAttributeType, defaultValue: 0.8),
            attr("reasoning", .stringAttributeType, optional: true),
            attr("reviewStatus", .stringAttributeType, defaultValue: "待确认")
        ])

        // 38. AIUsageRecord (2.0)
        let aiUsageRecord = makeEntity("AIUsageRecord", className: NSStringFromClass(AIUsageRecord.self), attributes: [
            attr("provider", .stringAttributeType, defaultValue: "deepseek"),
            attr("modelName", .stringAttributeType, defaultValue: "deepseek-chat"),
            attr("featureName", .stringAttributeType, defaultValue: ""),
            attr("promptTokens", .integer32AttributeType, defaultValue: 0),
            attr("completionTokens", .integer32AttributeType, defaultValue: 0),
            attr("estimatedCostRMB", .doubleAttributeType, defaultValue: 0.0)
        ])

        // 39. MemoryIndex (2.0)
        let memoryIndex = makeEntity("MemoryIndex", className: NSStringFromClass(MemoryIndex.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("targetEntity", .stringAttributeType, defaultValue: ""),
            attr("targetRecordId", .UUIDAttributeType, optional: true),
            attr("ageYears", .integer32AttributeType, defaultValue: 0),
            attr("keywords", .stringAttributeType, defaultValue: ""),
            attr("summaryText", .stringAttributeType, defaultValue: "")
        ])

        // 40. RecycleBinRecord (2.0)
        let recycleBinRecord = makeEntity("RecycleBinRecord", className: NSStringFromClass(RecycleBinRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("targetEntity", .stringAttributeType, defaultValue: ""),
            attr("targetRecordId", .UUIDAttributeType, optional: true),
            attr("displayTitle", .stringAttributeType, defaultValue: "")
        ])

        // 41. ExportRecord (2.0)
        let exportRecord = makeEntity("ExportRecord", className: NSStringFromClass(ExportRecord.self), attributes: [
            attr("childId", .UUIDAttributeType, optional: true),
            attr("exportFormat", .stringAttributeType, defaultValue: "JSON"),
            attr("fileName", .stringAttributeType, defaultValue: ""),
            attr("fileRelativePath", .stringAttributeType, defaultValue: ""),
            attr("totalItems", .integer32AttributeType, defaultValue: 0)
        ])

        // 42. SyncMetadata (2.0 预留多设备同步)
        let syncMetadata = makeEntity("SyncMetadata", className: NSStringFromClass(SyncMetadata.self), attributes: [
            attr("deviceIdentifier", .stringAttributeType, defaultValue: ""),
            attr("syncState", .stringAttributeType, defaultValue: "仅本地"),
            attr("lastSyncAt", .dateAttributeType, optional: true),
            attr("pendingConflictCount", .integer32AttributeType, defaultValue: 0)
        ])

        model.entities = [
            childProfile, growthMeasurement, healthRecord, medicationRecord, vaccinationRecord,
            learningRecord, lifeEvent, milestoneRecord, emotionObservation, growthDiary,
            parentDiary, mediaAsset, voiceRecord, artworkRecord, travelRecord,
            skillRecord, habitRecord, interviewRecord, familyMember, familyRelationship,
            aiReport, aiTask, aiConversation, reminderRecord, timeCapsule,
            familyMemory, storyBook, searchIndex, dataSource, backupRecord,
            auditLog, appSettings,
            photoMetadata, videoMetadata, mediaTag, mediaRelationship, aiReviewItem,
            aiUsageRecord, memoryIndex, recycleBinRecord, exportRecord, syncMetadata
        ]

        return model
    }

    private static func makeEntity(
        _ name: String,
        className: String,
        attributes: [NSAttributeDescription]
    ) -> NSEntityDescription {
        let entity = NSEntityDescription()
        entity.name = name
        entity.managedObjectClassName = className

        // 所有模型统一具备的基础审计与迁移字段
        let baseAttributes: [NSAttributeDescription] = [
            attr("id", .UUIDAttributeType, defaultValue: UUID()),
            attr("createdAt", .dateAttributeType, defaultValue: Date()),
            attr("updatedAt", .dateAttributeType, defaultValue: Date()),
            attr("eventDate", .dateAttributeType, defaultValue: Date()),
            attr("dataSource", .stringAttributeType, defaultValue: "manual"),
            attr("attachmentIDsJSON", .stringAttributeType, optional: true),
            attr("isDeletedFlag", .booleanAttributeType, defaultValue: false),
            attr("deletedAt", .dateAttributeType, optional: true),
            attr("schemaVersion", .integer32AttributeType, defaultValue: currentSchemaVersion)
        ]

        entity.properties = baseAttributes + attributes
        return entity
    }

    private static func attr(
        _ name: String,
        _ type: NSAttributeType,
        optional: Bool = false,
        defaultValue: Any? = nil
    ) -> NSAttributeDescription {
        let description = NSAttributeDescription()
        description.name = name
        description.attributeType = type
        description.isOptional = optional
        if let defaultValue {
            description.defaultValue = defaultValue
        }
        return description
    }
}
