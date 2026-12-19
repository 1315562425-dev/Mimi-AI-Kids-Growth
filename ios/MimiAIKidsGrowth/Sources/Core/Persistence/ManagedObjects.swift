import CoreData
import Foundation

// MARK: - 1. ChildProfile
@objc(ChildProfile)
public final class ChildProfile: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var name: String
    @NSManaged public var nickname: String?
    @NSManaged public var gender: String
    @NSManaged public var birthday: Date
    @NSManaged public var birthHeightCm: Double
    @NSManaged public var birthWeightKg: Double
    @NSManaged public var bloodType: String?
    @NSManaged public var avatarPath: String?
    @NSManaged public var fatherName: String?
    @NSManaged public var motherName: String?
    @NSManaged public var notes: String?
    @NSManaged public var homeCardOrderJSON: String?
    @NSManaged public var hiddenHomeCardsJSON: String?
}

// MARK: - 2. GrowthMeasurement
@objc(GrowthMeasurement)
public final class GrowthMeasurement: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var heightCm: Double
    @NSManaged public var weightKg: Double
    @NSManaged public var bmi: Double
    @NSManaged public var headCircumferenceCm: Double
    @NSManaged public var visionLeft: String?
    @NSManaged public var visionRight: String?
    @NSManaged public var teethCount: Int32
    @NSManaged public var toothChangeNote: String?
    @NSManaged public var postureNote: String?
    @NSManaged public var otherNote: String?
    @NSManaged public var ageInMonths: Int32
    @NSManaged public var bmiPercentileNote: String?
}

// MARK: - 3. HealthRecord
@objc(HealthRecord)
public final class HealthRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var recordType: String
    @NSManaged public var title: String
    @NSManaged public var symptoms: String?
    @NSManaged public var allergyInfo: String?
    @NSManaged public var medicalHistory: String?
    @NSManaged public var hospital: String?
    @NSManaged public var department: String?
    @NSManaged public var doctorAdvice: String?
    @NSManaged public var reportSummary: String?
    @NSManaged public var followUpDate: Date?
    @NSManaged public var notes: String?
}

// MARK: - 4. MedicationRecord
@objc(MedicationRecord)
public final class MedicationRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var healthRecordId: UUID?
    @NSManaged public var medicationName: String
    @NSManaged public var dosage: String
    @NSManaged public var frequency: String
    @NSManaged public var startDate: Date
    @NSManaged public var endDate: Date?
    @NSManaged public var prescribedBy: String?
    @NSManaged public var notes: String?
}

// MARK: - 5. VaccinationRecord
@objc(VaccinationRecord)
public final class VaccinationRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var vaccineName: String
    @NSManaged public var doseNumber: Int32
    @NSManaged public var recommendedAgeMonths: Int32
    @NSManaged public var isCompleted: Bool
    @NSManaged public var administeredDate: Date?
    @NSManaged public var clinicName: String?
    @NSManaged public var batchNumber: String?
    @NSManaged public var officialSource: String
    @NSManaged public var sourceUpdatedAt: String
    @NSManaged public var notes: String?
}

// MARK: - 6. LearningRecord
@objc(LearningRecord)
public final class LearningRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var category: String
    @NSManaged public var title: String
    @NSManaged public var learningContent: String
    @NSManaged public var performance: String?
    @NSManaged public var parentObservation: String?
    @NSManaged public var aiSummary: String?
    @NSManaged public var durationMinutes: Int32
}

// MARK: - 7. LifeEvent
@objc(LifeEvent)
public final class LifeEvent: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var category: String
    @NSManaged public var title: String
    @NSManaged public var detail: String
    @NSManaged public var locationName: String?
    @NSManaged public var participants: String?
    @NSManaged public var isFirstTime: Bool
}

// MARK: - 8. MilestoneRecord
@objc(MilestoneRecord)
public final class MilestoneRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var title: String
    @NSManaged public var category: String
    @NSManaged public var detail: String?
    @NSManaged public var isCustom: Bool
    @NSManaged public var ageDescription: String?
}

// MARK: - 9. EmotionObservation
@objc(EmotionObservation)
public final class EmotionObservation: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var emotionType: String
    @NSManaged public var objectiveEvent: String
    @NSManaged public var triggerReason: String?
    @NSManaged public var parentInteraction: String?
    @NSManaged public var peerInteraction: String?
    @NSManaged public var expressionNote: String?
    @NSManaged public var parentSubjectiveNote: String?
}

// MARK: - 10. GrowthDiary
@objc(GrowthDiary)
public final class GrowthDiary: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var title: String
    @NSManaged public var content: String
    @NSManaged public var tagsJSON: String?
    @NSManaged public var weather: String?
    @NSManaged public var mood: String?
}

// MARK: - 11. ParentDiary
@objc(ParentDiary)
public final class ParentDiary: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var authorMemberId: UUID?
    @NSManaged public var authorRole: String
    @NSManaged public var title: String
    @NSManaged public var content: String
    @NSManaged public var visibility: String
    @NSManaged public var deliverToChildAtAge: Int32
    @NSManaged public var allowAIProcessing: Bool
}

// MARK: - 12. MediaAsset
@objc(MediaAsset)
public final class MediaAsset: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var mediaType: String
    @NSManaged public var title: String
    @NSManaged public var caption: String?
    @NSManaged public var category: String
    @NSManaged public var tagsJSON: String?
    @NSManaged public var originalRelativePath: String
    @NSManaged public var thumbnailRelativePath: String?
    @NSManaged public var isEncrypted: Bool
    @NSManaged public var isFavorite: Bool
    @NSManaged public var durationSeconds: Double
    @NSManaged public var fileSizeBytes: Int64
    @NSManaged public var ageMonthsAtCapture: Int32
    @NSManaged public var growthStage: String?
    @NSManaged public var isCover: Bool
    @NSManaged public var linkedRecordId: UUID?
    @NSManaged public var linkedRecordType: String?
}

// MARK: - 13. VoiceRecord
@objc(VoiceRecord)
public final class VoiceRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var speakerRole: String
    @NSManaged public var title: String
    @NSManaged public var notes: String?
    @NSManaged public var audioRelativePath: String
    @NSManaged public var durationSeconds: Double
    @NSManaged public var transcript: String?
    @NSManaged public var transcriptStatus: String
    @NSManaged public var tagsJSON: String?
    @NSManaged public var isFavorite: Bool
    @NSManaged public var ageLabel: String?
}

// MARK: - 14. ArtworkRecord
@objc(ArtworkRecord)
public final class ArtworkRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var artworkType: String
    @NSManaged public var title: String
    @NSManaged public var descriptionText: String?
    @NSManaged public var ocrText: String?
    @NSManaged public var isOCRVerified: Bool
    @NSManaged public var imageRelativePath: String?
    @NSManaged public var childQuote: String?
    @NSManaged public var parentReview: String?
    @NSManaged public var ageLabel: String?
}

// MARK: - 15. TravelRecord
@objc(TravelRecord)
public final class TravelRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var city: String
    @NSManaged public var spotName: String
    @NSManaged public var tripTitle: String
    @NSManaged public var diary: String?
    @NSManaged public var latitude: Double
    @NSManaged public var longitude: Double
    @NSManaged public var isPrivateLocation: Bool
}

// MARK: - 16. SkillRecord
@objc(SkillRecord)
public final class SkillRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var category: String
    @NSManaged public var skillName: String
    @NSManaged public var stage: String
    @NSManaged public var interestLevel: Int32
    @NSManaged public var progressNote: String?
}

// MARK: - 17. HabitRecord
@objc(HabitRecord)
public final class HabitRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var habitType: String
    @NSManaged public var isCompleted: Bool
    @NSManaged public var streakDays: Int32
    @NSManaged public var reminderTime: String?
    @NSManaged public var notes: String?
}

// MARK: - 18. InterviewRecord
@objc(InterviewRecord)
public final class InterviewRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var ageYear: Int32
    @NSManaged public var question: String
    @NSManaged public var rawAnswer: String
    @NSManaged public var answerMediaPath: String?
    @NSManaged public var answerMediaType: String
}

// MARK: - 19. FamilyMember
@objc(FamilyMember)
public final class FamilyMember: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var name: String
    @NSManaged public var role: String
    @NSManaged public var isAdmin: Bool
    @NSManaged public var canViewHealth: Bool
    @NSManaged public var canViewPrivateDiary: Bool
    @NSManaged public var canViewTimeCapsule: Bool
    @NSManaged public var allowedModulesJSON: String?
    @NSManaged public var isRevoked: Bool
    @NSManaged public var syncStatus: String
}

// MARK: - 20. FamilyRelationship
@objc(FamilyRelationship)
public final class FamilyRelationship: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var personName: String
    @NSManaged public var relationToChild: String
    @NSManaged public var birthday: Date?
    @NSManaged public var avatarPath: String?
    @NSManaged public var familyStory: String?
    @NSManaged public var preciousMemories: String?
}

// MARK: - 21. AIReport
@objc(AIReport)
public final class AIReport: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var reportType: String
    @NSManaged public var title: String
    @NSManaged public var periodLabel: String
    @NSManaged public var contentMarkdown: String
    @NSManaged public var sourceRecordIDsJSON: String?
    @NSManaged public var modelUsed: String
    @NSManaged public var tokenCount: Int32
}

// MARK: - 22. AITask
@objc(AITask)
public final class AITask: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var taskType: String
    @NSManaged public var status: String
    @NSManaged public var inputSummary: String
    @NSManaged public var draftTitle: String?
    @NSManaged public var draftCategory: String?
    @NSManaged public var draftKeywords: String?
    @NSManaged public var draftSummary: String?
    @NSManaged public var isConfirmedByParent: Bool
}

// MARK: - 23. AIAssistantConversation
@objc(AIAssistantConversation)
public final class AIAssistantConversation: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var question: String
    @NSManaged public var answer: String
    @NSManaged public var citationsJSON: String?
    @NSManaged public var modelUsed: String
    @NSManaged public var promptTokens: Int32
    @NSManaged public var completionTokens: Int32
}

// MARK: - 24. ReminderRecord
@objc(ReminderRecord)
public final class ReminderRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var reminderType: String
    @NSManaged public var title: String
    @NSManaged public var body: String
    @NSManaged public var dueDate: Date
    @NSManaged public var isCompleted: Bool
    @NSManaged public var notificationIdentifier: String?
}

// MARK: - 25. TimeCapsule
@objc(TimeCapsule)
public final class TimeCapsule: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var authorMemberId: UUID?
    @NSManaged public var authorRole: String
    @NSManaged public var title: String
    @NSManaged public var letterContent: String
    @NSManaged public var targetAgeYears: Int32
    @NSManaged public var unlockDate: Date
    @NSManaged public var isPrivate: Bool
    @NSManaged public var isUnlocked: Bool
    @NSManaged public var readReflection: String?
    @NSManaged public var childWish: String?
}

// MARK: - 26. FamilyMemory
@objc(FamilyMemory)
public final class FamilyMemory: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var year: Int32
    @NSManaged public var title: String
    @NSManaged public var summary: String
    @NSManaged public var familyMessages: String?
    @NSManaged public var isEighteenthEdition: Bool
}

// MARK: - 27. StoryBook
@objc(StoryBook)
public final class StoryBook: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var bookType: String
    @NSManaged public var title: String
    @NSManaged public var chaptersMarkdown: String
    @NSManaged public var realFactsSummary: String?
    @NSManaged public var fictionalDisclaimer: String
    @NSManaged public var isApprovedByParent: Bool
}

// MARK: - 28. SearchIndex
@objc(SearchIndex)
public final class SearchIndex: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var entityName: String
    @NSManaged public var targetRecordId: UUID
    @NSManaged public var category: String
    @NSManaged public var searchableText: String
    @NSManaged public var keywords: String?
    @NSManaged public var people: String?
    @NSManaged public var place: String?
    @NSManaged public var ageMonths: Int32
}

// MARK: - 29. DataSource
@objc(DataSource)
public final class DataSource: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var sourceName: String
    @NSManaged public var sourceType: String
    @NSManaged public var region: String
    @NSManaged public var referenceURL: String?
    @NSManaged public var publishedVersion: String
    @NSManaged public var notes: String?
}

// MARK: - 30. BackupRecord
@objc(BackupRecord)
public final class BackupRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var fileName: String
    @NSManaged public var fileRelativePath: String
    @NSManaged public var isEncrypted: Bool
    @NSManaged public var checksumSHA256: String
    @NSManaged public var totalRecordsCount: Int32
    @NSManaged public var totalBytes: Int64
    @NSManaged public var status: String
}

// MARK: - 31. AuditLog
@objc(AuditLog)
public final class AuditLog: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var actorRole: String
    @NSManaged public var action: String
    @NSManaged public var targetEntity: String
    @NSManaged public var detailRedacted: String
}

// MARK: - 32. AppSettings
@objc(AppSettings)
public final class AppSettings: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var appearanceMode: String
    @NSManaged public var aiEnabled: Bool
    @NSManaged public var aiProvider: String
    @NSManaged public var aiEndpoint: String
    @NSManaged public var aiModelName: String
    @NSManaged public var requireConfirmBeforeAIUpload: Bool
    @NSManaged public var encryptMediaFiles: Bool
    @NSManaged public var activeChildId: UUID?
    @NSManaged public var activeMemberId: UUID?
    @NSManaged public var totalAITokensUsed: Int64
    @NSManaged public var estimatedAICostRMB: Double
}

// MARK: - 33. PhotoMetadata (2.0)
@objc(PhotoMetadata)
public final class PhotoMetadata: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var mediaAssetId: UUID?
    @NSManaged public var capturedAt: Date?
    @NSManaged public var cameraModel: String?
    @NSManaged public var pixelWidth: Int32
    @NSManaged public var pixelHeight: Int32
}

// MARK: - 34. VideoMetadata (2.0)
@objc(VideoMetadata)
public final class VideoMetadata: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var mediaAssetId: UUID?
    @NSManaged public var durationSeconds: Double
    @NSManaged public var resolution: String?
    @NSManaged public var hasAudioTrack: Bool
}

// MARK: - 35. MediaTag (2.0)
@objc(MediaTag)
public final class MediaTag: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var tagName: String
    @NSManaged public var tagCategory: String
}

// MARK: - 36. MediaRelationship (2.0)
@objc(MediaRelationship)
public final class MediaRelationship: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var mediaAssetId: UUID?
    @NSManaged public var targetEntity: String
    @NSManaged public var targetRecordId: UUID?
}

// MARK: - 37. AIReviewItem (2.0)
@objc(AIReviewItem)
public final class AIReviewItem: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var sourceEntity: String
    @NSManaged public var sourceRecordId: UUID?
    @NSManaged public var rawContent: String
    @NSManaged public var suggestedTitle: String
    @NSManaged public var suggestedCategory: String
    @NSManaged public var suggestedTags: String?
    @NSManaged public var relatedRecordHint: String?
    @NSManaged public var confidenceScore: Double
    @NSManaged public var reasoning: String?
    @NSManaged public var reviewStatus: String
}

// MARK: - 38. AIUsageRecord (2.0)
@objc(AIUsageRecord)
public final class AIUsageRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var provider: String
    @NSManaged public var modelName: String
    @NSManaged public var featureName: String
    @NSManaged public var promptTokens: Int32
    @NSManaged public var completionTokens: Int32
    @NSManaged public var estimatedCostRMB: Double
}

// MARK: - 39. MemoryIndex (2.0)
@objc(MemoryIndex)
public final class MemoryIndex: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var targetEntity: String
    @NSManaged public var targetRecordId: UUID?
    @NSManaged public var ageYears: Int32
    @NSManaged public var keywords: String
    @NSManaged public var summaryText: String
}

// MARK: - 40. RecycleBinRecord (2.0)
@objc(RecycleBinRecord)
public final class RecycleBinRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var targetEntity: String
    @NSManaged public var targetRecordId: UUID?
    @NSManaged public var displayTitle: String
}

// MARK: - 41. ExportRecord (2.0)
@objc(ExportRecord)
public final class ExportRecord: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var childId: UUID?
    @NSManaged public var exportFormat: String
    @NSManaged public var fileName: String
    @NSManaged public var fileRelativePath: String
    @NSManaged public var totalItems: Int32
}

// MARK: - 42. SyncMetadata (2.0)
@objc(SyncMetadata)
public final class SyncMetadata: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var eventDate: Date
    @NSManaged public var dataSource: String
    @NSManaged public var attachmentIDsJSON: String?
    @NSManaged public var isDeletedFlag: Bool
    @NSManaged public var deletedAt: Date?
    @NSManaged public var schemaVersion: Int32

    @NSManaged public var deviceIdentifier: String
    @NSManaged public var syncState: String
    @NSManaged public var lastSyncAt: Date?
    @NSManaged public var pendingConflictCount: Int32
}
