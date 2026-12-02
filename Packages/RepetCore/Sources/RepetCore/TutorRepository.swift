import Foundation

/// Model-слой: единая точка доступа к данным текущего преподавателя.
/// Все выборки фильтруются по `currentTutorId` — данные разных
/// преподавателей изолированы учётными записями.
public final class TutorRepository {
    public private(set) var data: AppData
    private let storage: DataStorage
    private let calendar: Calendar

    public init(storage: DataStorage, calendar: Calendar = .current) {
        self.storage = storage
        self.data = storage.load()
        self.calendar = calendar
    }

    // MARK: - Аккаунт

    public var currentTutor: Tutor? {
        data.tutors.first { $0.id == data.currentTutorId }
    }

    @discardableResult
    public func register(name: String, email: String, password: String) throws -> Tutor {
        let email = email.trimmingCharacters(in: .whitespaces).lowercased()
        try AuthService.validateRegistration(name: name, email: email, password: password)
        guard !data.tutors.contains(where: { $0.email == email }) else { throw RepetError.emailTaken }
        let tutor = Tutor(name: name.trimmingCharacters(in: .whitespaces), email: email,
                          passwordHash: AuthService.hash(password, salt: email))
        data.tutors.append(tutor)
        data.currentTutorId = tutor.id
        try persist()
        return tutor
    }

    @discardableResult
    public func login(email: String, password: String) throws -> Tutor {
        let email = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard let tutor = data.tutors.first(where: { $0.email == email }),
              tutor.passwordHash == AuthService.hash(password, salt: email) else {
            throw RepetError.wrongCredentials
        }
        data.currentTutorId = tutor.id
        try persist()
        return tutor
    }

    /// Изменение имени преподавателя в профиле.
    public func updateTutorName(_ name: String) throws {
        let tid = try requireTutor()
        let name = name.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { throw RepetError.emptyName }
        guard let i = data.tutors.firstIndex(where: { $0.id == tid }) else { throw RepetError.notFound }
        data.tutors[i].name = name
        try persist()
    }

    public func logout() throws {
        data.currentTutorId = nil
        try persist()
    }

    private func requireTutor() throws -> UUID {
        guard let id = data.currentTutorId else { throw RepetError.notAuthorized }
        return id
    }

    // MARK: - Ученики

    public func students(includeArchived: Bool = false, search: String = "") -> [Student] {
        guard let tid = data.currentTutorId else { return [] }
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        return data.students
            .filter { $0.tutorId == tid && (includeArchived || !$0.isArchived) }
            .filter { q.isEmpty || $0.fullName.lowercased().contains(q) || $0.subject.lowercased().contains(q) }
            .sorted { $0.fullName < $1.fullName }
    }

    public func student(_ id: UUID) -> Student? {
        data.students.first { $0.id == id && $0.tutorId == data.currentTutorId }
    }

    @discardableResult
    public func addStudent(fullName: String, subject: String, grade: String = "", phone: String = "",
                           parentContact: String = "", goal: String = "", pricePerLesson: Int = 1500) throws -> Student {
        let tid = try requireTutor()
        guard !fullName.trimmingCharacters(in: .whitespaces).isEmpty else { throw RepetError.emptyField("ФИО") }
        guard !subject.trimmingCharacters(in: .whitespaces).isEmpty else { throw RepetError.emptyField("Предмет") }
        let s = Student(tutorId: tid, fullName: fullName.trimmingCharacters(in: .whitespaces),
                        subject: subject.trimmingCharacters(in: .whitespaces), grade: grade, phone: phone,
                        parentContact: parentContact, goal: goal, pricePerLesson: pricePerLesson)
        data.students.append(s)
        try persist()
        return s
    }

    public func updateStudent(_ student: Student) throws {
        _ = try requireTutor()
        guard !student.fullName.trimmingCharacters(in: .whitespaces).isEmpty else { throw RepetError.emptyField("ФИО") }
        guard let i = data.students.firstIndex(where: { $0.id == student.id && $0.tutorId == data.currentTutorId })
        else { throw RepetError.notFound }
        data.students[i] = student
        try persist()
    }

    // MARK: - Занятия

    public func lessons(on day: Date) -> [Lesson] {
        guard let tid = data.currentTutorId else { return [] }
        return data.lessons
            .filter { $0.tutorId == tid && calendar.isDate($0.start, inSameDayAs: day) }
            .sorted { $0.start < $1.start }
    }

    public func lessons(for studentId: UUID) -> [Lesson] {
        data.lessons.filter { $0.studentId == studentId && $0.tutorId == data.currentTutorId }
            .sorted { $0.start > $1.start }
    }

    public func nextLesson(for studentId: UUID, after date: Date = Date()) -> Lesson? {
        data.lessons
            .filter { $0.studentId == studentId && $0.tutorId == data.currentTutorId && $0.status == .planned && $0.end > date }
            .min { $0.start < $1.start }
    }

    /// Создаёт или изменяет (переносит) занятие. Бросает `scheduleConflict`,
    /// если время пересекается с другим занятием этого преподавателя.
    @discardableResult
    public func saveLesson(_ lesson: Lesson) throws -> Lesson {
        let tid = try requireTutor()
        guard lesson.tutorId == tid else { throw RepetError.notAuthorized }
        guard lesson.durationMinutes > 0 else { throw RepetError.emptyField("Длительность") }
        guard student(lesson.studentId) != nil else { throw RepetError.notFound }
        if let other = ScheduleValidator.conflict(for: lesson, in: data.lessons) {
            throw RepetError.scheduleConflict(with: other)
        }
        if let i = data.lessons.firstIndex(where: { $0.id == lesson.id }) {
            data.lessons[i] = lesson
        } else {
            data.lessons.append(lesson)
        }
        try persist()
        return lesson
    }

    public func deleteLesson(_ id: UUID) throws {
        let tid = data.currentTutorId
        data.lessons.removeAll { $0.id == id && $0.tutorId == tid }
        // задания остаются у ученика, но теряют привязку к удалённому занятию
        for i in data.homeworks.indices where data.homeworks[i].lessonId == id {
            data.homeworks[i].lessonId = nil
        }
        try persist()
    }

    // MARK: - Домашние задания

    public func homeworks(for studentId: UUID? = nil, status: HomeworkStatus? = nil) -> [Homework] {
        guard let tid = data.currentTutorId else { return [] }
        return data.homeworks
            .filter { $0.tutorId == tid && (studentId == nil || $0.studentId == studentId) && (status == nil || $0.status == status) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    @discardableResult
    public func addHomework(studentId: UUID, lessonId: UUID? = nil, title: String, details: String = "") throws -> Homework {
        let tid = try requireTutor()
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { throw RepetError.emptyField("Задание") }
        guard student(studentId) != nil else { throw RepetError.notFound }
        let hw = Homework(tutorId: tid, studentId: studentId, lessonId: lessonId, title: title, details: details)
        data.homeworks.append(hw)
        try persist()
        return hw
    }

    /// Отметка о выполнении / проверке задания.
    public func setHomeworkStatus(_ id: UUID, _ status: HomeworkStatus, score: Int? = nil, comment: String? = nil) throws {
        guard let i = data.homeworks.firstIndex(where: { $0.id == id && $0.tutorId == data.currentTutorId })
        else { throw RepetError.notFound }
        data.homeworks[i].status = status
        if status == .checked {
            data.homeworks[i].score = score
            if let comment { data.homeworks[i].comment = comment }
        } else {
            data.homeworks[i].score = nil
        }
        try persist()
    }

    // MARK: - Сводка «Мой день»

    public func unpaidLessons() -> [Lesson] {
        guard let tid = data.currentTutorId else { return [] }
        return data.lessons.filter { $0.tutorId == tid && $0.status == .done && !$0.isPaid }
    }

    public var unpaidAmount: Int { unpaidLessons().reduce(0) { $0 + $1.price } }

    // MARK: -

    private func persist() throws { try storage.save(data) }
}
