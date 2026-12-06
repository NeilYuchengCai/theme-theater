import Foundation

// MARK: - Configuration

struct CheckStep: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var instruction: String       // spoken + burned into video
    var holdSeconds: Int          // buffer / action time
    var requiresPhoto: Bool
    var photoCount: Int
}

struct CheckItem: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var category: String
    var summary: String
    var minVideoSeconds: Int
    var requiresNudity: Bool
    var socksPermitted: Bool       // only socks may be worn
    var steps: [CheckStep]
    var isEnabled: Bool
    var sortIndex: Int

    var estimatedMinutes: Int {
        max(1, Int(ceil(Double(steps.reduce(0) { $0 + $1.holdSeconds }) / 60.0)))
    }
}

struct SystemConfig: Codable {
    var version: Int
    var items: [CheckItem]
    var privacyPolicy: String
    var complianceText: String
    var guidanceVoice: String
    var updatedAt: Date
}

// MARK: - Session

enum ExamStatus: String, Codable {
    case itemSelection
    case consent
    case signature
    case personalInfo
    case verification
    case dressing
    case waiting
    case undressing
    case inProgress
    case awaitingDoctor
    case completed
    case cancelled
}

struct PersonalInfo: Codable {
    var fullName: String
    var gender: String
    var birthDate: Date
    var idNumber: String
    var phone: String
    var height: String
    var weight: String
    var allergies: String
    var notes: String
    var facePhotoID: String?
    var dressedVideoID: String?
    var verificationVideoID: String?
}

struct ExamSession: Codable, Identifiable {
    var id: String
    var albumID: String
    var startTime: Date
    var status: ExamStatus
    var selectedItemIDs: [String]
    var personalInfo: PersonalInfo?
    var consentSignedAt: Date?
    var signatureAssetID: String?
    var doctorConfirmed: Bool
    var reportID: String?

    var displayName: String {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd-HHmmss"
        return "体检-\(f.string(from: startTime))"
    }
}

// MARK: - Media

enum MediaKind: String, Codable {
    case photo
    case video
    case signature
    case reportLong
    case reportShort
}

struct MediaAsset: Codable, Identifiable {
    var id: String
    var albumID: String
    var kind: MediaKind
    var encryptedFileName: String
    var thumbFileName: String?     // separately encrypted thumbnail
    var duration: TimeInterval?
    var createdAt: Date
    var checkItemID: String?
    var stepIndex: Int
    var segmentIndex: Int
    var caption: String?
}

struct ExamAlbum: Codable, Identifiable {
    var id: String
    var name: String
    var startTime: Date
    var sessionIDs: [String]
    var assetIDs: [String]
    var reportIDs: [String]
}

// MARK: - Report

struct ReportEntry: Codable, Identifiable {
    var id: String
    var checkItemID: String
    var itemName: String
    var findings: String
    var recommendation: String
    var frameAssetIDs: [String]
    var wasSelected: Bool = true   // template marker; defaults keep old data valid
}

struct ExamReport: Codable, Identifiable {
    var id: String
    var albumID: String
    var sessionID: String
    var createdAt: Date
    var author: String
    var summary: String
    var entries: [ReportEntry]
    var longImageID: String?
    var shortImageIDs: [String]
}

// MARK: - Sync

struct SyncPacket: Codable {
    var deviceID: String
    var sentAt: Date
    var config: SystemConfig?
    var albums: [ExamAlbum]
    var sessions: [ExamSession]
    var reports: [ExamReport]
}
