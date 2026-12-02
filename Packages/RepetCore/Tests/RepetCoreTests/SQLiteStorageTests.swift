import XCTest
@testable import RepetCore

final class SQLiteStorageTests: XCTestCase {
    private func makeFilledRepo(_ storage: DataStorage) throws -> (TutorRepository, Student, Lesson, Homework) {
        let repo = TutorRepository(storage: storage)
        try repo.register(name: "Герман", email: "g@t.ru", password: "123456")
        let s = try repo.addStudent(fullName: "Анна Смирнова", subject: "Математика", phone: "+7 900", goal: "ЕГЭ")
        var l = Lesson(tutorId: repo.currentTutor!.id, studentId: s.id, start: Date(timeIntervalSince1970: 1_800_000_000),
                       format: .offline, topic: "Интегралы", price: 1700)
        l.status = .done
        try repo.saveLesson(l)
        let hw = try repo.addHomework(studentId: s.id, lessonId: l.id, title: "№ 1–10")
        try repo.setHomeworkStatus(hw.id, .checked, score: 5, comment: "Отлично")
        return (repo, s, l, hw)
    }

    func testSchemaCreatesTables() throws {
        let db = try SQLiteStorage(path: ":memory:")
        XCTAssertEqual(db.scalar("SELECT count(*) FROM sqlite_master WHERE type='table' AND name IN ('tutors','students','lessons','homeworks','app_session')"), 5)
    }

    func testRoundTripThroughDatabaseFile() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("repet-\(UUID()).sqlite").path
        let (_, s, l, hw) = try makeFilledRepo(try SQLiteStorage(path: path))

        // новое подключение к тому же файлу — данные восстанавливаются из таблиц
        let repo2 = TutorRepository(storage: try SQLiteStorage(path: path))
        XCTAssertEqual(repo2.currentTutor?.email, "g@t.ru")
        var loadedStudent = try XCTUnwrap(repo2.student(s.id))
        XCTAssertEqual(loadedStudent.createdAt.timeIntervalSince1970, s.createdAt.timeIntervalSince1970, accuracy: 0.001)
        loadedStudent.createdAt = s.createdAt
        XCTAssertEqual(loadedStudent, s)
        XCTAssertEqual(repo2.lessons(for: s.id).first, l)
        var loadedHw = try XCTUnwrap(repo2.homeworks(for: s.id).first)
        XCTAssertEqual(loadedHw.createdAt.timeIntervalSince1970, hw.createdAt.timeIntervalSince1970, accuracy: 0.001)
        loadedHw.createdAt = hw.createdAt
        XCTAssertEqual(loadedHw, hw.with(status: .checked, score: 5, comment: "Отлично"))
    }

    func testRowsStoredInTables() throws {
        let db = try SQLiteStorage(path: ":memory:")
        _ = try makeFilledRepo(db)
        XCTAssertEqual(db.scalar("SELECT count(*) FROM students WHERE full_name = 'Анна Смирнова'"), 1)
        XCTAssertEqual(db.scalar("SELECT price FROM lessons"), 1700)
        XCTAssertEqual(db.scalar("SELECT score FROM homeworks WHERE status = 'Проверено'"), 5)
    }

    func testDeleteLessonKeepsHomeworkWithoutLink() throws {
        let db = try SQLiteStorage(path: ":memory:")
        let (repo, s, l, _) = try makeFilledRepo(db)
        try repo.deleteLesson(l.id)
        XCTAssertEqual(db.scalar("SELECT count(*) FROM lessons"), 0)
        XCTAssertEqual(db.scalar("SELECT count(*) FROM homeworks WHERE lesson_id IS NULL"), 1)
        XCTAssertEqual(repo.homeworks(for: s.id).count, 1)
    }

    func testForeignKeyViolationRollsBack() throws {
        let db = try SQLiteStorage(path: ":memory:")
        _ = try makeFilledRepo(db)
        var broken = db.load()
        broken.lessons.append(Lesson(tutorId: broken.tutors[0].id, studentId: UUID(), start: Date()))
        XCTAssertThrowsError(try db.save(broken), "Занятие с несуществующим учеником нарушает внешний ключ")
        XCTAssertEqual(db.scalar("SELECT count(*) FROM lessons"), 1, "Транзакция откатилась целиком")
    }
}

private extension Homework {
    func with(status: HomeworkStatus, score: Int?, comment: String) -> Homework {
        var h = self; h.status = status; h.score = score; h.comment = comment; return h
    }
}
