import Foundation

/// Учётная запись преподавателя (репетитора).
public struct Tutor: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var name: String
    public var email: String
    public var passwordHash: String

    public init(id: UUID = UUID(), name: String, email: String, passwordHash: String) {
        self.id = id
        self.name = name
        self.email = email
        self.passwordHash = passwordHash
    }
}

/// Карточка ученика.
public struct Student: Codable, Identifiable, Equatable, Hashable, Sendable {
    public let id: UUID
    public let tutorId: UUID
    public var fullName: String
    public var subject: String
    public var grade: String
    public var phone: String
    public var parentContact: String
    public var goal: String
    public var pricePerLesson: Int
    public var isArchived: Bool
    public var createdAt: Date

    public init(id: UUID = UUID(), tutorId: UUID, fullName: String, subject: String,
                grade: String = "", phone: String = "", parentContact: String = "",
                goal: String = "", pricePerLesson: Int = 1500, isArchived: Bool = false,
                createdAt: Date = Date()) {
        self.id = id
        self.tutorId = tutorId
        self.fullName = fullName
        self.subject = subject
        self.grade = grade
        self.phone = phone
        self.parentContact = parentContact
        self.goal = goal
        self.pricePerLesson = pricePerLesson
        self.isArchived = isArchived
        self.createdAt = createdAt
    }

    /// Инициалы для аватара: «Анна Смирнова» → «АС».
    public var initials: String {
        fullName.split(separator: " ").prefix(2).compactMap { $0.first }.map { String($0) }.joined().uppercased()
    }
}

public enum LessonFormat: String, Codable, CaseIterable, Sendable {
    case online = "онлайн"
    case offline = "очно"
}

public enum LessonStatus: String, Codable, CaseIterable, Sendable {
    case planned = "Запланировано"
    case done = "Проведено"
    case canceled = "Отменено"
}

/// Занятие в расписании.
public struct Lesson: Codable, Identifiable, Equatable, Hashable, Sendable {
    public let id: UUID
    public let tutorId: UUID
    public var studentId: UUID
    public var start: Date
    public var durationMinutes: Int
    public var format: LessonFormat
    public var status: LessonStatus
    public var topic: String
    public var notes: String
    public var isPaid: Bool
    public var price: Int

    public init(id: UUID = UUID(), tutorId: UUID, studentId: UUID, start: Date,
                durationMinutes: Int = 60, format: LessonFormat = .online,
                status: LessonStatus = .planned, topic: String = "", notes: String = "",
                isPaid: Bool = false, price: Int = 1500) {
        self.id = id
        self.tutorId = tutorId
        self.studentId = studentId
        self.start = start
        self.durationMinutes = durationMinutes
        self.format = format
        self.status = status
        self.topic = topic
        self.notes = notes
        self.isPaid = isPaid
        self.price = price
    }

    public var end: Date { start.addingTimeInterval(TimeInterval(durationMinutes * 60)) }
}

public enum HomeworkStatus: String, Codable, CaseIterable, Sendable {
    case assigned = "Выдано"
    case submitted = "Выполнено"
    case checked = "Проверено"
}

/// Домашнее задание.
public struct Homework: Codable, Identifiable, Equatable, Hashable, Sendable {
    public let id: UUID
    public let tutorId: UUID
    public var studentId: UUID
    public var lessonId: UUID?
    public var title: String
    public var details: String
    public var status: HomeworkStatus
    public var score: Int?
    public var comment: String
    public var createdAt: Date

    public init(id: UUID = UUID(), tutorId: UUID, studentId: UUID, lessonId: UUID? = nil,
                title: String, details: String = "", status: HomeworkStatus = .assigned,
                score: Int? = nil, comment: String = "", createdAt: Date = Date()) {
        self.id = id
        self.tutorId = tutorId
        self.studentId = studentId
        self.lessonId = lessonId
        self.title = title
        self.details = details
        self.status = status
        self.score = score
        self.comment = comment
        self.createdAt = createdAt
    }
}

/// Снимок всех данных приложения (то, что сохраняется на диск).
public struct AppData: Codable, Equatable, Sendable {
    public var tutors: [Tutor] = []
    public var students: [Student] = []
    public var lessons: [Lesson] = []
    public var homeworks: [Homework] = []
    public var currentTutorId: UUID?
    public init() {}
}
